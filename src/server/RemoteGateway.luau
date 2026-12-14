--!strict
-- RemoteGateway: Server-authoritative networking with rate limiting and distance validation

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local RemoteGateway = {}

export type RemoteHandler = (player: Player, ...any) -> ()
export type ValidationResult = { success: boolean, error: string? }

-- Rate limiting configuration
local RATE_LIMITS: { [string]: { maxRequests: number, windowSeconds: number } } = {
    -- Player actions
    ["PickupFood"] = { maxRequests = 10, windowSeconds = 1 },
    ["DropFood"] = { maxRequests = 5, windowSeconds = 1 },
    ["EatFood"] = { maxRequests = 3, windowSeconds = 1 },
    ["UseItem"] = { maxRequests = 10, windowSeconds = 1 },

    -- Movement/Physics
    ["RequestStackSync"] = { maxRequests = 20, windowSeconds = 1 },
    ["ReportPosition"] = { maxRequests = 30, windowSeconds = 1 },

    -- Restaurant
    ["BuyRestaurantSlot"] = { maxRequests = 5, windowSeconds = 10 },
    ["UpgradeRestaurant"] = { maxRequests = 2, windowSeconds = 30 },
    ["CollectIncome"] = { maxRequests = 3, windowSeconds = 10 },
    ["PlaceFoodInSlot"] = { maxRequests = 10, windowSeconds = 1 },

    -- Pets
    ["EquipPet"] = { maxRequests = 5, windowSeconds = 5 },
    ["FeedPet"] = { maxRequests = 10, windowSeconds = 10 },
    ["EvolvePet"] = { maxRequests = 2, windowSeconds = 60 },
    ["UsePetSkill"] = { maxRequests = 5, windowSeconds = 5 },

    -- Progression
    ["AllocateStatPoints"] = { maxRequests = 10, windowSeconds = 5 },
    ["Rebirth"] = { maxRequests = 1, windowSeconds = 300 },
    ["BuyUpgrade"] = { maxRequests = 5, windowSeconds = 10 },

    -- Social/Trading
    ["InitiateTrade"] = { maxRequests = 3, windowSeconds = 30 },
    ["AcceptTrade"] = { maxRequests = 3, windowSeconds = 30 },
    ["SendGift"] = { maxRequests = 5, windowSeconds = 60 },
}

-- Distance validation (studs)
local MAX_INTERACTION_DISTANCE = 50
local MAX_PICKUP_DISTANCE = 15
local MAX_RESTAURANT_DISTANCE = 100

-- Request tracking
local requestCounts: { [number]: { [string]: { count: number, windowStart: number } } } = {}
local pendingValidations: { [number]: { [string]: number } } = {}

-- RemoteEvents/Functions (reuse existing Remotes folder so cross-VM calls share exact live remotes!)
local existingRemotes = ReplicatedStorage:FindFirstChild("Remotes")
local remotesFolder: Folder
if existingRemotes and existingRemotes:IsA("Folder") then
    remotesFolder = existingRemotes
else
    local created = Instance.new("Folder")
    created.Name = "Remotes"
    created.Parent = ReplicatedStorage
    remotesFolder = created
end

local remoteEvents: { [string]: RemoteEvent } = {}
local remoteFunctions: { [string]: RemoteFunction } = {}

-- =============================================================================
-- REMOTE REGISTRATION
-- =============================================================================

function RemoteGateway.RegisterEvent(name: string): RemoteEvent
    if remoteEvents[name] and remoteEvents[name].Parent then
        return remoteEvents[name]
    end
    local existing = remotesFolder:FindFirstChild(name)
    if existing and existing:IsA("RemoteEvent") then
        remoteEvents[name] = existing
        return existing
    end

    local event = Instance.new("RemoteEvent")
    event.Name = name
    event.Parent = remotesFolder
    remoteEvents[name] = event
    return event
end

function RemoteGateway.RegisterFunction(name: string): RemoteFunction
    if remoteFunctions[name] and remoteFunctions[name].Parent then
        return remoteFunctions[name]
    end
    local existing = remotesFolder:FindFirstChild(name)
    if existing and existing:IsA("RemoteFunction") then
        remoteFunctions[name] = existing
        return existing
    end

    local func = Instance.new("RemoteFunction")
    func.Name = name
    func.Parent = remotesFolder
    remoteFunctions[name] = func
    return func
