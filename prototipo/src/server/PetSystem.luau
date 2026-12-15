--!strict
-- PetSystem: 4 archetypes, skills, evolution, mutations, synergy with food carrying

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local ProfileStoreCore = require(script.Parent.ProfileStoreCore)
local RemoteGateway = require(script.Parent.RemoteGateway)
local MutationSystem = require(ReplicatedStorage.shared.Components.MutationSystem)

local PetSystem = {}

export type PetArchetype = "Quadruped" | "Biped" | "Flyer" | "Swimmer"
export type PetSkillId = string

export type PetTemplate = {
    templateId: string,
    name: string,
    archetype: PetArchetype,
    rarity: string,
    baseStats: {
        carryBonus: number,
        speedBonus: number,
        stabilityBonus: number,
    },
    skills: { PetSkillId },
    evolutionStages: number,
    evolutionRequirements: { [number]: { level: number, items: { string } } },
    modelPath: string,
    scale: number,
}

export type PetSkill = {
    id: PetSkillId,
    name: string,
    description: string,
    cooldown: number,
    duration: number?,
    type: "passive" | "active" | "toggle",
    effect: (pet: ProfileStoreCore.PetData, player: Player, ...any) -> (),
}

-- Pet templates (40 pets across 4 archetypes)
local PET_TEMPLATES: { [string]: PetTemplate } = {}

-- Initialize from Config
for petKey, petConfig in pairs(Config.Pets) do
    local id = petConfig.id or petKey
    PET_TEMPLATES[id] = {
        templateId = id,
        name = petConfig.name,
        archetype = petConfig.archetype,
        rarity = petConfig.rarity,
        baseStats = petConfig.baseStats,
        skills = petConfig.skills,
        evolutionStages = petConfig.evolutionStages or 3,
        evolutionRequirements = petConfig.evolutionRequirements or {},
        modelPath = petConfig.modelPath,
        scale = petConfig.scale or 1,
    }
end

PetSystem.PET_TEMPLATES = PET_TEMPLATES

-- Skill definitions
local PET_SKILLS: { [PetSkillId]: PetSkill } = {
    -- Quadruped skills
    ["loyal_companion"] = {
        id = "loyal_companion",
        name = "Companheiro Leal",
        description = "Aumenta capacidade de carga em 10% permanentemente",
        cooldown = 0,
        type = "passive",
        effect = function(pet, player)
            -- Applied in stat calculation
        end,
    },
    ["steady_pace"] = {
        id = "steady_pace",
        name = "Passo Firme",
        description = "Reduz balanço da pilha em 15%",
        cooldown = 0,
        type = "passive",
        effect = function(pet, player)
            -- Applied in BalanceModel
        end,
    },
    ["burrow_find"] = {
        id = "burrow_find",
        name = "Farejador",
        description = "Chance de encontrar comida extra ao coletar",
        cooldown = 30,
        type = "active",
        effect = function(pet, player)
            -- Triggered on food pickup
        end,
    },

    -- Biped skills
    ["quick_hands"] = {
        id = "quick_hands",
        name = "Mãos Rápidas",
        description = "Velocidade de empilhar +20%",
        cooldown = 0,
        type = "passive",
        effect = function(pet, player)
            -- Applied in stacking logic
        end,
    },
    ["toss_master"] = {
        id = "toss_master",
        name = "Mestre do Arremesso",
        description = "Pode arremessar comida para slots distantes",
        cooldown = 10,
        type = "active",
        effect = function(pet, player, targetSlot)
            -- Ranged placement
        end,
    },
    ["balance_act"] = {
        id = "balance_act",
        name = "Equilíbrio Perfeito",
        description = "Imune a quedas por 5s",
        cooldown = 60,
        duration = 5,
        type = "active",
        effect = function(pet, player)
            -- Temporary immunity
        end,
    },

    -- Flyer skills
    ["aerial_view"] = {
        id = "aerial_view",
        name = "Visão Aérea",
        description = "Revela perigos num raio de 50 studs",
        cooldown = 30,
        duration = 10,
        type = "active",
        effect = function(pet, player)
            -- Reveal hazards
        end,
    },
    ["wind_gust"] = {
        id = "wind_gust",
        name = "Rajada de Vento",
        description = "Empurra perigos para longe",
        cooldown = 45,
        type = "active",
        effect = function(pet, player)
            -- Push hazards
        end,
    },
    ["sky_drop"] = {
        id = "sky_drop",
        name = "Entrega Aérea",
        description = "Entrega comida direto no restaurante",
        cooldown = 120,
        type = "active",
        effect = function(pet, player)
            -- Instant delivery
        end,
    },

    -- Swimmer skills
    ["slipstream"] = {
        id = "slipstream",
        name = "Correnteza",
        description = "Velocidade +30% em áreas molhadas",
        cooldown = 0,
        type = "passive",
        effect = function(pet, player)
            -- Applied in movement
        end,
    },
    ["bubble_shield"] = {
        id = "bubble_shield",
        name = "Escudo de Bolha",
        description = "Protege pilha de água e ventos",
        cooldown = 40,
        duration = 8,
        type = "active",
        effect = function(pet, player)
            -- Shield effect
        end,
    },
    ["treasure_sense"] = {
        id = "treasure_sense",
        name = "Faro do Tesouro",
        description = "Detecta comida rara nas proximidades",
        cooldown = 60,
        duration = 15,
        type = "active",
        effect = function(pet, player)
            -- Detect rare food
        end,
    },

    -- Universal skills
    ["lucky_charm"] = {
        id = "lucky_charm",
        name = "Amuleto da Sorte",
        description = "Aumenta chance de mutação em alimentos carregados",
        cooldown = 0,
        type = "passive",
        effect = function(pet, player)
            -- Applied in MutationSystem
        end,
    },
    ["xp_boost"] = {
        id = "xp_boost",
        name = "Aura de Experiência",
        description = "Ganha +10% XP de todas as fontes",
        cooldown = 0,
        type = "passive",
        effect = function(pet, player)
            -- Applied in XP gain
        end,
    },
    ["money_magnet"] = {
        id = "money_magnet",
        name = "Ímã de Dinheiro",
        description = "Coleta dinheiro automaticamente num raio",
        cooldown = 5,
        type = "active",
        effect = function(pet, player)
            -- Auto-collect
        end,
    },
}

