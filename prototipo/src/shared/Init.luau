--!strict
-- Init: Shared initialization module, loads all shared systems

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Init = {}

-- =============================================================================
-- MODULE LOADING ORDER
-- =============================================================================

local function loadSharedModules()
    -- Config first (no dependencies)
    local Config = require(script.Config.Config)

    -- Asset manifest
    local AssetManifest = require(script.AssetManifest)

    -- Components
    local FoodBuilder = require(script.Components.FoodBuilder)
    local MutationSystem = require(script.Components.MutationSystem)

    -- Remote gateway (shared)
    local RemoteGateway = require(script.RemoteGateway)

    -- Return all modules
    return {
        Config = Config,
        AssetManifest = AssetManifest,
        FoodBuilder = FoodBuilder,
        MutationSystem = MutationSystem,
        RemoteGateway = RemoteGateway,
    }
end

-- =============================================================================
-- CLIENT INITIALIZATION
-- =============================================================================

function Init.Client()
    if not RunService:IsClient() then return end

    print("[Init] Initializing client shared modules...")

    local modules = loadSharedModules()

    -- Initialize remote gateway
    modules.RemoteGateway.Initialize()

    -- Preload assets
    task.spawn(function()
        modules.AssetManifest.PreloadAll()
    end)

    print("[Init] Client shared modules ready")
    return modules
end

-- =============================================================================
-- SERVER INITIALIZATION
-- =============================================================================

function Init.Server()
    if not RunService:IsServer() then return end

    print("[Init] Initializing server shared modules...")

    local modules = loadSharedModules()

    -- Initialize remote gateway
    modules.RemoteGateway.Initialize()

    print("[Init] Server shared modules ready")
    return modules
end

-- =============================================================================
-- AUTO-INITIALIZE BASED ON CONTEXT
-- =============================================================================

if RunService:IsClient() then
    Init.Client()
elseif RunService:IsServer() then
    Init.Server()
end

return Init