end

function RemoteGateway.GetEvent(name: string): RemoteEvent?
    local ev = remoteEvents[name]
    if ev and ev.Parent then return ev end
    local found = remotesFolder:FindFirstChild(name)
    if found and found:IsA("RemoteEvent") then
        remoteEvents[name] = found
        return found
    end
    return nil
end

function RemoteGateway.FireClient(name: string, player: Player, ...: any)
    local event = RemoteGateway.GetEvent(name)
    if event then
        event:FireClient(player, ...)
    end
end

function RemoteGateway.FireAllClients(name: string, ...: any)
    local event = RemoteGateway.GetEvent(name)
    if event then
        event:FireAllClients(...)
    end
end

function RemoteGateway.GetFunction(name: string): RemoteFunction?
    local fn = remoteFunctions[name]
    if fn and fn.Parent then return fn end
    local found = remotesFolder:FindFirstChild(name)
    if found and found:IsA("RemoteFunction") then
        remoteFunctions[name] = found
        return found
    end
    return nil
end

-- =============================================================================
-- RATE LIMITING
-- =============================================================================

local function checkRateLimit(player: Player, remoteName: string): ValidationResult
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
        return { success = true } -- No limit configured
    end

    local tracker = requestCounts[userId][remoteName]

    -- Reset window if expired
    if now - tracker.windowStart >= limitConfig.windowSeconds then
        tracker.count = 0
        tracker.windowStart = now
    end

    tracker.count += 1

    if tracker.count > limitConfig.maxRequests then
        warn(string.format("[RemoteGateway] Rate limit exceeded: %s by %s (%d/%d)",
            remoteName, player.Name, tracker.count, limitConfig.maxRequests))
        return { success = false, error = "Rate limit exceeded" }
    end

    return { success = true }
end

-- Clean up old rate limit data
task.spawn(function()
    while true do
        task.wait(60)
        local now = os.clock()
        for userId, remotes in pairs(requestCounts) do
            for remoteName, tracker in pairs(remotes) do
                if now - tracker.windowStart > 120 then
                    remotes[remoteName] = nil
                end
            end
            if next(remotes) == nil then
                requestCounts[userId] = nil
            end
        end
    end
end)

-- =============================================================================
-- DISTANCE VALIDATION
-- =============================================================================

local function validateDistance(player: Player, targetPosition: Vector3, maxDistance: number): ValidationResult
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
    return validateDistance(player, targetPosition, MAX_PICKUP_DISTANCE)
end

function RemoteGateway.ValidateInteractionDistance(player: Player, targetPosition: Vector3): ValidationResult
    return validateDistance(player, targetPosition, MAX_INTERACTION_DISTANCE)
end

function RemoteGateway.ValidateRestaurantDistance(player: Player, targetPosition: Vector3): ValidationResult
    return validateDistance(player, targetPosition, MAX_RESTAURANT_DISTANCE)
end

-- =============================================================================
-- SERVER-SIDE HANDLERS
-- =============================================================================

local eventHandlers: { [string]: RemoteHandler } = {}
local functionHandlers: { [string]: RemoteHandler } = {}

function RemoteGateway.OnServerEvent(remoteName: string, handler: RemoteHandler)
    local event = RemoteGateway.RegisterEvent(remoteName)
    eventHandlers[remoteName] = handler

    event.OnServerEvent:Connect(function(player: Player, ...: any)
        -- Rate limit check
        local rateLimitResult = checkRateLimit(player, remoteName)
        if not rateLimitResult.success then
            return
        end

        -- Call handler
        local success, err = pcall(handler, player, ...)
        if not success then
            warn("[RemoteGateway] Handler error for", remoteName, ":", err)
        end
    end)
end

function RemoteGateway.OnServerInvoke(remoteName: string, handler: RemoteHandler)
    local func = RemoteGateway.RegisterFunction(remoteName)
    functionHandlers[remoteName] = handler

    func.OnServerInvoke = function(player: Player, ...: any): any
        -- Rate limit check
        local rateLimitResult = checkRateLimit(player, remoteName)
        if not rateLimitResult.success then
            return { success = false, error = rateLimitResult.error }
        end

        -- Call handler
        local success, result = pcall(handler, player, ...)
        if not success then
            warn("[RemoteGateway] Function handler error for", remoteName, ":", result)
            return { success = false, error = "Internal error" }
        end

        return result
    end
