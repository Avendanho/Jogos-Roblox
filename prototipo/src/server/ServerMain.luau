--!strict
-- ServerMain: Main entry point initializing all game systems

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- Load all systems
local ProfileStoreCore = require(script.Parent.ProfileStoreCore)
local RemoteGateway = require(script.Parent.RemoteGateway)
local RestaurantTycoon = require(script.Parent.RestaurantTycoon)
local HazardSystem = require(script.Parent.HazardSystem)
local PetSystem = require(script.Parent.PetSystem)
local MultiplayerSync = require(script.Parent.MultiplayerSync)
local HubBuilder = require(script.Parent.HubBuilder)
local PortalManager = require(script.Parent.PortalManager)
local BaseManager = require(script.Parent.BaseManager)
local Leaderboard3D = require(script.Parent.Leaderboard3D)
local BalanceModel = require(ReplicatedStorage.shared.Components.BalanceModel)
local MutationSystem = require(ReplicatedStorage.shared.Components.MutationSystem)
local FoodBuilder = require(ReplicatedStorage.shared.Components.FoodBuilder)
local Config = require(ReplicatedStorage.shared.Config.Config)

local ServerMain = {}
local activePets: { [number]: { [string]: any } } = {}

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function ServerMain.Initialize()
    print("[ServerMain] Initializing game systems...")

    -- Initialize remotes
    RemoteGateway.RegisterEvent("PlayerDataLoaded")
    RemoteGateway.RegisterEvent("PlayerDataSaved")
    RemoteGateway.RegisterEvent("MoneyChanged")
    RemoteGateway.RegisterEvent("XPChanged")
    RemoteGateway.RegisterEvent("LevelUp")
    RemoteGateway.RegisterEvent("Rebirth")
    RemoteGateway.RegisterEvent("FoodPickup")
    RemoteGateway.RegisterEvent("FoodDrop")
    RemoteGateway.RegisterEvent("StackUpdate")
    RemoteGateway.RegisterEvent("StackDestabilized")
    RemoteGateway.RegisterEvent("MutationOccurred")
    RemoteGateway.RegisterEvent("RestaurantUpgraded")
    RemoteGateway.RegisterEvent("SlotUpdated")
    RemoteGateway.RegisterEvent("IncomeCollected")
    RemoteGateway.RegisterEvent("UpgradePurchased")
    RemoteGateway.RegisterEvent("RestaurantError")
    RemoteGateway.RegisterEvent("PetEquipped")
    RemoteGateway.RegisterEvent("PetUnequipped")
    RemoteGateway.GetEvent("PetLeveledUp") -- Registered in PetSystem
    RemoteGateway.GetEvent("PetEvolved") -- Registered in PetSystem
    RemoteGateway.GetEvent("PetFed") -- Registered in PetSystem
    RemoteGateway.GetEvent("ExtraFoodFound") -- Registered in PetSystem
    RemoteGateway.GetEvent("OtherPlayerStackUpdate")
    RemoteGateway.GetEvent("StackSyncResponse")
    RemoteGateway.GetEvent("TradeRequested")
    RemoteGateway.GetEvent("TradeAccepted")
    RemoteGateway.GetEvent("TradeOfferUpdated")
    RemoteGateway.GetEvent("TradeConfirmed")
    RemoteGateway.GetEvent("TradeCompleted")
    RemoteGateway.GetEvent("TradeCancelled")
    RemoteGateway.GetEvent("GiftReceived")
    RemoteGateway.GetEvent("PublicStatesUpdate")
    RemoteGateway.GetEvent("HazardTelegraph")
    RemoteGateway.GetEvent("HazardActivated")
    RemoteGateway.GetEvent("HazardDeactivated")
    RemoteGateway.GetEvent("PlayerDamaged")
    RemoteGateway.GetEvent("ActiveHazardsUpdate")
    RemoteGateway.RegisterEvent("ShowToast")
    RemoteGateway.RegisterEvent("PlaySound")
    RemoteGateway.RegisterEvent("PlayMusic")
    RemoteGateway.RegisterEvent("BaseStatsUpdated")
    RemoteGateway.RegisterEvent("TeleportToBase")
    RemoteGateway.RegisterEvent("ShowScreen")
    RemoteGateway.RegisterEvent("HideScreen")
    RemoteGateway.RegisterEvent("ToggleScreen")
    RemoteGateway.RegisterEvent("ShowHUD")
    RemoteGateway.RegisterEvent("HideHUD")

    RemoteGateway.RegisterFunction("GetProfileData")
    RemoteGateway.RegisterFunction("GetRestaurantData")
    RemoteGateway.RegisterFunction("GetPetData")
    RemoteGateway.RegisterFunction("GetLeaderboard")
    RemoteGateway.RegisterFunction("GetActiveHazards")
    RemoteGateway.RegisterFunction("InitiateTrade")
    RemoteGateway.RegisterFunction("AcceptTrade")
    RemoteGateway.RegisterFunction("ConfirmTrade")
    RemoteGateway.RegisterFunction("SendGift")

    -- Core gameplay remotes
    RemoteGateway.OnServerEvent("PickupFood", function(player: Player, foodId: string, position: Vector3)
        ServerMain.HandlePickupFood(player, foodId, position)
    end)

    RemoteGateway.OnServerEvent("DropFood", function(player: Player, index: number)
        ServerMain.HandleDropFood(player, index)
    end)

    RemoteGateway.OnServerEvent("EatFood", function(player: Player, foodId: string)
        ServerMain.HandleEatFood(player, foodId)
    end)

    RemoteGateway.OnServerEvent("AllocateStatPoints", function(player: Player, stat: string, amount: number)
        ServerMain.HandleAllocateStats(player, stat, amount)
    end)

    RemoteGateway.OnServerEvent("Rebirth", function(player: Player)
        ServerMain.HandleRebirth(player)
    end)

    RemoteGateway.OnServerEvent("ReportPosition", function(player: Player, position: Vector3, velocity: Vector3)
        -- Update public state position
        local state = MultiplayerSync.GetPublicState(player.UserId)
        if state then
            state.position = position
            state.velocity = velocity
        end
    end)

    RemoteGateway.OnServerInvoke("GetProfileData", function(player: Player)
        local profile = ProfileStoreCore.GetProfile(player.UserId)
        if not profile then return nil end

        -- Return safe public data
        return {
            money = profile.money,
            gems = profile.gems,
            level = profile.level,
            xp = profile.xp,
            rebirths = profile.rebirths,
            statPoints = profile.statPoints,
            stats = profile.stats,
            foodInventory = profile.foodInventory,
            currentStack = profile.currentStack,
            pets = profile.pets,
            equippedPet = profile.equippedPet,
            petSlots = profile.petSlots,
            maxPetSlots = profile.maxPetSlots,
            restaurant = profile.restaurant,
            unlockedRecipes = profile.unlockedRecipes,
            unlockedCosmetics = profile.unlockedCosmetics,
            collectionLog = profile.collectionLog,
            settings = profile.settings,
        }
    end)

    -- Build Stylized Hub if not already built in Edit mode, then boot Portal & Base systems
    if not workspace:FindFirstChild("DDTF_Hub") then
        HubBuilder.BuildHub()
    else
        HubBuilder.ApplyStylizedLighting()
    end
	PortalManager.Initialize()
	BaseManager.Initialize()
	Leaderboard3D.Initialize()

    print("[ServerMain] All systems initialized")
