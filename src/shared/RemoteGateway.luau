--!strict
-- RemoteGateway (Shared): RemoteEvent/Function definitions and helpers for both client and server

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RemoteGateway = {}

export type RemoteHandler = (player: Player, ...any) -> ()
export type ValidationResult = { success: boolean, error: string? }

-- =============================================================================
-- REMOTE NAMES (Constants to prevent typos)
-- =============================================================================

RemoteGateway.Remotes = {
    -- Core Data
    PlayerDataLoaded = "PlayerDataLoaded",
    PlayerDataSaved = "PlayerDataSaved",
    MoneyChanged = "MoneyChanged",
    XPChanged = "XPChanged",
    LevelUp = "LevelUp",
    Rebirth = "Rebirth",

    -- Food & Stack
    PickupFood = "PickupFood",
    DropFood = "DropFood",
    EatFood = "EatFood",
    FoodPickup = "FoodPickup",
    FoodDrop = "FoodDrop",
    FoodEaten = "FoodEaten",
    StackUpdate = "StackUpdate",
    StackDestabilized = "StackDestabilized",
    RequestStackSync = "RequestStackSync",
    StackSyncResponse = "StackSyncResponse",
    OtherPlayerStackUpdate = "OtherPlayerStackUpdate",

    -- Mutations
    MutationOccurred = "MutationOccurred",

    -- Restaurant
    BuyRestaurantSlot = "BuyRestaurantSlot",
    UpgradeRestaurant = "UpgradeRestaurant",
    RestaurantUpgraded = "RestaurantUpgraded",
    PlaceFoodInSlot = "PlaceFoodInSlot",
    SlotUpdated = "SlotUpdated",
    CollectIncome = "CollectIncome",
    IncomeCollected = "IncomeCollected",
    BuyUpgrade = "BuyUpgrade",
    UpgradePurchased = "UpgradePurchased",
    RestaurantError = "RestaurantError",
    GetRestaurantData = "GetRestaurantData",

    -- Pets
    EquipPet = "EquipPet",
    PetEquipped = "PetEquipped",
    PetUnequipped = "PetUnequipped",
    FeedPet = "FeedPet",
    PetFed = "PetFed",
    EvolvePet = "EvolvePet",
    PetLeveledUp = "PetLeveledUp",
    PetEvolved = "PetEvolved",
    UsePetSkill = "UsePetSkill",
    ExtraFoodFound = "ExtraFoodFound",
    GetPetData = "GetPetData",

    -- Progression
    AllocateStatPoints = "AllocateStatPoints",
    StatsAllocated = "StatsAllocated",
    RebirthFailed = "RebirthFailed",

    -- Trading
    InitiateTrade = "InitiateTrade",
    TradeRequested = "TradeRequested",
    AcceptTrade = "AcceptTrade",
    TradeAccepted = "TradeAccepted",
    UpdateTradeOffer = "UpdateTradeOffer",
    TradeOfferUpdated = "TradeOfferUpdated",
    ConfirmTrade = "ConfirmTrade",
    TradeConfirmed = "TradeConfirmed",
    TradeCompleted = "TradeCompleted",
    CancelTrade = "CancelTrade",
    TradeCancelled = "TradeCancelled",
    SendGift = "SendGift",
    GiftReceived = "GiftReceived",

    -- Multiplayer
    PublicStatesUpdate = "PublicStatesUpdate",
    ReportPosition = "ReportPosition",

    -- Hazards
    HazardTelegraph = "HazardTelegraph",
    HazardActivated = "HazardActivated",
    HazardDeactivated = "HazardDeactivated",
    PlayerDamaged = "PlayerDamaged",
    GetActiveHazards = "GetActiveHazards",
    ActiveHazardsUpdate = "ActiveHazardsUpdate",

    -- Errors/Feedback
    PickupFailed = "PickupFailed",

    -- Batch
    BatchUpdate = "BatchUpdate",

    -- Leaderboards
    GetLeaderboard = "GetLeaderboard",
}

-- =============================================================================
-- REMOTE INSTANCES (Cached)
-- =============================================================================