end

-- =============================================================================
-- CLIENT-SIDE HELPERS
-- =============================================================================

function RemoteGateway.FireServer(remoteName: string, ...: any)
    local event = remoteEvents[remoteName]
    if not event then
        event = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(remoteName) :: RemoteEvent
        remoteEvents[remoteName] = event
    end
    event:FireServer(...)
end

function RemoteGateway.InvokeServer(remoteName: string, ...: any): any
    local func = remoteFunctions[remoteName]
    if not func then
        func = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(remoteName) :: RemoteFunction
        remoteFunctions[remoteName] = func
    end
    return func:InvokeServer(...)
end

function RemoteGateway.OnClientEvent(remoteName: string, handler: (...any) -> ())
    local event = remoteEvents[remoteName]
    if not event then
        event = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(remoteName) :: RemoteEvent
        remoteEvents[remoteName] = event
    end
    event.OnClientEvent:Connect(handler)
end

-- =============================================================================
-- BATCH UPDATES (for high-frequency sync)
-- =============================================================================

local batchQueue: { [number]: { [string]: any } } = {}
local BATCH_FLUSH_INTERVAL = 1/30 -- 30 Hz

function RemoteGateway.QueueBatchUpdate(player: Player, key: string, data: any)
    if not batchQueue[player.UserId] then
        batchQueue[player.UserId] = {}
    end
    batchQueue[player.UserId][key] = data
end

function RemoteGateway.FlushBatchUpdates(player: Player)
    local queue = batchQueue[player.UserId]
    if not queue or next(queue) == nil then return end

    local event = RemoteGateway.GetEvent("BatchUpdate")
    if event then
        event:FireClient(player, queue)
    end
    batchQueue[player.UserId] = {}
end

-- Periodic batch flush
RunService.Heartbeat:Connect(function()
    for _, player in ipairs(Players:GetPlayers()) do
        RemoteGateway.FlushBatchUpdates(player)
    end
end)

-- =============================================================================
-- PLAYER LIFECYCLE
-- =============================================================================

Players.PlayerRemoving:Connect(function(player)
    requestCounts[player.UserId] = nil
    batchQueue[player.UserId] = nil
    pendingValidations[player.UserId] = nil
end)

-- =============================================================================
-- DEFAULT REMOTES REGISTRATION
-- =============================================================================

-- Core gameplay
RemoteGateway.RegisterEvent("PickupFood")
RemoteGateway.RegisterEvent("DropFood")
RemoteGateway.RegisterEvent("EatFood")
RemoteGateway.RegisterEvent("StackUpdate")

-- Restaurant
RemoteGateway.RegisterEvent("BuyRestaurantSlot")
RemoteGateway.RegisterEvent("UpgradeRestaurant")
RemoteGateway.RegisterEvent("CollectIncome")
RemoteGateway.RegisterEvent("PlaceFoodInSlot")
RemoteGateway.RegisterFunction("GetRestaurantData")

-- Pets
RemoteGateway.RegisterEvent("EquipPet")
RemoteGateway.RegisterEvent("FeedPet")
RemoteGateway.RegisterEvent("EvolvePet")
RemoteGateway.RegisterEvent("UsePetSkill")
RemoteGateway.RegisterFunction("GetPetData")

-- Progression
RemoteGateway.RegisterEvent("AllocateStatPoints")
RemoteGateway.RegisterEvent("Rebirth")
RemoteGateway.RegisterEvent("BuyUpgrade")
RemoteGateway.RegisterFunction("GetProfileData")

-- Social
RemoteGateway.RegisterFunction("InitiateTrade")
RemoteGateway.RegisterFunction("AcceptTrade")
RemoteGateway.RegisterFunction("SendGift")

-- Batch
RemoteGateway.RegisterEvent("BatchUpdate")

RemoteGateway.RATE_LIMITS = RATE_LIMITS

return RemoteGateway