-- Active pet instances per player
local activePets: { [number]: { [string]: ProfileStoreCore.PetData } } = {}

-- =============================================================================
-- PET CREATION & MANAGEMENT
-- =============================================================================

function PetSystem.CreatePet(templateId: string, player: Player): ProfileStoreCore.PetData?
    local template = PET_TEMPLATES[templateId]
    if not template then return nil end

    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return nil end

    -- Check pet slots
    local petCount = 0
    for _ in pairs(profile.pets) do petCount += 1 end
    if petCount >= profile.petSlots then return nil end

    -- Determine mutation
    local mutation = PetSystem.RollPetMutation(profile)

    local instanceId = "pet_" .. player.UserId .. "_" .. os.time() .. "_" .. math.random(1000, 9999)

    local pet: ProfileStoreCore.PetData = {
        instanceId = instanceId,
        templateId = templateId,
        name = template.name,
        archetype = template.archetype,
        rarity = template.rarity,
        level = 1,
        xp = 0,
        stats = {
            carryBonus = template.baseStats.carryBonus,
            speedBonus = template.baseStats.speedBonus,
            stabilityBonus = template.baseStats.stabilityBonus,
        },
        skills = { template.skills[1] }, -- Start with first skill
        equippedSkill = template.skills[1],
        evolutionStage = 1,
        mutation = mutation,
        skin = nil,
        obtainedAt = os.time(),
    }

    profile.pets[instanceId] = pet

    if not activePets[player.UserId] then activePets[player.UserId] = {} end
    activePets[player.UserId][instanceId] = pet

    -- Equip if first pet
    if not profile.equippedPet then
        PetSystem.EquipPet(player, instanceId)
    end

    return pet
end

