--!strict
-- MutationSystem: Handles 5-tier mutation system (15 total mutations)
-- Visual/material changes, price/XP multipliers, particle effects

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.shared.Config.Config)

local MutationSystem = {}

export type MutationData = {
    id: string,
    name: string,
    tier: "common" | "uncommon" | "rare" | "epic" | "legendary",
    color: Color3,
    priceMultiplier: number,
    xpMultiplier: number,
    chance: number,           -- Base mutation chance (0-1)
    visualEffect: string,     -- Particle/VFX asset ID
    surfaceAppearance: {      -- SurfaceAppearance overrides
        ColorMap: string?,
        MetalnessMap: string?,
        RoughnessMap: string?,
        NormalMap: string?,
        EmissiveMap: string?,
        EmissiveColor: Color3?,
    },
    particleConfig: {         -- ParticleEmitter properties
        Rate: number,
        Lifetime: NumberRange,
        Speed: NumberRange,
        Color: ColorSequence,
        Size: NumberSequence,
        Transparency: NumberSequence,
    }?,
    shaderConfig: {           -- Custom shader parameters
        EmissionStrength: number,
        Metallic: number,
        Roughness: number,
        Transmission: number,
        IOR: number,
        Anisotropy: number,
    },
}

-- Mutation registry (matches Blender pipeline MUTATIONS)
local mutationRegistry: { [string]: MutationData } = {}

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function MutationSystem.Initialize()
    for tierName, mutations in pairs(Config.Food.Mutations) do
        for mutId, mutConfig in pairs(mutations) do
            mutationRegistry[mutId] = MutationSystem._buildMutationData(mutId, tierName, mutConfig)
        end
    end
    print("[MutationSystem] Initialized", MutationSystem.GetMutationCount(), "mutations across 5 tiers")
end

function MutationSystem._buildMutationData(mutId: string, tier: string, config: any): MutationData
    -- Tier-specific shader configs (matching Blender pipeline)
    local shaderConfigs: { [string]: { [string]: number } } = {
        copper = { EmissionStrength = 0.3, Metallic = 0.8, Roughness = 0.3 },
        silvered = { EmissionStrength = 0.2, Metallic = 0.9, Roughness = 0.1 },
        frozen = { EmissionStrength = 0.4, Metallic = 0.1, Roughness = 0.1, Transmission = 0.8, IOR = 1.31 },

        golden = { EmissionStrength = 0.5, Metallic = 1.0, Roughness = 0.2 },
        crystallized = { EmissionStrength = 0.3, Metallic = 0.8, Roughness = 0.05, Transmission = 0.5, IOR = 1.5, Anisotropy = 0.3 },
        overgrown = { EmissionStrength = 0.2, Metallic = 0.0, Roughness = 0.7 },

        diamond = { EmissionStrength = 0.3, Metallic = 0.8, Roughness = 0.05, IOR = 2.42, Transmission = 0.3 },
        electric = { EmissionStrength = 1.0, Metallic = 0.5, Roughness = 0.3, Anisotropy = 0.5 },
        radioactive = { EmissionStrength = 2.0, Metallic = 0.0, Roughness = 0.5 },

        shadow = { EmissionStrength = 0.1, Metallic = 0.3, Roughness = 0.8 },
        obsidian = { EmissionStrength = 0.05, Metallic = 0.9, Roughness = 0.02 },
        phoenix = { EmissionStrength = 1.5, Metallic = 0.6, Roughness = 0.2 },

        rainbow = { EmissionStrength = 0.3, Metallic = 0.5, Roughness = 0.3, Anisotropy = 0.5 },
        void = { EmissionStrength = 0.5, Metallic = 0.8, Roughness = 0.1 },
        celestial = { EmissionStrength = 2.0, Metallic = 1.0, Roughness = 0.0, Transmission = 0.5, IOR = 2.0 },
    }

    -- Particle configs for higher tiers
    local particleConfigs: { [string]: { [string]: any } } = {
        electric = {
            Rate = 20, Lifetime = NumberRange.new(0.5, 1.5), Speed = NumberRange.new(2, 5),
            Color = ColorSequence.new(Color3.fromRGB(255, 255, 100), Color3.fromRGB(255, 200, 0)),
            Size = NumberSequence.new(0.1, 0.5), Transparency = NumberSequence.new(0, 1),
        },
        radioactive = {
            Rate = 15, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(1, 3),
            Color = ColorSequence.new(Color3.fromRGB(100, 255, 100), Color3.fromRGB(50, 200, 50)),
            Size = NumberSequence.new(0.2, 0.8), Transparency = NumberSequence.new(0.2, 1),
        },
        phoenix = {
            Rate = 25, Lifetime = NumberRange.new(0.5, 2), Speed = NumberRange.new(3, 8),
            Color = ColorSequence.new(Color3.fromRGB(255, 100, 30), Color3.fromRGB(255, 200, 50)),
            Size = NumberSequence.new(0.3, 1), Transparency = NumberSequence.new(0, 1),
        },
        rainbow = {
            Rate = 30, Lifetime = NumberRange.new(1, 3), Speed = NumberRange.new(1, 4),
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
                ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 127, 0)),
                ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 255, 0)),
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 0)),
                ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
                ColorSequenceKeypoint.new(0.83, Color3.fromRGB(75, 0, 130)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(148, 0, 211)),
            }),
            Size = NumberSequence.new(0.2, 0.6), Transparency = NumberSequence.new(0.1, 1),
        },
        void = {
            Rate = 20, Lifetime = NumberRange.new(1, 4), Speed = NumberRange.new(0.5, 2),
            Color = ColorSequence.new(Color3.fromRGB(20, 0, 40), Color3.fromRGB(60, 0, 100)),
            Size = NumberSequence.new(0.3, 1.5), Transparency = NumberSequence.new(0.3, 1),
        },
        celestial = {
            Rate = 40, Lifetime = NumberRange.new(2, 5), Speed = NumberRange.new(1, 5),
            Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 200, 255)),
            Size = NumberSequence.new(0.5, 2), Transparency = NumberSequence.new(0, 1),
        },
    }

    return {
        id = mutId,
        name = config.name,
        tier = tier :: any,
        color = config.color,
        priceMultiplier = config.priceMult,
        xpMultiplier = config.xpMult,
        chance = config.chance,
        visualEffect = "mutation_" .. mutId,
        surfaceAppearance = {
            ColorMap = "",
            MetalnessMap = "",
            RoughnessMap = "",
            NormalMap = "",
        },
        particleConfig = particleConfigs[mutId],
        shaderConfig = shaderConfigs[mutId] or { EmissionStrength = 0, Metallic = 0, Roughness = 0.5 },
    }
