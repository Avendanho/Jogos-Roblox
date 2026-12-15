--!strict
-- HazardSystem: 5 environmental hazard types with telegraphing, damage, and stack destabilization

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.shared.Config.Config)
local BalanceModel = require(ReplicatedStorage.shared.Components.BalanceModel)
local RemoteGateway = require(script.Parent.RemoteGateway)

local HazardSystem = {}

export type HazardType = "Gate" | "Conveyor" | "WetFloor" | "Fan" | "NPCCart"

export type HazardConfig = {
    type: HazardType,
    name: string,
    damage: number,
    stackDestabilization: number, -- Force applied to stack
    telegraphTime: number, -- Seconds before activation
    activeTime: number, -- How long hazard stays active
    cooldown: number, -- Time between activations
    visualEffect: string, -- Asset ID for visual
    soundEffect: string, -- Asset ID for sound
}

export type ActiveHazard = {
    id: string,
    type: HazardType,
    config: HazardConfig,
    position: Vector3,
    rotation: CFrame,
    size: Vector3,
    state: "telegraphing" | "active" | "cooldown" | "inactive",
    activationTime: number,
    telegraphStartTime: number,
    connections: { RBXScriptConnection },
    visualParts: { BasePart },
}

-- Hazard configurations
local HAZARD_CONFIGS: { [HazardType]: HazardConfig } = {
    Gate = {
        type = "Gate",
        name = "Portão Giratório",
        damage = 10,
        stackDestabilization = 15,
        telegraphTime = 1.5,
        activeTime = 3,
        cooldown = 8,
        visualEffect = "rbxassetid://0", -- Gate model
        soundEffect = "rbxassetid://0",
    },
    Conveyor = {
        type = "Conveyor",
        name = "Esteira Rolante",
        damage = 5,
        stackDestabilization = 8,
        telegraphTime = 1,
        activeTime = 5,
        cooldown = 10,
        visualEffect = "rbxassetid://0",
        soundEffect = "rbxassetid://0",
    },
    WetFloor = {
        type = "WetFloor",
        name = "Piso Molhado",
        damage = 0,
        stackDestabilization = 20,
        telegraphTime = 2,
        activeTime = 8,
        cooldown = 15,
        visualEffect = "rbxassetid://0",
        soundEffect = "rbxassetid://0",
    },
    Fan = {
        type = "Fan",
        name = "Ventilador Industrial",
        damage = 8,
        stackDestabilization = 12,
        telegraphTime = 1,
        activeTime = 4,
        cooldown = 12,
        visualEffect = "rbxassetid://0",
        soundEffect = "rbxassetid://0",
    },
    NPCCart = {
        type = "NPCCart",
        name = "Carrinho de NPC",
        damage = 15,
        stackDestabilization = 25,
        telegraphTime = 2.5,
        activeTime = 6,
        cooldown = 20,
        visualEffect = "rbxassetid://0",
        soundEffect = "rbxassetid://0",
    },
}

-- Active hazards in the world
local activeHazards: { [string]: ActiveHazard } = {}
local hazardIdCounter = 0