end

-- =============================================================================
-- PLAYER LIFECYCLE
-- =============================================================================

Players.PlayerAdded:Connect(function(player: Player)
    print("[ServerMain] Player joined:", player.Name)

    -- Load profile
    local profile, sessionId = ProfileStoreCore.LoadProfile(player.UserId)
    if not profile then
        warn("[ServerMain] Failed to load profile for", player.Name)
        player:Kick("Failed to load profile data. Please rejoin.")
        return
    end

    -- Initialize restaurant
    RestaurantTycoon.InitializeRestaurant(profile)

    -- Initialize pet system
    if not activePets[player.UserId] then activePets[player.UserId] = {} end
    for instanceId, pet in pairs(profile.pets) do
        activePets[player.UserId][instanceId] = pet
    end

    -- Initialize balance model
    BalanceModel.InitializePlayer(player.UserId)

    -- Send loaded event
    RemoteGateway.FireClient("PlayerDataLoaded", player, {
        money = profile.money,
        gems = profile.gems,
        level = profile.level,
        xp = profile.xp,
        rebirths = profile.rebirths,
        statPoints = profile.statPoints,
        stats = profile.stats,
        foodInventory = profile.foodInventory,
        currentStack = profile.currentStack,
        restaurant = profile.restaurant,
        pets = profile.pets,
        equippedPet = profile.equippedPet,
    })

    -- Hazards only activate inside extraction worlds (never clutter the Giant Kitchen Lobby!)
end)