end

-- =============================================================================
-- PUBLIC API
-- =============================================================================

function MutationSystem.GetMutation(mutationId: string): MutationData?
    return mutationRegistry[mutationId]
end

function MutationSystem.GetAllMutations(): { MutationData }
    local list = {}
    for _, mut in pairs(mutationRegistry) do
        table.insert(list, mut)
    end
    table.sort(list, function(a, b)
        local tierOrder = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
        return (tierOrder[a.tier] or 0) < (tierOrder[b.tier] or 0)
    end)
    return list
end

function MutationSystem.GetMutationsByTier(tier: string): { MutationData }
    local list = {}
    for _, mut in pairs(mutationRegistry) do
        if mut.tier == tier then
            table.insert(list, mut)
        end
    end
    return list
end

function MutationSystem.GetMutationCount(): number
    local count = 0
    for _ in pairs(mutationRegistry) do count += 1 end
    return count
end

-- Calculate final price with mutation
function MutationSystem.CalculatePrice(basePrice: number, mutationId: string?): number
    if not mutationId then return basePrice end
    local mut = mutationRegistry[mutationId]
    if not mut then return basePrice end
    return math.floor(basePrice * mut.priceMultiplier)
end

function MutationSystem.CalculateXP(baseXP: number, mutationId: string?): number
    if not mutationId then return baseXP end
    local mut = mutationRegistry[mutationId]
    if not mut then return baseXP end
    return math.floor(baseXP * mut.xpMultiplier)
end

-- Roll for mutation on food spawn/purchase
function MutationSystem.RollMutation(rarity: string, luckBonus: number): string?
    local tierConfig = Config.Food.Mutations[rarity]
    if not tierConfig then return nil end

    -- Apply luck bonus (additive)
    local mutations = {}
    for mutId, config in pairs(tierConfig) do
        local finalChance = config.chance + (luckBonus * 0.001) -- 0.1% per luck point
        table.insert(mutations, { id = mutId, chance = finalChance })
    end

    -- Weighted random
    local totalWeight = 0
    for _, m in ipairs(mutations) do totalWeight += m.chance end

    -- Also include "no mutation" weight
    local noMutationWeight = 1 - totalWeight
    if noMutationWeight < 0 then noMutationWeight = 0 end
    totalWeight += noMutationWeight

    local roll = math.random() * totalWeight
    local accumulated = 0

    for _, m in ipairs(mutations) do
        accumulated += m.chance
        if roll <= accumulated then
            return m.id
        end
    end

    return nil -- No mutation