-- Sector hazard spawn configurations
local SECTOR_HAZARD_SPAWNS: { [number]: { { type: HazardType, position: Vector3, rotation: CFrame, size: Vector3 } } } = {
    [1] = { -- Iniciante - Park
        { type = "WetFloor", position = Vector3.new(0, 0.5, 20), rotation = CFrame.new(), size = Vector3.new(10, 1, 10) },
        { type = "Gate", position = Vector3.new(15, 3, 35), rotation = CFrame.Angles(0, math.rad(90), 0), size = Vector3.new(5, 6, 2) },
    },
    [2] = { -- Urbano - Downtown
        { type = "Conveyor", position = Vector3.new(-10, 0.5, 30), rotation = CFrame.new(), size = Vector3.new(8, 1, 20) },
        { type = "Fan", position = Vector3.new(20, 5, 15), rotation = CFrame.Angles(math.rad(-90), 0, 0), size = Vector3.new(4, 4, 4) },
        { type = "NPCCart", position = Vector3.new(0, 0.5, 50), rotation = CFrame.new(), size = Vector3.new(4, 2, 6) },
    },
    [3] = { -- Praia - Beach
        { type = "WetFloor", position = Vector3.new(-20, 0.5, 10), rotation = CFrame.new(), size = Vector3.new(15, 1, 15) },
        { type = "Fan", position = Vector3.new(25, 4, -10), rotation = CFrame.Angles(math.rad(-90), 0, 0), size = Vector3.new(5, 5, 5) },
    },
    [4] = { -- Floresta - Forest
        { type = "Gate", position = Vector3.new(-15, 3, 25), rotation = CFrame.Angles(0, math.rad(45), 0), size = Vector3.new(6, 7, 2) },
        { type = "NPCCart", position = Vector3.new(10, 0.5, 40), rotation = CFrame.new(), size = Vector3.new(4, 2, 6) },
    },
    [5] = { -- Vulcão - Volcano
        { type = "Conveyor", position = Vector3.new(0, 0.5, 30), rotation = CFrame.new(), size = Vector3.new(10, 1, 25) },
        { type = "Fan", position = Vector3.new(-20, 6, 0), rotation = CFrame.Angles(math.rad(-90), 0, 0), size = Vector3.new(6, 6, 6) },
        { type = "Gate", position = Vector3.new(20, 4, -15), rotation = CFrame.Angles(0, math.rad(90), 0), size = Vector3.new(5, 8, 2) },
    },
    [6] = { -- Espaço - Space
        { type = "Fan", position = Vector3.new(0, 5, 20), rotation = CFrame.Angles(math.rad(-90), 0, 0), size = Vector3.new(8, 8, 8) },
        { type = "Conveyor", position = Vector3.new(-15, 0.5, 0), rotation = CFrame.Angles(0, math.rad(90), 0), size = Vector3.new(10, 1, 30) },
    },
    [7] = { -- Cidade Futurista - Cyber City
        { type = "Conveyor", position = Vector3.new(0, 0.5, 25), rotation = CFrame.new(), size = Vector3.new(12, 1, 30) },
        { type = "Fan", position = Vector3.new(20, 5, -10), rotation = CFrame.Angles(math.rad(-90), 0, 0), size = Vector3.new(5, 5, 5) },
        { type = "Gate", position = Vector3.new(-18, 4, 15), rotation = CFrame.Angles(0, math.rad(45), 0), size = Vector3.new(5, 7, 2) },
        { type = "NPCCart", position = Vector3.new(0, 0.5, 50), rotation = CFrame.new(), size = Vector3.new(4, 2, 6) },
    },
    [8] = { -- Dimensão dos Doces - Candy Dimension
        { type = "WetFloor", position = Vector3.new(-10, 0.5, 15), rotation = CFrame.new(), size = Vector3.new(20, 1, 20) },
        { type = "Fan", position = Vector3.new(0, 6, 0), rotation = CFrame.Angles(math.rad(-90), 0, 0), size = Vector3.new(8, 8, 8) },
        { type = "Gate", position = Vector3.new(15, 4, -20), rotation = CFrame.Angles(0, math.rad(90), 0), size = Vector3.new(6, 8, 2) },
        { type = "Conveyor", position = Vector3.new(-20, 0.5, -10), rotation = CFrame.Angles(0, math.rad(90), 0), size = Vector3.new(10, 1, 25) },
    },
}

-- =============================================================================
-- HAZARD CREATION
-- =============================================================================

function HazardSystem.CreateHazard(hazardType: HazardType, position: Vector3, rotation: CFrame, size: Vector3): ActiveHazard
    hazardIdCounter += 1
    local config = HAZARD_CONFIGS[hazardType]

    local hazard: ActiveHazard = {
        id = "hazard_" .. hazardIdCounter,
        type = hazardType,
        config = config,
        position = position,
        rotation = rotation,
        size = size,
        state = "inactive",
        activationTime = 0,
        telegraphStartTime = 0,
        connections = {},
        visualParts = {},
    }

    -- Create visual representation
    hazard.visualParts = HazardSystem.CreateVisualParts(hazard)

    activeHazards[hazard.id] = hazard
    HazardSystem.StartHazardCycle(hazard)

    return hazard
