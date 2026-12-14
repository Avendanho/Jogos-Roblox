--!strict
-- BalanceModel: Deterministic 10Hz physics simulation for stack instability
-- Server-authoritative, pure Lua (no Roblox physics dependency), reproducible

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.shared.Config.Config)
local FoodBuilder = require(ReplicatedStorage.shared.Components.FoodBuilder)

local BalanceModel = {}

export type PhysicsState = {
    -- Stack state
    items: { FoodBuilder.FoodStackItem },
    totalHeight: number,
    centerOfMass: Vector3,
    overallStability: number,
    isWobbling: boolean,
    wobbleDirection: Vector3,

    -- Physics state
    angularVelocity: Vector3,      -- Stack rotation
    linearVelocity: Vector3,       -- Stack translation
    angularAcceleration: Vector3,
    linearAcceleration: Vector3,

    -- External forces
    windForce: Vector3,            -- From fan hazard
    conveyorForce: Vector3,        -- From conveyor hazard
    collisionImpulse: Vector3,     -- From NPC cart impact

    -- Player input
    playerVelocity: Vector3,
    playerRotation: Vector3,
    playerInput: Vector3?,         -- Recovery input direction

    -- Timing
    lastSimTime: number,
    accumulatedTime: number,

    -- Events
    nearDropEvents: { { itemIndex: number, time: number, severity: number } },
    dropEvents: { { itemIndex: number, time: number, items: { FoodBuilder.FoodStackItem } } },
    recoveryEvents: { { time: number, success: boolean } },
}

export type SimulationConfig = {
    updateRate: number,            -- 10 Hz
    gravity: number,
    airResistance: number,
    stackStiffness: number,        -- Spring constant for stack items
    stackDamping: number,          -- Damping coefficient
    maxWobbleAngle: number,        -- Radians
    dropThreshold: number,         -- 0-1 stability
    nearDropThreshold: number,     -- 0-1 stability
    recoveryWindow: number,        -- Seconds
}

-- Default simulation config
local DEFAULT_CONFIG: SimulationConfig = {
    updateRate = Config.Food.Stack.physicsUpdateRate,
    gravity = 9.81,
    airResistance = 0.02,
    stackStiffness = 50,
    stackDamping = 5,
    maxWobbleAngle = math.rad(15),
    dropThreshold = Config.Food.Stack.dropThreshold,
    nearDropThreshold = Config.Food.Stack.wobbleThreshold,
    recoveryWindow = Config.Food.Stack.recoveryWindow,
}

-- =============================================================================
-- SIMULATION CORE
-- =============================================================================

function BalanceModel.CreateInitialState(stack: FoodBuilder.FoodStack): PhysicsState
    return {
        items = stack.items,
        totalHeight = stack.totalHeight,
        centerOfMass = stack.centerOfMass,
        overallStability = stack.overallStability,
        isWobbling = stack.isWobbling,
        wobbleDirection = stack.wobbleDirection,
        angularVelocity = Vector3.zero,
        linearVelocity = Vector3.zero,
        angularAcceleration = Vector3.zero,
        linearAcceleration = Vector3.zero,
        windForce = Vector3.zero,
        conveyorForce = Vector3.zero,
        collisionImpulse = Vector3.zero,
        playerVelocity = Vector3.zero,
        playerRotation = Vector3.zero,
        playerInput = nil,
        lastSimTime = tick(),
        accumulatedTime = 0,
        nearDropEvents = {},
        dropEvents = {},
        recoveryEvents = {},
    }
end

-- Main simulation step (called at fixed 10Hz)
function BalanceModel.Step(state: PhysicsState, dt: number, config: SimulationConfig?): PhysicsState
    config = config or DEFAULT_CONFIG
    local newState = BalanceModel._deepCopy(state)
    local simDt = 1 / config.updateRate

    -- Accumulate time and run fixed steps
    newState.accumulatedTime += dt
    local steps = math.floor(newState.accumulatedTime / simDt)
    newState.accumulatedTime = newState.accumulatedTime % simDt

    for _ = 1, steps do
        newState = BalanceModel._fixedStep(newState, simDt, config)
    end

    return newState