local remoteEvents: { [string]: RemoteEvent } = {}
local remoteFunctions: { [string]: RemoteFunction } = {}
local pendingClientHandlers: { [string]: { (...any) -> () } } = {}
local remotesFolder: Folder?
local clientInitialized = false

local function registerChildRemote(child: Instance)
    if child:IsA("RemoteEvent") then
        remoteEvents[child.Name] = child
        local pending = pendingClientHandlers[child.Name]
        if pending then
            for _, handler in ipairs(pending) do
                child.OnClientEvent:Connect(handler)
            end
            pendingClientHandlers[child.Name] = nil
        end
    elseif child:IsA("RemoteFunction") then
        remoteFunctions[child.Name] = child
    end
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function RemoteGateway.Initialize()
    if RunService:IsServer() then
        RemoteGateway.CreateRemotes()
    else
        RemoteGateway.InitializeClient()
    end
end

function RemoteGateway.InitializeClient()
    if clientInitialized then
        return
    end
    clientInitialized = true

    remotesFolder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder?
    if not remotesFolder then
        remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 5) :: Folder?
    end
    if not remotesFolder then
        warn("[RemoteGateway] Remotes folder not found in ReplicatedStorage yet; listeners will attach when available")
        ReplicatedStorage.ChildAdded:Connect(function(child)
            if child.Name == "Remotes" and child:IsA("Folder") then
                remotesFolder = child
                for _, c in ipairs(child:GetChildren()) do
                    registerChildRemote(c)
                end
                child.ChildAdded:Connect(registerChildRemote)
            end
        end)
        return
    end

    for _, child in ipairs(remotesFolder:GetChildren()) do
        registerChildRemote(child)
    end
    remotesFolder.ChildAdded:Connect(registerChildRemote)
end

function RemoteGateway.CreateRemotes()
    local existing = ReplicatedStorage:FindFirstChild("Remotes")
    if existing and existing:IsA("Folder") then
        remotesFolder = existing
    else
        local folder = Instance.new("Folder")
        folder.Name = "Remotes"
        folder.Parent = ReplicatedStorage
        remotesFolder = folder
    end

    for _, name in pairs(RemoteGateway.Remotes) do
        local isFunction = name:find("Get") == 1 or name:find("Initiate") == 1 or name:find("Accept") == 1 or name:find("Confirm") == 1 or name:find("Send") == 1
        local found = (remotesFolder :: Folder):FindFirstChild(name)
        if found then
            registerChildRemote(found)
        elseif isFunction then
            local func = Instance.new("RemoteFunction")
            func.Name = name
            func.Parent = remotesFolder
            remoteFunctions[name] = func
        else
            local event = Instance.new("RemoteEvent")
            event.Name = name
            event.Parent = remotesFolder
            remoteEvents[name] = event
        end
    end
end

function RemoteGateway.WaitForRemotes(_timeout: number?)
    RemoteGateway.InitializeClient()
end

-- =============================================================================
-- SERVER-SIDE API
-- =============================================================================

function RemoteGateway.OnServerEvent(remoteName: string, handler: RemoteHandler)
    assert(RunService:IsServer(), "OnServerEvent can only be called on server")

    local event = remoteEvents[remoteName]
    if not event then
        error("[RemoteGateway] RemoteEvent not found: " .. remoteName)
    end

    event.OnServerEvent:Connect(handler)
end

function RemoteGateway.OnServerInvoke(remoteName: string, handler: RemoteHandler)
    assert(RunService:IsServer(), "OnServerInvoke can only be called on server")

    local func = remoteFunctions[remoteName]
    if not func then
        error("[RemoteGateway] RemoteFunction not found: " .. remoteName)
    end

    func.OnServerInvoke = handler
end

function RemoteGateway.FireClient(player: Player, remoteName: string, ...: any)
    assert(RunService:IsServer(), "FireClient can only be called on server")

    local event = remoteEvents[remoteName]
    if not event then
        warn("[RemoteGateway] RemoteEvent not found: " .. remoteName)
        return
    end

    event:FireClient(player, ...)
end

function RemoteGateway.FireAllClients(remoteName: string, ...: any)
    assert(RunService:IsServer(), "FireAllClients can only be called on server")

    local event = remoteEvents[remoteName]
    if not event then
        warn("[RemoteGateway] RemoteEvent not found: " .. remoteName)
        return
    end

    event:FireAllClients(...)
