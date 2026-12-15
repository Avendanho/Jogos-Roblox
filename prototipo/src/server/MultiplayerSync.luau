--!strict
-- MultiplayerSync: Player state replication, stack sync, trading, leaderboards

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local ProfileStoreCore = require(script.Parent.ProfileStoreCore)
local RemoteGateway = require(script.Parent.RemoteGateway)
local BalanceModel = require(ReplicatedStorage.shared.Components.BalanceModel)
local RestaurantTycoon = require(script.Parent.RestaurantTycoon)
local PetSystem = require(script.Parent.PetSystem)

local MultiplayerSync = {}

export type PlayerPublicState = {
    userId: number,
    username: string,
    level: number,
    rebirths: number,
    currentStack: { string },
    stackHeight: number,
    equippedPet: string?,
    petName: string?,
    petArchetype: string?,
    restaurantTier: number,
    position: Vector3,
    velocity: Vector3,
    isCarrying: boolean,
    lastUpdate: number,
}

export type TradeSession = {
    id: string,
    initiator: Player,
    target: Player,
    initiatorOffer: { [string]: number }, -- itemId -> count
    targetOffer: { [string]: number },
    initiatorMoney: number,
    targetMoney: number,
    state: "pending" | "accepted" | "completed" | "cancelled",
    createdAt: number,
}

-- Public state cache
local publicStates: { [number]: PlayerPublicState } = {}
local tradeSessions: { [string]: TradeSession } = {}

-- Sync configuration
local SYNC_RATE = 1/10 -- 10 Hz for stack positions
local FULL_SYNC_RATE = 1/2 -- 0.5 Hz for full state
local STACK_SYNC_DISTANCE = 100 -- Only sync stacks for nearby players

-- =============================================================================
-- PUBLIC STATE MANAGEMENT
-- =============================================================================

function MultiplayerSync.UpdatePublicState(player: Player)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return end

    local character = player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")

    local stackState = BalanceModel.GetPlayerStackState(player.UserId)

    local petName, petArchetype
    if profile.equippedPet then
        local pet = profile.pets[profile.equippedPet]
        if pet then
            petName = pet.name
            petArchetype = pet.archetype
        end
    end

    publicStates[player.UserId] = {
        userId = player.UserId,
        username = player.Name,
        level = profile.level,
        rebirths = profile.rebirths,
        currentStack = profile.currentStack,
        stackHeight = stackState and #stackState.items or 0,
        equippedPet = profile.equippedPet,
        petName = petName,
        petArchetype = petArchetype,
        restaurantTier = profile.restaurant.tier,
        position = rootPart and rootPart.Position or Vector3.zero,
        velocity = rootPart and rootPart.AssemblyLinearVelocity or Vector3.zero,
        isCarrying = #profile.currentStack > 0,
        lastUpdate = os.clock(),
    }
end

function MultiplayerSync.GetPublicState(userId: number): PlayerPublicState?
    return publicStates[userId]
end

function MultiplayerSync.GetNearbyPublicStates(player: Player, radius: number?): { PlayerPublicState }
    radius = radius or STACK_SYNC_DISTANCE
    local results: { PlayerPublicState } = {}

    local character = player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return results end

    local myPos = rootPart.Position

    for _, state in pairs(publicStates) do
        if state.userId ~= player.UserId then
            local dist = (state.position - myPos).Magnitude
            if dist <= radius then
                table.insert(results, state)
            end
        end
    end

    return results
end

-- =============================================================================
-- STACK SYNCHRONIZATION
-- =============================================================================

function MultiplayerSync.BroadcastStackUpdate(player: Player, stackData: any)
    -- Send to nearby players
    local nearby = MultiplayerSync.GetNearbyPublicStates(player, STACK_SYNC_DISTANCE)

    for _, otherState in ipairs(nearby) do
        local otherPlayer = Players:GetPlayerByUserId(otherState.userId)
        if otherPlayer then
            RemoteGateway.FireClient("OtherPlayerStackUpdate", otherPlayer, player.UserId, stackData)
        end
    end
end