end

function BalanceModel._fixedStep(state: PhysicsState, dt: number, config: SimulationConfig): PhysicsState
    local newState = BalanceModel._deepCopy(state)

    -- 1. Calculate external forces
    newState = BalanceModel._calculateForces(newState, dt, config)

    -- 2. Integrate physics (semi-implicit Euler for stability)
    newState = BalanceModel._integratePhysics(newState, dt, config)

    -- 3. Update item wobbles based on physics state
    newState = BalanceModel._updateItemWobbles(newState, dt, config)

    -- 4. Check stability conditions
    newState = BalanceModel._checkStability(newState, config)

    -- 5. Apply player recovery input
    if newState.playerInput then
        newState = BalanceModel._applyRecovery(newState, config)
        newState.playerInput = nil -- Consume input
    end

    -- 6. Update derived state
    newState.centerOfMass = BalanceModel._calculateCenterOfMass(newState)
    newState.overallStability = BalanceModel._calculateOverallStability(newState)
    newState.isWobbling = newState.overallStability < config.nearDropThreshold
    newState.lastSimTime = tick()

    return newState
end

-- Force calculation
function BalanceModel._calculateForces(state: PhysicsState, dt: number, config: SimulationConfig): PhysicsState
    local newState = state

    -- Gravity (acts on center of mass)
    local gravityForce = Vector3.new(0, -config.gravity * newState.totalHeight, 0)

    -- Player movement forces
    local lateralForce = newState.playerVelocity * 0.5 -- Centrifugal
    local verticalForce = Vector3.new(0, math.abs(newState.playerVelocity.Y) * 0.3, 0)
    local rotationForce = newState.playerRotation * 2.0 -- Torque from turning

    -- Hazard forces
    local hazardForce = newState.windForce + newState.conveyorForce

    -- Collision impulse (decays over time)
    local collisionForce = newState.collisionImpulse
    newState.collisionImpulse *= 0.9 -- Decay

    -- Total force
    local totalForce = gravityForce + lateralForce + verticalForce + hazardForce + collisionForce

    -- Torque from forces applied at center of mass offset
    local comOffset = newState.centerOfMass - Vector3.new(0, newState.totalHeight / 2, 0)
    local torque = comOffset:Cross(totalForce) + rotationForce

    newState.linearAcceleration = totalForce / newState.totalHeight -- Mass ~ height
    newState.angularAcceleration = torque / (newState.totalHeight * 0.5) -- Moment of inertia

    return newState
end

-- Physics integration (semi-implicit Euler)
function BalanceModel._integratePhysics(state: PhysicsState, dt: number, config: SimulationConfig): PhysicsState
    local newState = state

    -- Update velocities
    newState.linearVelocity += newState.linearAcceleration * dt
    newState.angularVelocity += newState.angularAcceleration * dt

    -- Apply damping
    newState.linearVelocity *= (1 - config.airResistance * dt)
    newState.angularVelocity *= (1 - config.stackDamping * dt)

    -- Clamp max velocities
    local maxAngular = config.maxWobbleAngle * 10
    if newState.angularVelocity.Magnitude > maxAngular then
        newState.angularVelocity = newState.angularVelocity.Unit * maxAngular
    end

    -- Update wobble direction from angular velocity
    if newState.angularVelocity.Magnitude > 0.01 then
        newState.wobbleDirection = Vector3.new(
            newState.angularVelocity.X,
            0,
            newState.angularVelocity.Z
        ).Unit
    end

    return newState
end