end

function RemoteGateway.FireAllClientsExcept(exceptPlayer: Player, remoteName: string, ...: any)
    assert(RunService:IsServer(), "FireAllClientsExcept can only be called on server")

    local event = remoteEvents[remoteName]
    if not event then return end

    for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
        if player ~= exceptPlayer then
            event:FireClient(player, ...)
        end
    end
end

-- =============================================================================
-- CLIENT-SIDE API
-- =============================================================================

function RemoteGateway.FireServer(remoteName: string, ...: any)
    assert(RunService:IsClient(), "FireServer can only be called on client")

    local event = remoteEvents[remoteName]
    if not event and remotesFolder then
        local found = remotesFolder:FindFirstChild(remoteName)
        if found and found:IsA("RemoteEvent") then
            remoteEvents[remoteName] = found
            event = found
        end
    end
    if not event then
        return
    end

    event:FireServer(...)
end

function RemoteGateway.InvokeServer(remoteName: string, ...: any): any
    assert(RunService:IsClient(), "InvokeServer can only be called on client")

    local func = remoteFunctions[remoteName]
    if not func and remotesFolder then
        local found = remotesFolder:FindFirstChild(remoteName)
        if found and found:IsA("RemoteFunction") then
            remoteFunctions[remoteName] = found
            func = found
        end
    end
    if not func then
        return nil
    end

    return func:InvokeServer(...)
end

function RemoteGateway.OnClientEvent(remoteName: string, handler: (...any) -> ()): any
    assert(RunService:IsClient(), "OnClientEvent can only be called on client")

    local event = remoteEvents[remoteName]
    if not event and remotesFolder then
        local found = remotesFolder:FindFirstChild(remoteName)
        if found and found:IsA("RemoteEvent") then
            remoteEvents[remoteName] = found
            event = found
        end
    end
    if event then
        return event.OnClientEvent:Connect(handler)
    end

    -- Queue listener until the server creates/replicates this RemoteEvent
    if not pendingClientHandlers[remoteName] then
        pendingClientHandlers[remoteName] = {}
    end
    table.insert(pendingClientHandlers[remoteName], handler)
    return {
        Disconnect = function()
            local list = pendingClientHandlers[remoteName]
            if not list then return end
            for i = #list, 1, -1 do
                if list[i] == handler then
                    table.remove(list, i)
                end
            end
        end,
    }
end

-- =============================================================================
-- UTILITIES
-- =============================================================================

function RemoteGateway.GetEvent(remoteName: string): RemoteEvent?
    return remoteEvents[remoteName]
end

function RemoteGateway.GetFunction(remoteName: string): RemoteFunction?
    return remoteFunctions[remoteName]
end

-- Rate limiting helpers (server only)
local RATE_LIMITS: { [string]: { maxRequests: number, windowSeconds: number } } = {
    ["PickupFood"] = { maxRequests = 10, windowSeconds = 1 },
    ["DropFood"] = { maxRequests = 5, windowSeconds = 1 },
    ["EatFood"] = { maxRequests = 3, windowSeconds = 1 },
    ["RequestStackSync"] = { maxRequests = 20, windowSeconds = 1 },
    ["ReportPosition"] = { maxRequests = 30, windowSeconds = 1 },
    ["BuyRestaurantSlot"] = { maxRequests = 5, windowSeconds = 10 },
    ["UpgradeRestaurant"] = { maxRequests = 2, windowSeconds = 30 },
    ["CollectIncome"] = { maxRequests = 3, windowSeconds = 10 },
    ["PlaceFoodInSlot"] = { maxRequests = 10, windowSeconds = 1 },
    ["EquipPet"] = { maxRequests = 5, windowSeconds = 5 },
    ["FeedPet"] = { maxRequests = 10, windowSeconds = 10 },
    ["EvolvePet"] = { maxRequests = 2, windowSeconds = 60 },
    ["UsePetSkill"] = { maxRequests = 5, windowSeconds = 5 },
    ["AllocateStatPoints"] = { maxRequests = 10, windowSeconds = 5 },
    ["Rebirth"] = { maxRequests = 1, windowSeconds = 300 },
    ["BuyUpgrade"] = { maxRequests = 5, windowSeconds = 10 },
    ["InitiateTrade"] = { maxRequests = 3, windowSeconds = 30 },
    ["AcceptTrade"] = { maxRequests = 3, windowSeconds = 30 },
    ["SendGift"] = { maxRequests = 5, windowSeconds = 60 },
}