end

function HazardSystem.CreateVisualParts(hazard: ActiveHazard): { BasePart }
    local parts: { BasePart } = {}
    local config = hazard.config

    -- Base platform/area indicator
    local base = Instance.new("Part")
    base.Name = "HazardBase_" .. hazard.type
    base.Size = hazard.size
    base.CFrame = hazard.rotation * CFrame.new(hazard.position)
    base.Anchored = true
    base.CanCollide = false
    base.Transparency = 0.7
    base.Material = Enum.Material.Neon
    base.Color = HazardSystem.GetHazardColor(hazard.type)
    base.Parent = workspace
    table.insert(parts, base)

    -- Telegraph indicator (expanding ring)
    local telegraph = Instance.new("Part")
    telegraph.Name = "TelegraphRing"
    telegraph.Size = Vector3.new(hazard.size.X * 1.2, 0.2, hazard.size.Z * 1.2)
    telegraph.CFrame = base.CFrame * CFrame.new(0, hazard.size.Y/2 + 0.5, 0)
    telegraph.Anchored = true
    telegraph.CanCollide = false
    telegraph.Transparency = 1
    telegraph.Material = Enum.Material.Neon
    telegraph.Color = HazardSystem.GetHazardColor(hazard.type)
    telegraph.Shape = Enum.PartType.Cylinder
    telegraph.Orientation = Vector3.new(90, 0, 0)
    telegraph.Parent = workspace
    table.insert(parts, telegraph)

    -- Type-specific visuals
    if hazard.type == "Gate" then
        local gate = Instance.new("Part")
        gate.Name = "GateBar"
        gate.Size = Vector3.new(2, hazard.size.Y, 0.5)
        gate.CFrame = base.CFrame
        gate.Anchored = true
        gate.CanCollide = true
        gate.Material = Enum.Material.Metal
        gate.Color = Color3.fromRGB(100, 100, 120)
        gate.Parent = workspace
        table.insert(parts, gate)
    elseif hazard.type == "Fan" then
        local blades = Instance.new("Part")
        blades.Name = "FanBlades"
        blades.Size = Vector3.new(hazard.size.X, 0.2, hazard.size.Z)
        blades.CFrame = base.CFrame * CFrame.new(0, hazard.size.Y/2 + 1, 0)
        blades.Anchored = true
        blades.CanCollide = false
        blades.Material = Enum.Material.Plastic
        blades.Color = Color3.fromRGB(150, 150, 150)
        blades.Parent = workspace
        table.insert(parts, blades)
    elseif hazard.type == "NPCCart" then
        local cart = Instance.new("Part")
        cart.Name = "NPCCart"
        cart.Size = hazard.size
        cart.CFrame = base.CFrame
        cart.Anchored = true
        cart.CanCollide = true
        cart.Material = Enum.Material.Wood
        cart.Color = Color3.fromRGB(139, 100, 60)
        cart.Parent = workspace
        table.insert(parts, cart)
    end

    return parts
end

function HazardSystem.GetHazardColor(hazardType: HazardType): Color3
    local colors: { [HazardType]: Color3 } = {
        Gate = Color3.fromRGB(255, 100, 100),
        Conveyor = Color3.fromRGB(100, 200, 255),
        WetFloor = Color3.fromRGB(100, 150, 255),
        Fan = Color3.fromRGB(255, 200, 100),
        NPCCart = Color3.fromRGB(255, 150, 50),
    }
    return colors[hazardType] or Color3.new(1, 1, 1)
end

-- =============================================================================
-- HAZARD LIFECYCLE
-- =============================================================================