-- Update per-item wobble
function BalanceModel._updateItemWobbles(state: PhysicsState, dt: number, config: SimulationConfig): PhysicsState
    local newState = state

    for i, item in ipairs(newState.items) do
        local heightFactor = i / newState.totalHeight

        -- Base wobble from angular velocity (top items wobble more)
        local angularWobble = newState.angularVelocity.Magnitude * heightFactor * 2.0

        -- Linear acceleration contribution
        local linearWobble = newState.linearAcceleration.Magnitude * heightFactor * 0.5

        -- Wind/conveyor direct effect
        local hazardWobble = (newState.windForce.Magnitude + newState.conveyorForce.Magnitude) * heightFactor * 0.1

        -- Total wobble input
        local wobbleInput = angularWobble + linearWobble + hazardWobble

        -- Spring-damper system for wobble
        local prevItem = newState.items[i - 1]
        local prevWobble = if prevItem then prevItem.wobble else 0
        local wobbleAccel = wobbleInput - config.stackStiffness * item.wobble - config.stackDamping * (item.wobble - prevWobble)
        item.wobble = math.clamp(item.wobble + wobbleAccel * dt, 0, 1)

        -- Natural decay when no input
        if wobbleInput < 0.01 then
            item.wobble = math.max(item.wobble - dt * 0.5, 0)
        end
    end

    return newState
end

-- Stability checks
function BalanceModel._checkStability(state: PhysicsState, config: SimulationConfig): PhysicsState
    local newState = state

    for i = #newState.items, 1, -1 do
        local item = newState.items[i]

        -- Check for DROP
        if item.wobble >= config.dropThreshold then
            -- Drop this item and all above
            local droppedItems = {}
            for j = i, #newState.items do
                table.insert(droppedItems, newState.items[j])
            end

            -- Keep items below
            local keptItems = {}
            for j = 1, i - 1 do
                table.insert(keptItems, newState.items[j])
            end

            newState.items = keptItems
            newState.totalHeight = #keptItems

            -- Record drop event
            table.insert(newState.dropEvents, {
                itemIndex = i,
                time = tick(),
                items = droppedItems,
            })

            -- Reset physics after drop
            newState.angularVelocity *= 0.5
            newState.linearVelocity *= 0.5
            break

        -- Check for NEAR-DROP
        elseif item.wobble >= config.nearDropThreshold then
            table.insert(newState.nearDropEvents, {
                itemIndex = i,
                time = tick(),
                severity = item.wobble,
            })

            newState.isWobbling = true
        end
    end

    -- Clean old events (older than 5 seconds)
    local now = tick()
    newState.nearDropEvents = BalanceModel._filterRecent(newState.nearDropEvents, now, 5)
    newState.dropEvents = BalanceModel._filterRecent(newState.dropEvents, now, 5)

    return newState
end

function BalanceModel._filterRecent(events: { any }, now: number, maxAge: number): { any }
    local filtered = {}
    for _, event in ipairs(events) do
        if now - event.time <= maxAge then
            table.insert(filtered, event)
        end
    end
    return filtered
end

-- Player recovery input
function BalanceModel._applyRecovery(state: PhysicsState, config: SimulationConfig): PhysicsState
    local newState = state

    if not newState.playerInput or newState.playerInput.Magnitude == 0 then
        return newState
    end

    local inputDir = newState.playerInput.Unit
    local wobbleDir = newState.wobbleDirection

    -- Calculate alignment (1 = perfect counter, -1 = same direction)
    local alignment = inputDir:Dot(wobbleDir)

    if alignment > 0 then
        -- Good recovery - reduce wobble
        local recoveryStrength = config.recoveryWindow * alignment * 0.5
        for _, item in ipairs(newState.items) do
            item.wobble = math.clamp(item.wobble - recoveryStrength, 0, 1)
        end

        -- Reduce angular velocity
        newState.angularVelocity *= (1 - alignment * 0.3)

        table.insert(newState.recoveryEvents, { time = tick(), success = true })
    else
        -- Bad input - increase instability
        for _, item in ipairs(newState.items) do
            item.wobble = math.clamp(item.wobble + 0.1, 0, 1)
        end

        table.insert(newState.recoveryEvents, { time = tick(), success = false })
    end

    return newState