RemoteGateway.OnServerEvent("RequestStackSync", function(player: Player, targetUserId: number)
    local targetState = publicStates[targetUserId]
    if not targetState then return end

    local targetPlayer = Players:GetPlayerByUserId(targetUserId)
    if not targetPlayer then return end

    -- Check distance
    local character = player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end

    local dist = (targetState.position - rootPart.Position).Magnitude
    if dist > STACK_SYNC_DISTANCE then return end

    -- Get full stack data
    local stackState = BalanceModel.GetPlayerStackState(targetUserId)
    if stackState then
        RemoteGateway.FireClient("StackSyncResponse", player, targetUserId, stackState)
    end
end)

-- =============================================================================
-- TRADING SYSTEM
-- =============================================================================

RemoteGateway.OnServerInvoke("InitiateTrade", function(player: Player, targetUserId: number): { success: boolean, tradeId: string?, error: string? }
    local target = Players:GetPlayerByUserId(targetUserId)
    if not target then return { success = false, error = "Player not found" } end

    if target == player then return { success = false, error = "Cannot trade with yourself" } end

    -- Check distance
    local character = player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    local targetChar = target.Character
    local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")

    if not rootPart or not targetRoot then return { success = false, error = "Character not loaded" } end

    if (rootPart.Position - targetRoot.Position).Magnitude > 20 then
        return { success = false, error = "Too far to trade" }
    end

    -- Check existing trade
    for _, trade in pairs(tradeSessions) do
        if (trade.initiator == player or trade.target == player) and trade.state == "pending" then
            return { success = false, error = "Already in a trade" }
        end
    end

    local tradeId = HttpService:GenerateGUID(false)
    local trade: TradeSession = {
        id = tradeId,
        initiator = player,
        target = target,
        initiatorOffer = {},
        targetOffer = {},
        initiatorMoney = 0,
        targetMoney = 0,
        state = "pending",
        createdAt = os.time(),
    }

    tradeSessions[tradeId] = trade

    RemoteGateway.FireClient("TradeRequested", target, tradeId, player.Name)

    return { success = true, tradeId = tradeId }
end)

RemoteGateway.OnServerInvoke("AcceptTrade", function(player: Player, tradeId: string): { success: boolean, error: string? }
    local trade = tradeSessions[tradeId]
    if not trade then return { success = false, error = "Trade not found" } end

    if trade.target ~= player then return { success = false, error = "Not your trade" } end
    if trade.state ~= "pending" then return { success = false, error = "Trade not pending" } end

    trade.state = "accepted"
    RemoteGateway.FireClient("TradeAccepted", trade.initiator, tradeId)

    return { success = true }
end)

RemoteGateway.OnServerEvent("UpdateTradeOffer", function(player: Player, tradeId: string, offer: { [string]: number }, money: number)
    local trade = tradeSessions[tradeId]
    if not trade or trade.state ~= "pending" then return end

    if trade.initiator == player then
        trade.initiatorOffer = offer
        trade.initiatorMoney = money
    elseif trade.target == player then
        trade.targetOffer = offer
        trade.targetMoney = money
    else
        return
    end

    -- Notify other player
    local other = trade.initiator == player and trade.target or trade.initiator
    RemoteGateway.FireClient("TradeOfferUpdated", other, tradeId, offer, money)
end)

RemoteGateway.OnServerInvoke("ConfirmTrade", function(player: Player, tradeId: string): { success: boolean, error: string? }
    local trade = tradeSessions[tradeId]
    if not trade then return { success = false, error = "Trade not found" } end

    if trade.state ~= "accepted" then return { success = false, error = "Trade not accepted" } end

    if trade.initiator ~= player and trade.target ~= player then
        return { success = false, error = "Not in this trade" }
    end

    -- Both must confirm - track confirmations
    if not trade.confirmations then trade.confirmations = {} end
    trade.confirmations[player.UserId] = true

    if trade.confirmations[trade.initiator.UserId] and trade.confirmations[trade.target.UserId] then
        -- Execute trade
        local success, err = MultiplayerSync.ExecuteTrade(trade)
        trade.state = success and "completed" or "cancelled"

        RemoteGateway.FireClient("TradeCompleted", trade.initiator, tradeId, success, err)
        RemoteGateway.FireClient("TradeCompleted", trade.target, tradeId, success, err)

        tradeSessions[tradeId] = nil
        return { success = success, error = err }
    end

    RemoteGateway.FireClient("TradeConfirmed", 
        trade.initiator == player and trade.target or trade.initiator,
        tradeId,
        player.Name
    )

    return { success = true }
end)