local requestCounts: { [number]: { [string]: { count: number, windowStart: number } } } = {}

function RemoteGateway.CheckRateLimit(player: Player, remoteName: string): ValidationResult
    assert(RunService:IsServer(), "CheckRateLimit can only be called on server")

    local userId = player.UserId
    local now = os.clock()

    if not requestCounts[userId] then
        requestCounts[userId] = {}
    end

    if not requestCounts[userId][remoteName] then
        requestCounts[userId][remoteName] = { count = 0, windowStart = now }
    end

    local limitConfig = RATE_LIMITS[remoteName]
    if not limitConfig then
        return { success = true }
    end

    local tracker = requestCounts[userId][remoteName]

    if now - tracker.windowStart >= limitConfig.windowSeconds then
        tracker.count = 0
        tracker.windowStart = now
    end

    tracker.count += 1

    if tracker.count > limitConfig.maxRequests then
        return { success = false, error = "Rate limit exceeded" }
    end

    return { success = true }
end

-- Distance validation (server only)
local MAX_INTERACTION_DISTANCE = 50
local MAX_PICKUP_DISTANCE = 15
local MAX_RESTAURANT_DISTANCE = 100

function RemoteGateway.ValidateDistance(player: Player, targetPosition: Vector3, maxDistance: number): ValidationResult
    assert(RunService:IsServer(), "ValidateDistance can only be called on server")

    local character = player.Character
    if not character then
        return { success = false, error = "No character" }
    end

    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not rootPart then
        return { success = false, error = "No HumanoidRootPart" }
    end

    local distance = (rootPart.Position - targetPosition).Magnitude
    if distance > maxDistance then
        return { success = false, error = string.format("Too far: %.1f > %d studs", distance, maxDistance) }
    end

    return { success = true }
end

function RemoteGateway.ValidatePickupDistance(player: Player, targetPosition: Vector3): ValidationResult
    return RemoteGateway.ValidateDistance(player, targetPosition, MAX_PICKUP_DISTANCE)
end

function RemoteGateway.ValidateInteractionDistance(player: Player, targetPosition: Vector3): ValidationResult
    return RemoteGateway.ValidateDistance(player, targetPosition, MAX_INTERACTION_DISTANCE)
end

function RemoteGateway.ValidateRestaurantDistance(player: Player, targetPosition: Vector3): ValidationResult
    return RemoteGateway.ValidateDistance(player, targetPosition, MAX_RESTAURANT_DISTANCE)
end

-- =============================================================================
-- BATCH UPDATES
-- =============================================================================

local batchQueue: { [number]: { [string]: any } } = {}
local BATCH_FLUSH_INTERVAL = 1/30

function RemoteGateway.QueueBatchUpdate(player: Player, key: string, data: any)
    assert(RunService:IsServer(), "QueueBatchUpdate can only be called on server")

    if not batchQueue[player.UserId] then
        batchQueue[player.UserId] = {}
    end
    batchQueue[player.UserId][key] = data
end

function RemoteGateway.FlushBatchUpdates(player: Player)
    assert(RunService:IsServer(), "FlushBatchUpdates can only be called on server")

    local queue = batchQueue[player.UserId]
    if not queue or next(queue) == nil then return end

    local event = remoteEvents["BatchUpdate"]
    if event then
        event:FireClient(player, queue)
    end
    batchQueue[player.UserId] = {}
end

-- Auto-flush on server
if RunService:IsServer() then
    RunService.Heartbeat:Connect(function()
        for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
            RemoteGateway.FlushBatchUpdates(player)
        end
    end)
end

-- Cleanup
if RunService:IsServer() then
    game:GetService("Players").PlayerRemoving:Connect(function(player)
        requestCounts[player.UserId] = nil
        batchQueue[player.UserId] = nil
    end)
end

-- Initialize immediately
RemoteGateway.Initialize()

return RemoteGateway