function HazardSystem.StartHazardCycle(hazard: ActiveHazard)
    local config = hazard.config

    local function cycle()
        while hazard.state ~= "destroyed" do
            -- Telegraph phase
            hazard.state = "telegraphing"
            hazard.telegraphStartTime = os.clock()
            HazardSystem.StartTelegraph(hazard)

            task.wait(config.telegraphTime)

            if hazard.state == "destroyed" then break end

            -- Active phase
            hazard.state = "active"
            hazard.activationTime = os.clock()
            HazardSystem.ActivateHazard(hazard)

            task.wait(config.activeTime)

            if hazard.state == "destroyed" then break end

            -- Cooldown phase
            hazard.state = "cooldown"
            HazardSystem.DeactivateHazard(hazard)

            task.wait(config.cooldown)
        end
    end

    task.spawn(cycle)
end

function HazardSystem.StartTelegraph(hazard: ActiveHazard)
    local telegraphPart = nil
    for _, part in ipairs(hazard.visualParts) do
        if part.Name == "TelegraphRing" then
            telegraphPart = part
            break
        end
    end

    if not telegraphPart then return end

    -- Expanding ring animation
    local tween = TweenService:Create(telegraphPart, TweenInfo.new(hazard.config.telegraphTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(hazard.size.X * 2, 0.2, hazard.size.Z * 2),
        Transparency = 0.3,
    })
    tween:Play()

    -- Warning sound
    -- SoundService:PlayLocalSound(hazard.config.soundEffect) -- Would need client replication
end

function HazardSystem.ActivateHazard(hazard: ActiveHazard)
    local config = hazard.config

    -- Visual feedback
    for _, part in ipairs(hazard.visualParts) do
        if part.Name == "TelegraphRing" then
            part.Transparency = 1
        elseif part.Name == "HazardBase_" .. hazard.type then
            part.Transparency = 0.3
            part.Material = Enum.Material.Neon
        end
    end

    -- Type-specific activation
    if hazard.type == "Gate" then
        HazardSystem.ActivateGate(hazard)
    elseif hazard.type == "Conveyor" then
        HazardSystem.ActivateConveyor(hazard)
    elseif hazard.type == "WetFloor" then
        HazardSystem.ActivateWetFloor(hazard)
    elseif hazard.type == "Fan" then
        HazardSystem.ActivateFan(hazard)
    elseif hazard.type == "NPCCart" then
        HazardSystem.ActivateNPCCart(hazard)
    end

    -- Touch detection
    local basePart = hazard.visualParts[1]
    if basePart then
        local connection = basePart.Touched:Connect(function(hit)
            HazardSystem.OnPlayerTouch(hazard, hit)
        end)
        table.insert(hazard.connections, connection)
    end
end

function HazardSystem.DeactivateHazard(hazard: ActiveHazard)
    -- Remove touch connections
    for _, conn in ipairs(hazard.connections) do
        conn:Disconnect()
    end
    hazard.connections = {}

    -- Reset visuals
    for _, part in ipairs(hazard.visualParts) do
        if part.Name == "HazardBase_" .. hazard.type then
            part.Transparency = 0.7
            part.Material = Enum.Material.Neon
        end
    end

    -- Type-specific deactivation
    if hazard.type == "Gate" then
        HazardSystem.DeactivateGate(hazard)
    elseif hazard.type == "Fan" then
        HazardSystem.DeactivateFan(hazard)
    elseif hazard.type == "NPCCart" then
        HazardSystem.DeactivateNPCCart(hazard)
    end
end

function HazardSystem.DestroyHazard(hazard: ActiveHazard)
    hazard.state = "destroyed"
    HazardSystem.DeactivateHazard(hazard)

    for _, part in ipairs(hazard.visualParts) do
        part:Destroy()
    end

    activeHazards[hazard.id] = nil
end

-- =============================================================================
-- TYPE-SPECIFIC BEHAVIORS
-- =============================================================================