end

-- Public API for applying external forces
function BalanceModel.ApplyWindForce(state: PhysicsState, force: Vector3): PhysicsState
    local newState = BalanceModel._deepCopy(state)
    newState.windForce = force
    return newState
end

function BalanceModel.ApplyConveyorForce(state: PhysicsState, force: Vector3): PhysicsState
    local newState = BalanceModel._deepCopy(state)
    newState.conveyorForce = force
    return newState
end

function BalanceModel.ApplyCollisionImpulse(state: PhysicsState, impulse: Vector3): PhysicsState
    local newState = BalanceModel._deepCopy(state)
    newState.collisionImpulse += impulse
    return newState
end

function BalanceModel.SetPlayerVelocity(state: PhysicsState, velocity: Vector3, rotation: Vector3): PhysicsState
    local newState = BalanceModel._deepCopy(state)
    newState.playerVelocity = velocity
    newState.playerRotation = rotation
    return newState
end

function BalanceModel.SetPlayerRecoveryInput(state: PhysicsState, input: Vector3): PhysicsState
    local newState = BalanceModel._deepCopy(state)
    newState.playerInput = input
    return newState
end

-- Derived state calculations
function BalanceModel._calculateCenterOfMass(state: PhysicsState): Vector3
    if #state.items == 0 then return Vector3.zero end

    local totalMass = 0
    local com = Vector3.zero

    for _, item in ipairs(state.items) do
        local tierConfig = Config.Food.Tiers[item.rarity]
        local mass = tierConfig and tierConfig.sellPriceMultiplier or 1.0
        local height = item.stackPosition * 1.0

        com += Vector3.new(0, height, 0) * mass
        totalMass += mass
    end

    return com / totalMass
end

function BalanceModel._calculateOverallStability(state: PhysicsState): number
    if #state.items == 0 then return 1 end

    local totalStability = 0
    for _, item in ipairs(state.items) do
        totalStability += item.stability * (1 - item.wobble)
    end

    return totalStability / #state.items
end

-- Getters for client replication
function BalanceModel.GetReplicableState(state: PhysicsState): { [string]: any }
    return {
        totalHeight = state.totalHeight,
        centerOfMass = { state.centerOfMass.X, state.centerOfMass.Y, state.centerOfMass.Z },
        overallStability = state.overallStability,
        isWobbling = state.isWobbling,
        wobbleDirection = { state.wobbleDirection.X, state.wobbleDirection.Y, state.wobbleDirection.Z },
        angularVelocity = { state.angularVelocity.X, state.angularVelocity.Y, state.angularVelocity.Z },
        itemWobbles = (function()
            local wobbles = {}
            for _, item in ipairs(state.items) do
                table.insert(wobbles, item.wobble)
            end
            return wobbles
        end)(),
        recentDrops = #state.dropEvents,
        recentNearDrops = #state.nearDropEvents,
    }
end

function BalanceModel._deepCopy<T>(t: T): T
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        if type(v) == "table" and getmetatable(v) == nil then
            copy[k] = BalanceModel._deepCopy(v)
        else
            copy[k] = v
        end
    end
    return copy
end

local playerStates: { [number]: PhysicsState } = {}

function BalanceModel.InitializePlayer(userId: number): PhysicsState
    local emptyStack = FoodBuilder.CreateStack({}, 1)
    local state = BalanceModel.CreateInitialState(emptyStack)
    playerStates[userId] = state
    return state
end

function BalanceModel.GetPlayerStackState(userId: number): PhysicsState?
    return playerStates[userId]
end

function BalanceModel.CleanupPlayer(userId: number)
    playerStates[userId] = nil
end

return BalanceModel