--!strict
-- FoodBuilder: Procedural food stack generation from components
-- Server-authoritative, deterministic stacking physics

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetManifest = require(ReplicatedStorage.shared.AssetManifest)
local Config = require(ReplicatedStorage.shared.Config.Config)

local FoodBuilder = {}

-- Component categories from Blender pipeline
type ComponentType = "base" | "eyes" | "mouth" | "accessory" | "mutation"

export type FoodComponent = {
    id: string,
    name: string,
    type: ComponentType,
    meshId: string,
    scale: Vector3,
    offset: Vector3,
    rotation: Vector3,
    material: string?,
    mutationId: string?,
}

export type FoodStackItem = {
    foodId: string,              -- AssetManifest ID
    components: { FoodComponent },
    rarity: string,
    mutation: string?,
    stackPosition: number,       -- 1 = bottom, N = top
    stability: number,           -- 0-1, item-specific stability
    wobble: number,              -- Current wobble amount 0-1
}

export type FoodStack = {
    items: { FoodStackItem },
    totalHeight: number,
    centerOfMass: Vector3,
    overallStability: number,    -- 0-1, stack stability
    isWobbling: boolean,
    wobbleDirection: Vector3,
    lastUpdate: number,
}

-- Component library (loaded from AssetManifest at runtime)
local componentLibrary: { [ComponentType]: { FoodComponent } } = {
    base = {},
    eyes = {},
    mouth = {},
    accessory = {},
    mutation = {},
}

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function FoodBuilder.Initialize()
    -- Build component library from AssetManifest
    for assetId, assetData in pairs(AssetManifest.Assets) do
        if assetData.category == "foods" then
            -- Parse components from materials/mesh naming
            local components = FoodBuilder._parseComponentsFromAsset(assetId, assetData)
            for _, comp in ipairs(components) do
                table.insert(componentLibrary[comp.type], comp)
            end
        end
    end
    print("[FoodBuilder] Initialized with",
        #componentLibrary.base, "bases,",
        #componentLibrary.eyes, "eyes,",
        #componentLibrary.mouth, "mouths,",
        #componentLibrary.accessory, "accessories")
end

function FoodBuilder._parseComponentsFromAsset(assetId: string, assetData: any): { FoodComponent }
    local components: { FoodComponent } = {}
    local idKey = assetData.asset_id or assetId or assetData.name or "food"

    -- Base mesh
    table.insert(components, {
        id = idKey .. "_base",
        name = assetData.name or idKey,
        type = "base",
        meshId = assetData.meshFile or assetData.mesh_file or "",
        scale = Vector3.one,
        offset = Vector3.zero,
        rotation = Vector3.zero,
        material = if assetData.materials and assetData.materials[1] then assetData.materials[1].name else nil,
    })

    -- Stack points become attachment points for components
    local stackPoints = assetData.stackPoints or assetData.stack_points
    if stackPoints then
        for _, sp in ipairs(stackPoints) do
            local pos = if typeof(sp.position) == "Vector3" then sp.position else Vector3.new(sp.position[1], sp.position[2], sp.position[3])
            local rot = if typeof(sp.rotation) == "Vector3" then sp.rotation else Vector3.new(sp.rotation[1], sp.rotation[2], sp.rotation[3])
            if sp.name:find("Eye") then
                table.insert(components, {
                    id = idKey .. "_" .. sp.name,
                    name = sp.name,
                    type = "eyes",
                    meshId = "", -- Procedural
                    scale = Vector3.new(0.1, 0.1, 0.1),
                    offset = pos,
                    rotation = rot,
                })
            elseif sp.name:find("Mouth") then
                table.insert(components, {
                    id = idKey .. "_" .. sp.name,
                    name = sp.name,
                    type = "mouth",
                    meshId = "",
                    scale = Vector3.new(0.1, 0.1, 0.1),
                    offset = pos,
                    rotation = rot,
                })
            end
        end
    end

    return components
end

-- =============================================================================
-- STACK CREATION
-- =============================================================================

function FoodBuilder._recalculateStack(stack: FoodStack): FoodStack
    stack.totalHeight = #stack.items
    stack.centerOfMass = FoodBuilder._calculateCenterOfMass(stack)
    stack.overallStability = FoodBuilder._calculateOverallStability(stack)
    stack.isWobbling = stack.overallStability < Config.Food.Stack.wobbleThreshold
    stack.lastUpdate = tick()
    return stack
end

function FoodBuilder.CreateStack(foodIds: { string }, playerLevel: number): FoodStack
    local items: { FoodStackItem } = {}
    local maxStack = Config.Food.Carry.maxStackSize

    -- Clamp to max stack size (modified by player level/pet bonuses)
    local effectiveMax = math.min(maxStack + math.floor(playerLevel / 10), #foodIds)

    for i = 1, math.min(effectiveMax, #foodIds) do
        local assetId = foodIds[i]
        local assetData = AssetManifest.Assets[assetId]

        if assetData and assetData.category == "foods" then
            local rarity = assetData.rarity or "common"
            local tierConfig = Config.Food.Tiers[rarity]

            -- Calculate item stability based on rarity and position
            local baseStability = tierConfig and tierConfig.maxStackSize / maxStack or 1.0
            local positionFactor = 1.0 - (i - 1) * 0.05 -- Lower items more stable
            local stability = math.clamp(baseStability * positionFactor, 0.1, 1.0)

            table.insert(items, {
                foodId = assetId,
                components = FoodBuilder._getComponentsForFood(assetData, assetId),
                rarity = rarity,
                mutation = if assetData.metadata then assetData.metadata.mutation else nil,
                stackPosition = i,
                stability = stability,
                wobble = 0,
            })
        end
    end

    return FoodBuilder._recalculateStack({
        items = items,
        totalHeight = #items,
        centerOfMass = Vector3.zero,
        overallStability = 1.0,
        isWobbling = false,
        wobbleDirection = Vector3.zero,
        lastUpdate = tick(),
    })
end

function FoodBuilder._getComponentsForFood(assetData: any, assetId: string?): { FoodComponent }
    local components: { FoodComponent } = {}
    local idKey = assetData.asset_id or assetId or assetData.name or "food"

    -- Base
    table.insert(components, {
        id = idKey .. "_base",
        name = assetData.name or idKey,
        type = "base",
        meshId = assetData.meshFile or assetData.mesh_file or "",
        scale = Vector3.one,
        offset = Vector3.zero,
        rotation = Vector3.zero,
        material = if assetData.materials and assetData.materials[1] then assetData.materials[1].name else nil,
        mutationId = if assetData.metadata then assetData.metadata.mutation else nil,
    })

    -- Mutation component if applicable
    if assetData.metadata and assetData.metadata.mutation then
        local mutId = assetData.metadata.mutation
        for _, mutTier in pairs(Config.Food.Mutations) do
            if mutTier[mutId] then
                table.insert(components, {
                    id = idKey .. "_mutation_" .. mutId,
                    name = mutTier[mutId].name,
                    type = "mutation",
                    meshId = "", -- Shader-based
                    scale = Vector3.one,
                    offset = Vector3.zero,
                    rotation = Vector3.zero,
                    material = "mutation_" .. mutId,
                    mutationId = mutId,
                })
                break
            end
        end
    end

    return components
end

-- =============================================================================
-- DETERMINISTIC PHYSICS SIMULATION (10 Hz)
-- =============================================================================

function FoodBuilder.SimulateStep(stack: FoodStack, dt: number, playerVelocity: Vector3, playerRotation: Vector3): FoodStack
    -- Only simulate at 10 Hz
    local simDt = 1 / Config.Food.Stack.physicsUpdateRate
    local steps = math.floor(dt / simDt)
    local remainder = dt % simDt

    local currentStack = stack

    for _ = 1, steps do
        currentStack = FoodBuilder._physicsStep(currentStack, simDt, playerVelocity, playerRotation)
    end

    if remainder > 0 then
        currentStack = FoodBuilder._physicsStep(currentStack, remainder, playerVelocity, playerRotation)
    end

    return currentStack
end

function FoodBuilder._physicsStep(stack: FoodStack, dt: number, playerVelocity: Vector3, playerRotation: Vector3): FoodStack
    local newStack = FoodBuilder._deepCopy(stack)
    local comDrift = Config.Food.Stack.centerOfMassDrift

    -- Calculate forces on stack
    local lateralForce = playerVelocity.Magnitude * 0.01 -- Centrifugal from turning
    local verticalForce = math.abs(playerVelocity.Y) * 0.005 -- Jump/land impact
    local rotationForce = playerRotation.Magnitude * 0.02 -- Angular velocity

    -- Apply forces to each item (top items affected more)
    for i, item in ipairs(newStack.items) do
        local heightFactor = item.stackPosition / newStack.totalHeight
        local forceMultiplier = 0.5 + heightFactor * 1.5 -- Top items 2x more affected

        -- Wobble accumulation
        local wobbleForce = (lateralForce + verticalForce + rotationForce) * forceMultiplier
        item.wobble = math.clamp(item.wobble + wobbleForce - dt * 0.5, 0, 1) -- Natural damping

        -- Random micro-wobble
        item.wobble += (math.random() - 0.5) * 0.02
    end

    -- Check for near-drop and drop conditions
    newStack = FoodBuilder._checkStability(newStack)

    -- Recalculate center of mass
    newStack.centerOfMass = FoodBuilder._calculateCenterOfMass(newStack)
    newStack.overallStability = FoodBuilder._calculateOverallStability(newStack)
    newStack.isWobbling = newStack.overallStability < Config.Food.Stack.wobbleThreshold
    newStack.lastUpdate = tick()

    return newStack
end

function FoodBuilder._checkStability(stack: FoodStack): FoodStack
    local newStack = FoodBuilder._deepCopy(stack)

    for i = #newStack.items, 1, -1 do -- Check top-down
        local item = newStack.items[i]

        if item.wobble >= Config.Food.Stack.dropThreshold then
            -- DROP: Remove item and all above it
            local dropped = {}
            for j = i, #newStack.items do
                table.insert(dropped, newStack.items[j])
            end
            -- Keep only items below
            local kept = {}
            for j = 1, i - 1 do
                table.insert(kept, newStack.items[j])
            end
            newStack.items = kept
            newStack.totalHeight = #kept

            -- Trigger drop event (handled by server)
            newStack._droppedItems = dropped
            break

        elseif item.wobble >= Config.Food.Stack.wobbleThreshold then
            -- NEAR-DROP: Visual/audio warning, recovery window
            newStack.isWobbling = true
            newStack.wobbleDirection = Vector3.new(
                math.random() - 0.5,
                0,
                math.random() - 0.5
            ).Unit
        end
    end

    return newStack
end

function FoodBuilder._calculateCenterOfMass(stack: FoodStack): Vector3
    if #stack.items == 0 then return Vector3.zero end

    local totalMass = 0
    local com = Vector3.zero

    for _, item in ipairs(stack.items) do
        -- Mass based on rarity
        local tierConfig = Config.Food.Tiers[item.rarity]
        local mass = tierConfig and tierConfig.sellPriceMultiplier or 1.0
        local height = item.stackPosition * 1.0 -- Approximate height per item

        com += Vector3.new(0, height, 0) * mass
        totalMass += mass
    end

    return com / totalMass
end

function FoodBuilder._calculateOverallStability(stack: FoodStack): number
    if #stack.items == 0 then return 1 end

    local totalStability = 0
    for _, item in ipairs(stack.items) do
        totalStability += item.stability * (1 - item.wobble)
    end

    return totalStability / #stack.items
end

-- =============================================================================
-- PLAYER INPUT RECOVERY
-- =============================================================================

export type RecoveryInput = "left" | "right" | "forward" | "backward" | "jump" | "crouch"

function FoodBuilder.ApplyRecoveryInput(stack: FoodStack, input: RecoveryInput): FoodStack
    local newStack = FoodBuilder._deepCopy(stack)
    local recoveryPower = Config.Food.Stack.recoveryWindow

    -- Counter-act wobble direction
    if newStack.wobbleDirection.Magnitude > 0 then
        local counterForce = Vector3.zero

        if input == "left" then counterForce = Vector3.new(-1, 0, 0)
        elseif input == "right" then counterForce = Vector3.new(1, 0, 0)
        elseif input == "forward" then counterForce = Vector3.new(0, 0, -1)
        elseif input == "backward" then counterForce = Vector3.new(0, 0, 1)
        elseif input == "jump" then counterForce = Vector3.new(0, 1, 0)
        elseif input == "crouch" then counterForce = Vector3.new(0, -1, 0)
        end

        -- Apply counter-force proportional to alignment with wobble direction
        local alignment = counterForce:Dot(newStack.wobbleDirection)
        if alignment > 0 then
            for _, item in ipairs(newStack.items) do
                item.wobble = math.clamp(item.wobble - recoveryPower * alignment * 0.3, 0, 1)
            end
        else
            -- Wrong input increases wobble slightly
            for _, item in ipairs(newStack.items) do
                item.wobble = math.clamp(item.wobble + 0.05, 0, 1)
            end
        end
    end

    newStack.overallStability = FoodBuilder._calculateOverallStability(newStack)
    newStack.isWobbling = newStack.overallStability < Config.Food.Stack.wobbleThreshold

    return newStack
end

-- =============================================================================
-- RENDER DATA GENERATION
-- =============================================================================

function FoodBuilder.GetRenderData(stack: FoodStack): { [string]: any }
    local renderItems = {}

    for _, item in ipairs(stack.items) do
        local assetData = AssetManifest.Assets[item.foodId]
        if assetData then
            table.insert(renderItems, {
                meshId = assetData.mesh_file,
                position = Vector3.new(0, item.stackPosition * 1.0, 0), -- Relative to stack root
                rotation = CFrame.new(),
                scale = Vector3.one,
                materials = assetData.materials,
                animation = assetData.animations and assetData.animations.idle,
                wobbleAmount = item.wobble,
                wobbleDirection = stack.wobbleDirection,
            })
        end
    end

    return {
        items = renderItems,
        stackHeight = stack.totalHeight,
        centerOfMass = stack.centerOfMass,
        isWobbling = stack.isWobbling,
        wobbleDirection = stack.wobbleDirection,
    }
end

-- =============================================================================
-- UTILITIES
-- =============================================================================

function FoodBuilder._deepCopy<T>(t: T): T
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = FoodBuilder._deepCopy(v)
    end
    return copy
end

function FoodBuilder.GetStackInfo(stack: FoodStack): string
    return string.format(
        "Stack: %d items, Height: %.1f, Stability: %.2f, Wobbling: %s",
        #stack.items,
        stack.totalHeight,
        stack.overallStability,
        tostring(stack.isWobbling)
    )
end

return FoodBuilder