function HazardSystem.ActivateGate(hazard: ActiveHazard)
    local gatePart = nil
    for _, part in ipairs(hazard.visualParts) do
        if part.Name == "GateBar" then
            gatePart = part
            break
        end
    end

    if gatePart then
        -- Rotate gate
        local tween = TweenService:Create(gatePart, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            CFrame = gatePart.CFrame * CFrame.Angles(0, 0, math.rad(90))
        })
        tween:Play()

        -- Rotate back after active time
        task.delay(hazard.config.activeTime - 0.5, function()
            if hazard.state ~= "destroyed" then
                local tween2 = TweenService:Create(gatePart, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
                    CFrame = gatePart.CFrame * CFrame.Angles(0, 0, math.rad(-90))
                })
                tween2:Play()
            end
        end)
    end
end

function HazardSystem.DeactivateGate(hazard: ActiveHazard)
    -- Gate returns to original position in ActivateGate's delayed tween
end

function HazardSystem.ActivateConveyor(hazard: ActiveHazard)
    -- Conveyor moves players/items in its direction
    local basePart = hazard.visualParts[1]
    if not basePart then return end

    local direction = hazard.rotation.LookVector
    local speed = 20 -- studs/sec

    local connection = RunService.Heartbeat:Connect(function(dt)
        if hazard.state ~= "active" then return end

        -- Move touching parts
        local touchingParts = basePart:GetTouchingParts()
        for _, part in ipairs(touchingParts) do
            if part:IsA("BasePart") and not part.Anchored then
                local velocity = direction * speed
                part.AssemblyLinearVelocity = Vector3.new(velocity.X, part.AssemblyLinearVelocity.Y, velocity.Z)
            end
        end
    end)
    table.insert(hazard.connections, connection)
end

function HazardSystem.ActivateWetFloor(hazard: ActiveHazard)
    -- Wet floor reduces friction, causes sliding
    local basePart = hazard.visualParts[1]
    if not basePart then return end

    local connection = RunService.Heartbeat:Connect(function()
        if hazard.state ~= "active" then return end

        local touchingParts = basePart:GetTouchingParts()
        for _, part in ipairs(touchingParts) do
            if part:IsA("BasePart") and not part.Anchored then
                -- Reduce friction
                local phys = part.CustomPhysicalProperties
                part.CustomPhysicalProperties = PhysicalProperties.new(
                    if phys then phys.Density else 1,
                    0.1, -- Very low friction
                    if phys then phys.Elasticity else 0.5,
                    if phys then phys.FrictionWeight else 1,
                    if phys then phys.ElasticityWeight else 1
                )
            end
        end
    end)
    table.insert(hazard.connections, connection)
end

function HazardSystem.ActivateFan(hazard: ActiveHazard)
    local bladesPart = nil
    for _, part in ipairs(hazard.visualParts) do
        if part.Name == "FanBlades" then
            bladesPart = part
            break
        end
    end

    if bladesPart then
        -- Spin blades
        local connection = RunService.Heartbeat:Connect(function(dt)
            if hazard.state ~= "active" then return end
            bladesPart.CFrame = bladesPart.CFrame * CFrame.Angles(0, math.rad(360 * dt), 0)
        end)
        table.insert(hazard.connections, connection)
    end

    -- Push players upward and outward
    local basePart = hazard.visualParts[1]
    if basePart then
        local connection = RunService.Heartbeat:Connect(function(dt)
            if hazard.state ~= "active" then return end

            local touchingParts = basePart:GetTouchingParts()
            for _, part in ipairs(touchingParts) do
                if part:IsA("BasePart") and not part.Anchored then
                    -- Upward force + outward push
                    local upForce = Vector3.new(0, 50, 0)
                    local outwardForce = (part.Position - basePart.Position).Unit * 30
                    outwardForce = Vector3.new(outwardForce.X, 0, outwardForce.Z)
                    part:ApplyImpulse(upForce + outwardForce)
                end
            end
        end)
        table.insert(hazard.connections, connection)
    end
end

function HazardSystem.DeactivateFan(hazard: ActiveHazard)
    -- Restore friction for parts that were on fan
    -- (In practice, would track affected parts)