RemoteGateway.OnServerEvent("CancelTrade", function(player: Player, tradeId: string)
    local trade = tradeSessions[tradeId]
    if not trade or trade.state ~= "pending" then return end

    if trade.initiator ~= player and trade.target ~= player then return end

    trade.state = "cancelled"
    RemoteGateway.FireClient("TradeCancelled", trade.initiator == player and trade.target or trade.initiator, tradeId)
    tradeSessions[tradeId] = nil
end)

function MultiplayerSync.ExecuteTrade(trade: TradeSession): (boolean, string?)
    local initProfile = ProfileStoreCore.GetProfile(trade.initiator.UserId)
    local targetProfile = ProfileStoreCore.GetProfile(trade.target.UserId)

    if not initProfile or not targetProfile then return false, "Profile not loaded" end

    -- Verify offers
    for itemId, count in pairs(trade.initiatorOffer) do
        if (initProfile.foodInventory[itemId] or 0) < count then
            return false, "Initiator doesn't have items"
        end
    end
    for itemId, count in pairs(trade.targetOffer) do
        if (targetProfile.foodInventory[itemId] or 0) < count then
            return false, "Target doesn't have items"
        end
    end

    if initProfile.money < trade.initiatorMoney then return false, "Initiator insufficient money" end
    if targetProfile.money < trade.targetMoney then return false, "Target insufficient money" end

    -- Execute
    -- Initiator gives
    for itemId, count in pairs(trade.initiatorOffer) do
        initProfile.foodInventory[itemId] -= count
        if initProfile.foodInventory[itemId] <= 0 then initProfile.foodInventory[itemId] = nil end
        targetProfile.foodInventory[itemId] = (targetProfile.foodInventory[itemId] or 0) + count
    end
    initProfile.money -= trade.initiatorMoney
    targetProfile.money += trade.initiatorMoney

    -- Target gives
    for itemId, count in pairs(trade.targetOffer) do
        targetProfile.foodInventory[itemId] -= count
        if targetProfile.foodInventory[itemId] <= 0 then targetProfile.foodInventory[itemId] = nil end
        initProfile.foodInventory[itemId] = (initProfile.foodInventory[itemId] or 0) + count
    end
    targetProfile.money -= trade.targetMoney
    initProfile.money += trade.targetMoney

    return true, nil
end

-- =============================================================================
-- GIFTING
-- =============================================================================

RemoteGateway.OnServerInvoke("SendGift", function(player: Player, targetUserId: number, itemId: string, count: number): { success: boolean, error: string? }
    local target = Players:GetPlayerByUserId(targetUserId)
    if not target then return { success = false, error = "Player not found" } end
    if target == player then return { success = false, error = "Cannot gift yourself" } end

    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return { success = false, error = "No profile" } end

    if (profile.foodInventory[itemId] or 0) < count then
        return { success = false, error = "Not enough items" }
    end

    -- Consume
    profile.foodInventory[itemId] -= count
    if profile.foodInventory[itemId] <= 0 then profile.foodInventory[itemId] = nil end

    -- Give to target
    local targetProfile = ProfileStoreCore.GetProfile(targetUserId)
    if targetProfile then
        targetProfile.foodInventory[itemId] = (targetProfile.foodInventory[itemId] or 0) + count
    else
        -- Offline player - would need offline delivery system
        return { success = false, error = "Target not online" }
    end

    RemoteGateway.FireClient("GiftReceived", target, player.Name, itemId, count)
    return { success = true }
end)

-- =============================================================================
-- LEADERBOARDS
-- =============================================================================

local LEADERBOARD_UPDATE_INTERVAL = 60 -- seconds
local leaderboardCache: { [string]: { { userId: number, username: string, value: number } } } = {}