function PetSystem.RollPetMutation(profile: ProfileStoreCore.PlayerProfile): string?
    -- Base mutation chance
    local chance = 0.02 -- 2%

    -- Luck stat bonus
    chance += profile.stats.luck * 0.005

    -- Lucky charm skill
    if profile.equippedPet then
        local pet = profile.pets[profile.equippedPet]
        if pet and table.find(pet.skills, "lucky_charm") then
            chance += 0.05
        end
    end

    if math.random() < chance then
        local mutations = { "Dourada", "Diamante", "Arcoiris", "Radioativa" }
        return mutations[math.random(1, #mutations)]
    end

    return nil
end

function PetSystem.GetPetTemplate(templateId: string): PetTemplate?
    return PET_TEMPLATES[templateId]
end

function PetSystem.GetPetData(player: Player, instanceId: string): ProfileStoreCore.PetData?
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return nil end
    return profile.pets[instanceId]
end

function PetSystem.GetAllPets(player: Player): { [string]: ProfileStoreCore.PetData }
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return {} end
    return profile.pets
end

-- =============================================================================
-- EQUIPPING & STATS
-- =============================================================================

function PetSystem.EquipPet(player: Player, instanceId: string): boolean
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false end

    local pet = profile.pets[instanceId]
    if not pet then return false end

    profile.equippedPet = instanceId

    -- Apply passive skill effects
    PetSystem.ApplyPassiveEffects(player, pet)

    RemoteGateway.FireClient("PetEquipped", player, instanceId)
    return true
end

function PetSystem.UnequipPet(player: Player): boolean
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false end

    if profile.equippedPet then
        local oldPet = profile.pets[profile.equippedPet]
        if oldPet then
            PetSystem.RemovePassiveEffects(player, oldPet)
        end
        profile.equippedPet = nil
        RemoteGateway.FireClient("PetUnequipped", player)
        return true
    end

    return false
end

function PetSystem.ApplyPassiveEffects(player: Player, pet: ProfileStoreCore.PetData)
    -- Passive effects are applied in various systems via GetEffectiveStats
end

function PetSystem.RemovePassiveEffects(player: Player, pet: ProfileStoreCore.PetData)
    -- Handled by not applying when not equipped
end

function PetSystem.GetEffectiveStats(player: Player): { carryBonus: number, speedBonus: number, stabilityBonus: number, mutationChance: number, xpMultiplier: number, moneyRadius: number }
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile or not profile.equippedPet then
        return { carryBonus = 0, speedBonus = 0, stabilityBonus = 0, mutationChance = 0, xpMultiplier = 1, moneyRadius = 0 }
    end

    local pet = profile.pets[profile.equippedPet]
    if not pet then
        return { carryBonus = 0, speedBonus = 0, stabilityBonus = 0, mutationChance = 0, xpMultiplier = 1, moneyRadius = 0 }
    end

    local template = PET_TEMPLATES[pet.templateId]
    if not template then
        return { carryBonus = 0, speedBonus = 0, stabilityBonus = 0, mutationChance = 0, xpMultiplier = 1, moneyRadius = 0 }
    end

    -- Base stats + level scaling
    local levelMultiplier = 1 + (pet.level - 1) * 0.1
    local evolutionMultiplier = 1 + (pet.evolutionStage - 1) * 0.25
    local mutationMultiplier = PetSystem.GetMutationMultiplier(pet.mutation)

    local totalMultiplier = levelMultiplier * evolutionMultiplier * mutationMultiplier

    return {
        carryBonus = math.floor(pet.stats.carryBonus * totalMultiplier),
        speedBonus = math.floor(pet.stats.speedBonus * totalMultiplier),
        stabilityBonus = math.floor(pet.stats.stabilityBonus * totalMultiplier),
        mutationChance = (table.find(pet.skills, "lucky_charm") and 0.05 or 0) * mutationMultiplier,
        xpMultiplier = (table.find(pet.skills, "xp_boost") and 1.1 or 1) * mutationMultiplier,
        moneyRadius = (table.find(pet.skills, "money_magnet") and 20 or 0),
    }
end

function PetSystem.GetMutationMultiplier(mutation: string?): number
    if not mutation then return 1 end
    local multipliers = {
        Dourada = 1.2,
        Diamante = 1.5,
        Arcoiris = 2.0,
        Radioativa = 2.5,
    }
    return multipliers[mutation] or 1
end

-- =============================================================================
-- LEVELING & EVOLUTION
-- =============================================================================

local XP_PER_LEVEL = 100

function PetSystem.AddXP(player: Player, instanceId: string, amount: number): boolean
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false end

    local pet = profile.pets[instanceId]
    if not pet then return false end

    -- Apply XP multiplier from skills
    local effectiveStats = PetSystem.GetEffectiveStats(player)
    amount = math.floor(amount * effectiveStats.xpMultiplier)

    pet.xp += amount

    -- Check level up
    local xpForNextLevel = XP_PER_LEVEL * pet.level * 1.5 ^ (pet.level - 1)
    while pet.xp >= xpForNextLevel do
        pet.xp -= xpForNextLevel
        pet.level += 1

        -- Stat gains per level
        pet.stats.carryBonus += math.random(1, 2)
        pet.stats.speedBonus += math.random(1, 2)
        pet.stats.stabilityBonus += math.random(0, 1)

        -- Unlock new skill at certain levels
        local template = PET_TEMPLATES[pet.templateId]
        if template and pet.level <= #template.skills then
            local newSkill = template.skills[pet.level]
            if newSkill and not table.find(pet.skills, newSkill) then
                table.insert(pet.skills, newSkill)
            end
        end

        RemoteGateway.FireClient("PetLeveledUp", player, instanceId, pet.level)
    end

    return true
end

function PetSystem.CanEvolve(player: Player, instanceId: string): (boolean, string?)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false, "No profile" end

    local pet = profile.pets[instanceId]
    if not pet then return false, "Pet not found" end

    local template = PET_TEMPLATES[pet.templateId]
    if not template then return false, "Invalid template" end

    if pet.evolutionStage >= template.evolutionStages then
        return false, "Max evolution reached"
    end

    local nextStage = pet.evolutionStage + 1
    local req = template.evolutionRequirements[nextStage]
    if not req then return false, "No requirements defined" end

    if pet.level < req.level then
        return false, string.format("Requires level %d", req.level)
    end

    for _, itemId in ipairs(req.items) do
        local count = profile.foodInventory[itemId] or 0
        if count < 1 then
            return false, string.format("Requires %s", itemId)
        end
    end

    return true, nil
end

function PetSystem.EvolvePet(player: Player, instanceId: string): (boolean, string?)
    local canEvolve, err = PetSystem.CanEvolve(player, instanceId)
    if not canEvolve then return false, err end

    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false, "No profile" end

    local pet = profile.pets[instanceId]
    if not pet then return false, "Pet not found" end

    local template = PET_TEMPLATES[pet.templateId]
    if not template then return false, "Invalid template" end

    local nextStage = pet.evolutionStage + 1
    local req = template.evolutionRequirements[nextStage]

    -- Consume items
    for _, itemId in ipairs(req.items) do
        profile.foodInventory[itemId] = (profile.foodInventory[itemId] or 1) - 1
        if profile.foodInventory[itemId] <= 0 then
            profile.foodInventory[itemId] = nil
        end
    end

    -- Evolve
    pet.evolutionStage = nextStage
    pet.name = template.name .. " " .. string.rep("★", nextStage)

    -- Stat boost
    pet.stats.carryBonus = math.floor(pet.stats.carryBonus * 1.3)
    pet.stats.speedBonus = math.floor(pet.stats.speedBonus * 1.3)
    pet.stats.stabilityBonus = math.floor(pet.stats.stabilityBonus * 1.3)

    -- Unlock evolution skill
    if nextStage <= #template.skills then
        local evoSkill = template.skills[nextStage]
        if evoSkill and not table.find(pet.skills, evoSkill) then
            table.insert(pet.skills, evoSkill)
        end
    end

    RemoteGateway.FireClient("PetEvolved", player, instanceId, nextStage)
    return true, nil
end

-- =============================================================================
-- SKILLS
-- =============================================================================

function PetSystem.UseSkill(player: Player, skillId: PetSkillId, ...: any): (boolean, string?)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile or not profile.equippedPet then return false, "No pet equipped" end

    local pet = profile.pets[profile.equippedPet]
    if not pet then return false, "Pet not found" end

    if not table.find(pet.skills, skillId) then return false, "Skill not learned" end

    local skill = PET_SKILLS[skillId]
    if not skill then return false, "Invalid skill" end

    if skill.type == "passive" then return false, "Passive skill" end

    -- Check cooldown (would need per-pet cooldown tracking)
    -- For now, just execute
    skill.effect(pet, player, ...)

    return true, nil
end

function PetSystem.EquipSkill(player: Player, skillId: PetSkillId): boolean
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile or not profile.equippedPet then return false end

    local pet = profile.pets[profile.equippedPet]
    if not pet then return false end

    if not table.find(pet.skills, skillId) then return false end

    pet.equippedSkill = skillId
    return true
end

-- =============================================================================
-- PET INTERACTIONS
-- =============================================================================

function PetSystem.FeedPet(player: Player, instanceId: string, foodId: string): (boolean, string?)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false, "No profile" end

    local pet = profile.pets[instanceId]
    if not pet then return false, "Pet not found" end

    -- Check food in inventory
    if not profile.foodInventory[foodId] or profile.foodInventory[foodId] <= 0 then
        return false, "Food not in inventory"
    end

    -- Consume food
    profile.foodInventory[foodId] -= 1
    if profile.foodInventory[foodId] <= 0 then
        profile.foodInventory[foodId] = nil
    end

    -- Get food config for XP value
    local foodConfig = Config.Foods[foodId]
    local xpGain = foodConfig and foodConfig.xpValue or 10

    -- Bonus for favorite food (would need pet preferences)

    PetSystem.AddXP(player, instanceId, xpGain)

    RemoteGateway.FireClient("PetFed", player, instanceId, foodId, xpGain)
    return true, nil
end

-- =============================================================================
-- PET SYNERGY WITH FOOD CARRYING
-- =============================================================================

function PetSystem.GetCarryCapacityBonus(player: Player): number
    local stats = PetSystem.GetEffectiveStats(player)
    return stats.carryBonus
end

function PetSystem.GetStackStabilityBonus(player: Player): number
    local stats = PetSystem.GetEffectiveStats(player)
    return stats.stabilityBonus
end

function PetSystem.GetMutationChanceBonus(player: Player): number
    local stats = PetSystem.GetEffectiveStats(player)
    return stats.mutationChance
end

function PetSystem.OnFoodPickup(player: Player, foodId: string)
    -- Burrow find skill
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile or not profile.equippedPet then return end

    local pet = profile.pets[profile.equippedPet]
    if not pet then return end

    if table.find(pet.skills, "burrow_find") then
        if math.random() < 0.15 then -- 15% chance
            -- Give duplicate food
            profile.foodInventory[foodId] = (profile.foodInventory[foodId] or 0) + 1
            RemoteGateway.FireClient("ExtraFoodFound", player, foodId)
        end
    end

    -- Lucky charm - mutation chance on pickup
    if table.find(pet.skills, "lucky_charm") then
        -- Handled in MutationSystem
    end
end

function PetSystem.OnFoodDelivery(player: Player, foodId: string, quantity: number)
    -- Money magnet
    local stats = PetSystem.GetEffectiveStats(player)
    if stats.moneyRadius > 0 then
        -- Auto-collect nearby money drops
        -- Implementation would find nearby money parts
    end
end

-- =============================================================================
-- REMOTE HANDLERS
-- =============================================================================

RemoteGateway.OnServerEvent("EquipPet", function(player: Player, instanceId: string)
    PetSystem.EquipPet(player, instanceId)
end)

RemoteGateway.OnServerEvent("FeedPet", function(player: Player, instanceId: string, foodId: string)
    PetSystem.FeedPet(player, instanceId, foodId)
end)

RemoteGateway.OnServerEvent("EvolvePet", function(player: Player, instanceId: string)
    PetSystem.EvolvePet(player, instanceId)
end)

RemoteGateway.OnServerEvent("UsePetSkill", function(player: Player, skillId: string)
    PetSystem.UseSkill(player, skillId)
end)

RemoteGateway.OnServerInvoke("GetPetData", function(player: Player)
    local pets = PetSystem.GetAllPets(player)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    local equipped = if profile then profile.equippedPet else nil
    return { pets = pets, equipped = equipped }
end)

PetSystem.PET_SKILLS = PET_SKILLS

return PetSystem