Players.PlayerRemoving:Connect(function(player: Player)
    print("[ServerMain] Player leaving:", player.Name)

    -- Save profile
    ProfileStoreCore.UnloadProfile(player.UserId, true)

    -- Cleanup balance model
    if (BalanceModel :: any).CleanupPlayer then
        (BalanceModel :: any).CleanupPlayer(player.UserId)
    end
end)

-- =============================================================================
-- GAMEPLAY HANDLERS
-- =============================================================================

function ServerMain.HandlePickupFood(player: Player, foodId: string, position: Vector3)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return end

    -- Validate distance
    local validation = RemoteGateway.ValidatePickupDistance(player, position)
    if not validation.success then
        RemoteGateway.FireClient("PickupFailed", player, validation.error)
        return
    end

    -- Check carry capacity
    local maxCarry = Config.BaseCarryCapacity + profile.stats.carryCapacity + PetSystem.GetCarryCapacityBonus(player)
    if #profile.currentStack >= maxCarry then
        RemoteGateway.FireClient("PickupFailed", player, "Stack full")
        return
    end

    -- Add to stack
    table.insert(profile.currentStack, foodId)

    -- Update inventory
    profile.foodInventory[foodId] = (profile.foodInventory[foodId] or 0) + 1

    -- Collection log
    profile.collectionLog[foodId] = (profile.collectionLog[foodId] or 0) + 1

    -- Pet synergy
    PetSystem.OnFoodPickup(player, foodId)

    -- Mutation chance
    local mutationChance = MutationSystem.GetMutationChance(profile, PetSystem.GetMutationChanceBonus(player))
    local mutation = MutationSystem.RollMutation(mutationChance)
    if mutation then
        -- Apply mutation to the picked up food (last in stack)
        local mutatedFoodId = foodId .. "_" .. mutation
        profile.currentStack[#profile.currentStack] = mutatedFoodId
        profile.foodInventory[mutatedFoodId] = (profile.foodInventory[mutatedFoodId] or 0) + 1
        profile.foodInventory[foodId] -= 1
        if profile.foodInventory[foodId] <= 0 then profile.foodInventory[foodId] = nil end

        RemoteGateway.FireClient("MutationOccurred", player, mutatedFoodId, mutation)
    end

    -- Update balance model
    BalanceModel.AddItemToStack(player.UserId, foodId, mutation)

    -- Notify client
    RemoteGateway.FireClient("FoodPickup", player, foodId, mutation)
    RemoteGateway.FireClient("StackUpdate", player, profile.currentStack)
    RemoteGateway.FireClient("MoneyChanged", player, profile.money)
end

function ServerMain.HandleDropFood(player: Player, index: number)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return end

    if index < 1 or index > #profile.currentStack then return end

    local foodId = table.remove(profile.currentStack, index)

    -- Update balance model
    BalanceModel.RemoveItemFromStack(player.UserId, index)

    -- Create pickup in world (would spawn a part)
    -- For now just notify
    RemoteGateway.FireClient("FoodDrop", player, foodId, index)
    RemoteGateway.FireClient("StackUpdate", player, profile.currentStack)
end

function ServerMain.HandleEatFood(player: Player, foodId: string)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return end

    -- Find food in inventory
    if not profile.foodInventory[foodId] or profile.foodInventory[foodId] <= 0 then return end

    -- Consume
    profile.foodInventory[foodId] -= 1
    if profile.foodInventory[foodId] <= 0 then profile.foodInventory[foodId] = nil end

    -- Get food config
    local foodConfig = Config.Foods[foodId]
    if not foodConfig then return end

    -- Apply effects
    profile.money += foodConfig.sellPrice or 0
    profile.xp += foodConfig.xpValue or 0

    -- Check level up
    ServerMain.CheckLevelUp(player)

    RemoteGateway.FireClient("FoodEaten", player, foodId)
    RemoteGateway.FireClient("MoneyChanged", player, profile.money)
    RemoteGateway.FireClient("XPChanged", player, profile.xp, profile.level)
end

function ServerMain.HandleAllocateStats(player: Player, stat: string, amount: number)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return end

    if profile.statPoints < amount then return end

    local validStats = { "carryCapacity", "speed", "stability", "luck" }
    if not table.find(validStats, stat) then return end

    profile.statPoints -= amount
    profile.stats[stat] = (profile.stats[stat] or 0) + amount

    RemoteGateway.FireClient("StatsAllocated", player, stat, amount, profile.statPoints)
end

function ServerMain.HandleRebirth(player: Player)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return end

    -- Check requirements
    if profile.level < Config.RebirthRequiredLevel then
        RemoteGateway.FireClient("RebirthFailed", player, "Level " .. Config.RebirthRequiredLevel .. " required")
        return
    end

    -- Perform rebirth
    profile.rebirths += 1
    profile.level = 1
    profile.xp = 0
    profile.statPoints += Config.RebirthStatPoints

    -- Reset stats (or keep some)
    local keepPercent = Config.RebirthStatKeepPercent or 0
    for stat, value in pairs(profile.stats) do
        profile.stats[stat] = math.floor(value * keepPercent)
    end

    -- Reset inventory but keep collection log
    profile.foodInventory = {}
    profile.currentStack = {}

    -- Restaurant stays but income resets
    profile.restaurant.offlineIncome = 0
    profile.restaurant.lastIncomeCollection = os.time()

    RemoteGateway.FireClient("Rebirth", player, profile.rebirths)
    RemoteGateway.FireClient("PlayerDataLoaded", player, {
        money = profile.money,
        gems = profile.gems,
        level = profile.level,
        xp = profile.xp,
        rebirths = profile.rebirths,
        statPoints = profile.statPoints,
        stats = profile.stats,
        foodInventory = profile.foodInventory,
        currentStack = profile.currentStack,
        restaurant = profile.restaurant,
    })
end

function ServerMain.CheckLevelUp(player: Player)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return end

    local xpForNext = Config.GetXPForLevel(profile.level + 1)
    while profile.xp >= xpForNext do
        profile.xp -= xpForNext
        profile.level += 1
        profile.statPoints += Config.StatPointsPerLevel

        RemoteGateway.FireClient("LevelUp", player, profile.level, profile.statPoints)

        xpForNext = Config.GetXPForLevel(profile.level + 1)
    end
end

-- =============================================================================
-- PERIODIC TASKS
-- =============================================================================

-- Auto-save handled by ProfileStoreCore

-- Restaurant income tick handled by RestaurantTycoon

-- Hazard system runs independently

-- Multiplayer sync runs independently

-- =============================================================================
-- STARTUP
-- =============================================================================

ServerMain.Initialize()

print("[ServerMain] Server fully started")

return ServerMain