end

function HazardSystem.ActivateNPCCart(hazard: ActiveHazard)
    local cartPart = nil
    for _, part in ipairs(hazard.visualParts) do
        if part.Name == "NPCCart" then
            cartPart = part
            break
        end
    end

    if cartPart then
        -- Move cart along path
        local startPos = hazard.position
        local endPos = hazard.position + hazard.rotation.LookVector * 50
        local duration = hazard.config.activeTime

        local tween = TweenService:Create(cartPart, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
            CFrame = CFrame.new(endPos, endPos + hazard.rotation.LookVector) * hazard.rotation
        })
        tween:Play()
    end
end

function HazardSystem.DeactivateNPCCart(hazard: ActiveHazard)
    -- Cart returns or despawns
end

-- =============================================================================
-- PLAYER INTERACTION
-- =============================================================================

function HazardSystem.OnPlayerTouch(hazard: ActiveHazard, hit: BasePart)
    local character = hit:FindFirstAncestorOfClass("Model")
    if not character then return end

    local player = Players:GetPlayerFromCharacter(character)
    if not player then return end

    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid then return end

    -- Apply damage
    if hazard.config.damage > 0 then
        humanoid:TakeDamage(hazard.config.damage)
    end

    -- Apply stack destabilization
    if hazard.config.stackDestabilization > 0 then
        HazardSystem.ApplyStackDestabilization(player, hazard.config.stackDestabilization, hazard.type)
    end

    -- Knockback
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if rootPart then
        local knockbackDirection = (rootPart.Position - hazard.position).Unit
        knockbackDirection = Vector3.new(knockbackDirection.X, 0.5, knockbackDirection.Z).Unit
        rootPart:ApplyImpulse(knockbackDirection * 50)
    end
end

function HazardSystem.ApplyStackDestabilization(player: Player, force: number, hazardType: HazardType)
    -- Get player's current stack from BalanceModel
    local stackState = BalanceModel.GetPlayerStackState(player.UserId)
    if not stackState or #stackState.items == 0 then return end

    -- Apply external force to stack physics
    BalanceModel.ApplyExternalForce(player.UserId, Vector3.new(
        math.random(-force, force),
        force * 0.5,
        math.random(-force, force)
    ))

    -- Notify client for visual feedback
    RemoteGateway.FireClient("StackDestabilized", player, hazardType, force)
end

-- =============================================================================
-- SECTOR INITIALIZATION
-- =============================================================================

function HazardSystem.InitializeSector(sectorId: number)
    local spawns = SECTOR_HAZARD_SPAWNS[sectorId]
    if not spawns then return end

    for _, spawn in ipairs(spawns) do
        HazardSystem.CreateHazard(spawn.type, spawn.position, spawn.rotation, spawn.size)
    end
end

function HazardSystem.CleanupSector(sectorId: number)
    -- Destroy all hazards (in practice, would track by sector)
    for id, hazard in pairs(activeHazards) do
        HazardSystem.DestroyHazard(hazard)
    end
end

-- =============================================================================
-- REMOTE HANDLERS
-- =============================================================================

RemoteGateway.OnServerInvoke("GetActiveHazards", function(player: Player)
    local hazardsData = {}
    for _, hazard in pairs(activeHazards) do
        table.insert(hazardsData, {
            id = hazard.id,
            type = hazard.type,
            position = hazard.position,
            rotation = hazard.rotation,
            size = hazard.size,
            state = hazard.state,
            telegraphTimeRemaining = hazard.state == "telegraphing" and (hazard.config.telegraphTime - (os.clock() - hazard.telegraphStartTime)) or 0,
            activeTimeRemaining = hazard.state == "active" and (hazard.config.activeTime - (os.clock() - hazard.activationTime)) or 0,
        })
    end
    return hazardsData
end)

HazardSystem.HAZARD_CONFIGS = HAZARD_CONFIGS
HazardSystem.SECTOR_HAZARD_SPAWNS = SECTOR_HAZARD_SPAWNS

return HazardSystem