end

-- Apply mutation visual to a MeshPart
function MutationSystem.ApplyToMeshPart(meshPart: MeshPart, mutationId: string)
    local mut = mutationRegistry[mutationId]
    if not mut then return end

    -- Apply SurfaceAppearance
    local surfaceApp = Instance.new("SurfaceAppearance")
    surfaceApp.ColorMap = mut.surfaceAppearance.ColorMap
    surfaceApp.MetalnessMap = mut.surfaceAppearance.MetalnessMap
    surfaceApp.RoughnessMap = mut.surfaceAppearance.RoughnessMap
    surfaceApp.NormalMap = mut.surfaceAppearance.NormalMap
    surfaceApp.Parent = meshPart

    -- Apply shader config via attributes (for custom material)
    meshPart:SetAttribute("Mutation_Metallic", mut.shaderConfig.Metallic)
    meshPart:SetAttribute("Mutation_Roughness", mut.shaderConfig.Roughness)
    meshPart:SetAttribute("Mutation_EmissionStrength", mut.shaderConfig.EmissionStrength)
    if mut.shaderConfig.Transmission then
        meshPart:SetAttribute("Mutation_Transmission", mut.shaderConfig.Transmission)
    end
    if mut.shaderConfig.IOR then
        meshPart:SetAttribute("Mutation_IOR", mut.shaderConfig.IOR)
    end
    if mut.shaderConfig.Anisotropy then
        meshPart:SetAttribute("Mutation_Anisotropy", mut.shaderConfig.Anisotropy)
    end

    -- Add particles if configured
    if mut.particleConfig then
        local emitter = Instance.new("ParticleEmitter")
        emitter.Rate = mut.particleConfig.Rate
        emitter.Lifetime = mut.particleConfig.Lifetime
        emitter.Speed = mut.particleConfig.Speed
        emitter.Color = mut.particleConfig.Color
        emitter.Size = mut.particleConfig.Size
        emitter.Transparency = mut.particleConfig.Transparency
        emitter.LightEmission = 1
        emitter.LightInfluence = 0
        emitter.Parent = meshPart
    end
end

-- Get mutation color for UI
function MutationSystem.GetMutationColor(mutationId: string): Color3
    local mut = mutationRegistry[mutationId]
    return mut and mut.color or Color3.new(1, 1, 1)
end

-- Get mutation tier for sorting/display
function MutationSystem.GetMutationTier(mutationId: string): string?
    local mut = mutationRegistry[mutationId]
    return mut and mut.tier
end

-- Get all mutation tiers for UI display
function MutationSystem.GetAllTiers(): { { id: string, name: string, description: string, color: Color3, icon: string, chance: number } }
    return {
        {
            id = "common",
            name = "Comum (Tier 1)",
            description = "Cobre, Prateado e Congelado — bônus iniciais de valor e XP",
            color = Color3.fromRGB(180, 180, 195),
            icon = "✨",
            chance = 0.15,
        },
        {
            id = "uncommon",
            name = "Incomum (Tier 2)",
            description = "Dourado, Cristalizado e Selvagem — multiplicadores elevados",
            color = Color3.fromRGB(46, 204, 113),
            icon = "🌟",
            chance = 0.08,
        },
        {
            id = "rare",
            name = "Raro (Tier 3)",
            description = "Diamante, Elétrico e Radioativo — partículas exclusivas",
            color = Color3.fromRGB(52, 152, 219),
            icon = "💎",
            chance = 0.03,
        },
        {
            id = "epic",
            name = "Épico (Tier 4)",
            description = "Sombrio, Obsidiana e Fênix — alto rendimento no restaurante",
            color = Color3.fromRGB(155, 89, 182),
            icon = "🔥",
            chance = 0.01,
        },
        {
            id = "legendary",
            name = "Lendário (Tier 5)",
            description = "Arco-Íris, Vazio e Celestial — mutações míticas supremas",
            color = Color3.fromRGB(241, 196, 15),
            icon = "👑",
            chance = 0.002,
        },
    }
end

return MutationSystem