function MultiplayerSync.UpdateLeaderboards()
    -- Top Money
    local moneyBoard = {}
    for _, player in ipairs(Players:GetPlayers()) do
        local profile = ProfileStoreCore.GetProfile(player.UserId)
        if profile then
            table.insert(moneyBoard, { userId = player.UserId, username = player.Name, value = profile.money })
        end
    end
    table.sort(moneyBoard, function(a, b) return a.value > b.value end)
    leaderboardCache.Money = { unpack(moneyBoard, 1, 50) }

    -- Top Level
    local levelBoard = {}
    for _, player in ipairs(Players:GetPlayers()) do
        local profile = ProfileStoreCore.GetProfile(player.UserId)
        if profile then
            table.insert(levelBoard, { userId = player.UserId, username = player.Name, value = profile.level })
        end
    end
    table.sort(levelBoard, function(a, b) return a.value > b.value end)
    leaderboardCache.Level = { unpack(levelBoard, 1, 50) }

    -- Top Rebirths
    local rebirthBoard = {}
    for _, player in ipairs(Players:GetPlayers()) do
        local profile = ProfileStoreCore.GetProfile(player.UserId)
        if profile then
            table.insert(rebirthBoard, { userId = player.UserId, username = player.Name, value = profile.rebirths })
        end
    end
    table.sort(rebirthBoard, function(a, b) return a.value > b.value end)
    leaderboardCache.Rebirths = { unpack(rebirthBoard, 1, 50) }

    -- Top Restaurant Income
    local incomeBoard = {}
    for _, player in ipairs(Players:GetPlayers()) do
        local profile = ProfileStoreCore.GetProfile(player.UserId)
        if profile then
            table.insert(incomeBoard, { userId = player.UserId, username = player.Name, value = profile.restaurant.totalEarned })
        end
    end
    table.sort(incomeBoard, function(a, b) return a.value > b.value end)
    leaderboardCache.RestaurantIncome = { unpack(incomeBoard, 1, 50) }
end

RemoteGateway.OnServerInvoke("GetLeaderboard", function(player: Player, boardType: string)
    return leaderboardCache[boardType] or {}
end)

task.spawn(function()
    while true do
        task.wait(LEADERBOARD_UPDATE_INTERVAL)
        MultiplayerSync.UpdateLeaderboards()
    end
end)

-- =============================================================================
-- PERIODIC SYNC
-- =============================================================================

task.spawn(function()
    while true do
        task.wait(FULL_SYNC_RATE)

        -- Update all public states
        for _, player in ipairs(Players:GetPlayers()) do
            MultiplayerSync.UpdatePublicState(player)
        end

        -- Broadcast to all players (throttled)
        for _, player in ipairs(Players:GetPlayers()) do
            local nearby = MultiplayerSync.GetNearbyPublicStates(player)
            if #nearby > 0 then
                RemoteGateway.FireClient("PublicStatesUpdate", player, nearby)
            end
        end
    end
end)

-- Stack position sync (higher frequency)
RunService.Heartbeat:Connect(function()
    -- Only sync for players carrying stacks
    for _, player in ipairs(Players:GetPlayers()) do
        local profile = ProfileStoreCore.GetProfile(player.UserId)
        if profile and #profile.currentStack > 0 then
            local stackState = BalanceModel.GetPlayerStackState(player.UserId)
            if stackState then
                MultiplayerSync.BroadcastStackUpdate(player, {
                    items = stackState.items,
                    offsets = stackState.offsets,
                    velocities = stackState.velocities,
                })
            end
        end
    end
end)

-- Cleanup
Players.PlayerRemoving:Connect(function(player)
    publicStates[player.UserId] = nil

    -- Cancel pending trades
    for id, trade in pairs(tradeSessions) do
        if trade.initiator == player or trade.target == player then
            trade.state = "cancelled"
            local other = trade.initiator == player and trade.target or trade.initiator
            RemoteGateway.FireClient("TradeCancelled", other, id)
            tradeSessions[id] = nil
        end
    end
end)

return MultiplayerSync