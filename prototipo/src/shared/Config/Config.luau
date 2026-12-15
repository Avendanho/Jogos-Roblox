--!strict
-- Central configuration for "DON'T DROP THE FOOD!"
-- All design numbers live here for easy balancing

local Config = {}
Config.VERSION = "1.0.0"

-- =============================================================================
-- FOOD SYSTEM
-- =============================================================================

Config.Food = {
    -- Stack physics
    Stack = {
        maxHeight = 12,                    -- Maximum food items in a stack
        baseStability = 1.0,               -- Base stability multiplier
        wobbleThreshold = 0.3,             -- Wobble intensity before near-drop (0-1)
        dropThreshold = 0.7,               -- Drop threshold (0-1)
        recoveryWindow = 0.5,              -- Seconds to recover from near-drop
        physicsUpdateRate = 10,            -- Hz - deterministic simulation rate
        centerOfMassDrift = 0.02,          -- Max CoM offset per item
    },

    -- Carrying mechanics
    Carry = {
        maxStackSize = 12,                 -- Hard limit on stack height
        speedPenaltyPerItem = 0.02,        -- WalkSpeed reduction per item
        jumpPenaltyPerItem = 0.03,         -- JumpPower reduction per item
        turnRatePenalty = 0.01,            -- Turn speed reduction per item
        dropOnDamage = true,               -- Drop stack when damaged
        dropOnStun = true,                 -- Drop stack when stunned
    },

    -- Food tier definitions (matches Blender pipeline)
    Tiers = {
        common = {
            color = Color3.fromRGB(180, 180, 180),
            sellPriceMultiplier = 1.0,
            xpMultiplier = 1.0,
            spawnWeight = 50,
            maxStackSize = 12,
        },
        uncommon = {
            color = Color3.fromRGB(30, 200, 100),
            sellPriceMultiplier = 1.5,
            xpMultiplier = 1.2,
            spawnWeight = 30,
            maxStackSize = 10,
        },
        rare = {
            color = Color3.fromRGB(100, 100, 255),
            sellPriceMultiplier = 2.5,
            xpMultiplier = 1.5,
            spawnWeight = 15,
            maxStackSize = 8,
        },
        epic = {
            color = Color3.fromRGB(200, 50, 200),
            sellPriceMultiplier = 4.0,
            xpMultiplier = 2.0,
            spawnWeight = 5,
            maxStackSize = 6,
        },
        legendary = {
            color = Color3.fromRGB(255, 215, 0),
            sellPriceMultiplier = 7.0,
            xpMultiplier = 3.0,
            spawnWeight = 1,
            maxStackSize = 4,
        },
        mythic = {
            color = Color3.fromRGB(255, 0, 255),
            sellPriceMultiplier = 15.0,
            xpMultiplier = 5.0,
            spawnWeight = 0.1,
            maxStackSize = 3,
        },
    },

    -- Mutation system (5 tiers, 3 per tier = 15 total)
    Mutations = {
        -- Tier 1: Common mutations
        common = {
            copper = { name = "Cobre", color = Color3.fromRGB(184, 115, 51), priceMult = 1.5, xpMult = 1.2, chance = 0.05 },
            silvered = { name = "Prateado", color = Color3.fromRGB(192, 192, 192), priceMult = 1.8, xpMult = 1.3, chance = 0.03 },
            frozen = { name = "Congelado", color = Color3.fromRGB(150, 200, 255), priceMult = 1.6, xpMult = 1.25, chance = 0.03 },
        },
        -- Tier 2: Uncommon mutations
        uncommon = {
            golden = { name = "Dourado", color = Color3.fromRGB(255, 215, 0), priceMult = 3.0, xpMult = 2.0, chance = 0.015 },
            crystallized = { name = "Cristalizado", color = Color3.fromRGB(200, 230, 255), priceMult = 2.5, xpMult = 1.8, chance = 0.01 },
            overgrown = { name = "Enraizado", color = Color3.fromRGB(80, 180, 80), priceMult = 2.2, xpMult = 1.6, chance = 0.01 },
        },
        -- Tier 3: Rare mutations
        rare = {
            diamond = { name = "Diamante", color = Color3.fromRGB(180, 230, 255), priceMult = 5.0, xpMult = 3.0, chance = 0.005 },
            electric = { name = "Elétrico", color = Color3.fromRGB(255, 255, 100), priceMult = 4.5, xpMult = 2.8, chance = 0.005 },
            radioactive = { name = "Radioativo", color = Color3.fromRGB(100, 255, 100), priceMult = 4.8, xpMult = 3.0, chance = 0.004 },
        },
        -- Tier 4: Epic mutations
        epic = {
            shadow = { name = "Sombrio", color = Color3.fromRGB(60, 30, 90), priceMult = 8.0, xpMult = 4.5, chance = 0.001 },
            obsidian = { name = "Obsidiana", color = Color3.fromRGB(30, 30, 40), priceMult = 9.0, xpMult = 5.0, chance = 0.0008 },
            phoenix = { name = "Fênix", color = Color3.fromRGB(255, 100, 30), priceMult = 10.0, xpMult = 5.5, chance = 0.0005 },
        },
        -- Tier 5: Legendary/Mythic mutations
        legendary = {
            rainbow = { name = "Arco-íris", color = Color3.fromRGB(255, 0, 255), priceMult = 20.0, xpMult = 10.0, chance = 0.0001 },
            void = { name = "Vazio", color = Color3.fromRGB(20, 0, 40), priceMult = 25.0, xpMult = 12.0, chance = 0.00005 },
            celestial = { name = "Celestial", color = Color3.fromRGB(255, 255, 255), priceMult = 30.0, xpMult = 15.0, chance = 0.00001 },
        },
    },
}

-- =============================================================================
-- PET SYSTEM
-- =============================================================================

Config.Pet = {
    -- Archetype stats (base values at level 1)
    Archetypes = {
        quadruped = {
            baseStats = { carryBonus = 2, speedBonus = 1.1, stabilityBonus = 0.15 },
            skillTypes = { "fetch", "herd", "guard", "track" },
            maxLevel = 50,
            xpCurve = 1.15,
        },
        biped = {
            baseStats = { carryBonus = 1, speedBonus = 1.2, stabilityBonus = 0.1, throwBonus = 1.5 },
            skillTypes = { "throw", "stack", "balance", "juggle" },
            maxLevel = 50,
            xpCurve = 1.15,
        },
        flyer = {
            baseStats = { carryBonus = 0, speedBonus = 1.5, stabilityBonus = 0.05, glideBonus = true },
            skillTypes = { "scout", "airlift", "dive", "wind_gust" },
            maxLevel = 50,
            xpCurve = 1.18,
        },
        swimmer = {
            baseStats = { carryBonus = 1, speedBonus = 1.0, stabilityBonus = 0.2, waterBonus = 1.3 },
            skillTypes = { "dive", "current_ride", "bubble_shield", "sonar" },
            maxLevel = 50,
            xpCurve = 1.15,
        },
    },

    -- Rarity scaling
    RarityMultipliers = {
        common = { statMult = 1.0, skillSlots = 1, evolutionStages = 1 },
        uncommon = { statMult = 1.25, skillSlots = 2, evolutionStages = 2 },
        rare = { statMult = 1.5, skillSlots = 2, evolutionStages = 3 },
        epic = { statMult = 2.0, skillSlots = 3, evolutionStages = 3 },
        legendary = { statMult = 3.0, skillSlots = 3, evolutionStages = 4 },
        mythic = { statMult = 5.0, skillSlots = 4, evolutionStages = 5 },
    },

    -- Pet skills (active abilities)
    Skills = {
        fetch = { cooldown = 30, duration = 10, description = "Auto-collects nearby food for 10s" },
        herd = { cooldown = 45, duration = 15, description = "Groups nearby dropped food into stacks" },
        guard = { cooldown = 60, duration = 20, description = "Prevents stack drops for 20s" },
        track = { cooldown = 120, duration = 30, description = "Highlights rare food spawns for 30s" },
        throw = { cooldown = 20, description = "Throws top food item with precision" },
        stack = { cooldown = 40, duration = 10, description = "Auto-stacks carried food optimally" },
        balance = { cooldown = 30, duration = 15, description = "Stabilizes stack, prevents wobble" },
        juggle = { cooldown = 60, duration = 10, description = "Juggle carried food for bonus points" },
        scout = { cooldown = 90, duration = 20, description = "Reveals hazards and shortcuts ahead" },
        airlift = { cooldown = 60, description = "Carries one extra food item temporarily" },
        dive = { cooldown = 45, description = "Fast descent, ignores wind hazards" },
        wind_gust = { cooldown = 120, duration = 5, description = "Pushes away hazards and players" },
        current_ride = { cooldown = 40, duration = 15, description = "Speed boost on conveyors/water" },
        bubble_shield = { cooldown = 60, duration = 10, description = "Protects stack from wet floor" },
        sonar = { cooldown = 90, duration = 20, description = "Reveals hidden food underwater" },
    },

    -- Evolution
    Evolution = {
        baseXpRequired = 100,
        xpGrowthFactor = 1.25,
        statIncreasePerStage = 0.2,
        newSkillSlotAtStages = { 2, 4 },
    },
}

-- =============================================================================
-- RESTAURANT TYCOON
-- =============================================================================

Config.Restaurant = {
    -- 6 Tiers: Barraquinha → Carrinho → Quiosque → Bistrô → Restaurante → Arranha-céu Gourmet
    Tiers = {
        {
            id = 1,
            name = "Barraquinha",
            slots = 6,
            baseIncome = 10,           -- Money per minute per slot
            incomeBonus = 1.0,         -- Multiplier
            unlockCost = 0,
            upgradeCost = 500,
            customerRate = 0.5,        -- Customers per minute per slot
            maxCustomers = 10,
            decorationSlots = 2,
        },
        {
            id = 2,
            name = "Carrinho",
            slots = 8,
            baseIncome = 15,
            incomeBonus = 1.15,
            unlockCost = 500,
            upgradeCost = 2000,
            customerRate = 0.7,
            maxCustomers = 15,
            decorationSlots = 3,
        },
        {
            id = 3,
            name = "Quiosque",
            slots = 10,
            baseIncome = 25,
            incomeBonus = 1.3,
            unlockCost = 2500,
            upgradeCost = 8000,
            customerRate = 0.9,
            maxCustomers = 25,
            decorationSlots = 4,
        },
        {
            id = 4,
            name = "Bistrô",
            slots = 12,
            baseIncome = 45,
            incomeBonus = 1.5,
            unlockCost = 10500,
            upgradeCost = 25000,
            customerRate = 1.2,
            maxCustomers = 40,
            decorationSlots = 6,
        },
        {
            id = 5,
            name = "Restaurante",
            slots = 14,
            baseIncome = 80,
            incomeBonus = 1.8,
            unlockCost = 35500,
            upgradeCost = 75000,
            customerRate = 1.6,
            maxCustomers = 60,
            decorationSlots = 8,
        },
        {
            id = 6,
            name = "Arranha-céu Gourmet",
            slots = 16,
            baseIncome = 150,
            incomeBonus = 2.2,
            unlockCost = 110500,
            upgradeCost = 0, -- Max tier
            customerRate = 2.2,
            maxCustomers = 100,
            decorationSlots = 12,
        },
    },

    -- Food types that can be served
    MenuCategories = {
        { name = "Entradas", minTier = 1, priceMult = 0.8, prepTime = 5 },
        { name = "Pratos Principais", minTier = 2, priceMult = 1.0, prepTime = 15 },
        { name = "Sobremesas", minTier = 3, priceMult = 1.2, prepTime = 10 },
        { name = "Bebidas", minTier = 1, priceMult = 0.6, prepTime = 3 },
        { name = "Especiais", minTier = 4, priceMult = 2.0, prepTime = 30 },
        { name = "Lendários", minTier = 6, priceMult = 5.0, prepTime = 60 },
    },

    -- Customer types
    CustomerTypes = {
        regular = { patience = 120, tipChance = 0.1, tipMult = 1.2, weight = 0.6 },
        impatient = { patience = 60, tipChance = 0.05, tipMult = 1.0, weight = 0.2 },
        foodie = { patience = 180, tipChance = 0.3, tipMult = 2.0, weight = 0.15 },
        critic = { patience = 240, tipChance = 0.5, tipMult = 3.0, weight = 0.05 },
    },

    -- Offline income
    OfflineIncome = {
        maxHours = 12,
        efficiency = 0.5, -- 50% efficiency when offline
    },
}

-- =============================================================================
-- HAZARD SYSTEM
-- =============================================================================

Config.Hazards = {
    -- 5 hazard types, all telegraphed ≥1s before activation
    Types = {
        {
            id = "gate",
            name = "Portão",
            telegraphTime = 1.5,        -- Seconds of warning
            activeTime = 3.0,           -- How long hazard stays active
            cooldown = 8.0,             -- Time between activations
            damage = 0,                 -- Doesn't damage, just blocks
            effect = "block",           -- Blocks path, forces detour
            visual = "gate_warning",    -- Visual effect ID
            audio = "gate_warning_sfx",
        },
        {
            id = "conveyor",
            name = "Esteira",
            telegraphTime = 1.0,
            activeTime = 5.0,
            cooldown = 10.0,
            damage = 0,
            effect = "push",            -- Pushes player in direction
            pushForce = 20,
            visual = "conveyor_arrows",
            audio = "conveyor_hum",
        },
        {
            id = "wet_floor",
            name = "Piso Molhado",
            telegraphTime = 2.0,
            activeTime = 8.0,
            cooldown = 15.0,
            damage = 0,
            effect = "slip",            -- Reduces friction, causes sliding
            frictionMult = 0.1,
            visual = "wet_floor_shine",
            audio = "drip_sfx",
        },
        {
            id = "fan",
            name = "Ventilador",
            telegraphTime = 1.5,
            activeTime = 4.0,
            cooldown = 12.0,
            damage = 0,
            effect = "wind",            -- Pushes stack off-balance
            windForce = 15,
            wobbleAdded = 0.3,
            visual = "fan_particles",
            audio = "fan_whir",
        },
        {
            id = "npc_cart",
            name = "Carrinho NPC",
            telegraphTime = 2.5,
            activeTime = 6.0,
            cooldown = 20.0,
            damage = 10,                -- Damages player, drops stack
            effect = "collision",       -- Physical collision
            knockback = 25,
            visual = "cart_horn",
            audio = "cart_horn_sfx",
        },
    },

    -- Hazard spawn rules per sector
    SectorHazards = {
        produce = { "wet_floor", "fan" },
        meat = { "wet_floor", "gate" },
        dairy = { "wet_floor", "conveyor" },
        frozen = { "fan", "conveyor" },
        canned = { "gate", "npc_cart" },
        bakery = { "fan", "npc_cart" },
        snacks = { "conveyor", "npc_cart" },
        checkout = { "gate", "wet_floor", "npc_cart" },
    },
}

-- =============================================================================
-- PROGRESSION & ECONOMY
-- =============================================================================

Config.Progression = {
    -- Player level
    Level = {
        baseXp = 100,
        xpGrowth = 1.15,
        maxLevel = 100,
        statPointsPerLevel = 1, -- Distribute to: carry_capacity, speed, stability, luck
    },

    -- Rebirth system
    Rebirth = {
        requiredLevel = 50,
        requiredMoney = 100000,
        multiplier = 1.5,           -- All earnings multiplied
        permanentUnlocks = {        -- Kept across rebirths
            "pet_slots",
            "recipe_book",
            "cosmetics",
            "max_stack_size",
        },
        rebirthRewards = {
            { level = 1, reward = "golden_pet_egg" },
            { level = 5, reward = "diamond_pet_egg" },
            { level = 10, reward = "rainbow_pet_egg" },
            { level = 25, reward = "void_pet_egg" },
        },
    },

    -- Currency
    Currency = {
        startingMoney = 100,
        startingGems = 0,
        dailyLoginRewards = {
            { day = 1, money = 50 },
            { day = 2, money = 100 },
            { day = 3, gems = 5 },
            { day = 4, money = 200 },
            { day = 5, gems = 10 },
            { day = 6, money = 500 },
            { day = 7, gems = 25, pet_egg = "common" },
        },
    },
}

-- =============================================================================
-- PERFORMANCE & NETWORK
-- =============================================================================

Config.Performance = {
    -- Mobile-first budgets
    Mobile = {
        maxVisibleFoods = 30,
        maxVisiblePets = 10,
        maxParticles = 500,
        shadowQuality = "low",
        textureMemoryMB = 100,
    },

    Desktop = {
        maxVisibleFoods = 100,
        maxVisiblePets = 30,
        maxParticles = 2000,
        shadowQuality = "high",
        textureMemoryMB = 500,
    },

    -- Network
    Network = {
        remoteRateLimit = 10,       -- Requests per second per player
        stateUpdateRate = 20,       -- Hz for position/stack updates
        fullSyncInterval = 30,      -- Seconds between full state sync
        maxPacketSize = 1024,       -- Bytes
    },

    -- Streaming
    Streaming = {
        enabled = true,
        minRadius = 64,
        maxRadius = 512,
        targetMemoryMB = 256,
    },
}

-- =============================================================================
-- WORLD & EXPLORATION
-- =============================================================================

Config.World = {
    -- 8 Sectors
    Sectors = {
        produce = { name = "Setor de Hortifrúti", theme = "green", unlockLevel = 1 },
        meat = { name = "Açougue", theme = "red", unlockLevel = 5 },
        dairy = { name = "Laticínios", theme = "blue", unlockLevel = 10 },
        frozen = { name = "Congelados", theme = "cyan", unlockLevel = 15 },
        canned = { name = "Enlatados", theme = "gray", unlockLevel = 20 },
        bakery = { name = "Padaria", theme = "orange", unlockLevel = 25 },
        snacks = { name = "Snacks", theme = "yellow", unlockLevel = 30 },
        checkout = { name = "Caixa Central", theme = "gold", unlockLevel = 40 },
    },

    -- Gondola connectivity
    Gondolas = {
        travelTime = 15,            -- Seconds between stations
        capacity = 4,               -- Players per gondola
        stations = {
            { sector = "produce", position = Vector3.new(0, 0, 0) },
            { sector = "meat", position = Vector3.new(200, 0, 0) },
            { sector = "dairy", position = Vector3.new(200, 0, 200) },
            { sector = "frozen", position = Vector3.new(0, 0, 200) },
            { sector = "canned", position = Vector3.new(-200, 0, 200) },
            { sector = "bakery", position = Vector3.new(-200, 0, 0) },
            { sector = "snacks", position = Vector3.new(-200, 0, -200) },
            { sector = "checkout", position = Vector3.new(0, 0, -200) },
        },
    },
}

-- =============================================================================
-- FLAT FOOD TABLE (for server systems)
-- =============================================================================

Config.Foods = {
    ["hamburger"] = { name = "Hambúrguer", tier = "common", sellPrice = 15, xpValue = 10, weight = 1.0, size = Vector3.new(1, 0.5, 1) },
    ["hotdog"] = { name = "Cachorro-Quente", tier = "common", sellPrice = 12, xpValue = 8, weight = 0.8, size = Vector3.new(1.2, 0.4, 0.6) },
    ["fries"] = { name = "Batata Frita", tier = "common", sellPrice = 8, xpValue = 5, weight = 0.5, size = Vector3.new(0.8, 0.3, 0.8) },
    ["pizza_slice"] = { name = "Fatia de Pizza", tier = "common", sellPrice = 18, xpValue = 12, weight = 0.6, size = Vector3.new(1.5, 0.3, 1) },
    ["taco"] = { name = "Taco", tier = "common", sellPrice = 12, xpValue = 8, weight = 0.5, size = Vector3.new(1, 0.5, 0.8) },
    ["burrito"] = { name = "Burrito", tier = "common", sellPrice = 20, xpValue = 15, weight = 0.9, size = Vector3.new(1.2, 0.6, 0.8) },
    ["sandwich"] = { name = "Sanduíche", tier = "common", sellPrice = 10, xpValue = 7, weight = 0.7, size = Vector3.new(1.2, 0.5, 1) },
    ["salad"] = { name = "Salada", tier = "common", sellPrice = 10, xpValue = 8, weight = 0.4, size = Vector3.new(1, 0.6, 1) },
    ["apple"] = { name = "Maçã", tier = "common", sellPrice = 5, xpValue = 3, weight = 0.2, size = Vector3.new(0.6, 0.6, 0.6) },
    ["banana"] = { name = "Banana", tier = "common", sellPrice = 4, xpValue = 3, weight = 0.15, size = Vector3.new(0.8, 0.4, 0.4) },
    ["orange"] = { name = "Laranja", tier = "common", sellPrice = 5, xpValue = 3, weight = 0.2, size = Vector3.new(0.5, 0.5, 0.5) },
    ["donut"] = { name = "Donut", tier = "common", sellPrice = 8, xpValue = 5, weight = 0.3, size = Vector3.new(0.7, 0.3, 0.7) },
    ["cookie"] = { name = "Biscoito", tier = "common", sellPrice = 3, xpValue = 2, weight = 0.1, size = Vector3.new(0.5, 0.2, 0.5) },
    ["cupcake"] = { name = "Cupcake", tier = "common", sellPrice = 10, xpValue = 7, weight = 0.3, size = Vector3.new(0.6, 0.7, 0.6) },
    ["muffin"] = { name = "Muffin", tier = "common", sellPrice = 8, xpValue = 6, weight = 0.3, size = Vector3.new(0.6, 0.6, 0.6) },
    ["brownie"] = { name = "Brownie", tier = "common", sellPrice = 12, xpValue = 8, weight = 0.4, size = Vector3.new(0.7, 0.4, 0.7) },
    ["icecream_cone"] = { name = "Sorvete no Cone", tier = "common", sellPrice = 8, xpValue = 5, weight = 0.3, size = Vector3.new(0.5, 1, 0.5) },
    ["popsicle"] = { name = "Picolé", tier = "common", sellPrice = 6, xpValue = 4, weight = 0.2, size = Vector3.new(0.4, 1.2, 0.4) },
    ["pretzel"] = { name = "Pretzel", tier = "common", sellPrice = 7, xpValue = 5, weight = 0.25, size = Vector3.new(0.8, 0.3, 0.8) },
    ["churro"] = { name = "Churro", tier = "common", sellPrice = 9, xpValue = 6, weight = 0.25, size = Vector3.new(0.5, 1.5, 0.5) },
    ["waffle"] = { name = "Waffle", tier = "common", sellPrice = 12, xpValue = 8, weight = 0.35, size = Vector3.new(1, 0.4, 1) },
    ["pancake"] = { name = "Panqueca", tier = "common", sellPrice = 10, xpValue = 7, weight = 0.3, size = Vector3.new(1, 0.3, 1) },
    ["toast"] = { name = "Torrada", tier = "common", sellPrice = 5, xpValue = 3, weight = 0.15, size = Vector3.new(0.8, 0.2, 0.8) },
    ["bagel"] = { name = "Bagel", tier = "common", sellPrice = 8, xpValue = 6, weight = 0.25, size = Vector3.new(0.8, 0.3, 0.8) },
    ["croissant"] = { name = "Croissant", tier = "common", sellPrice = 10, xpValue = 7, weight = 0.2, size = Vector3.new(1, 0.4, 0.6) },

    ["cheeseburger"] = { name = "Cheeseburger", tier = "uncommon", sellPrice = 25, xpValue = 20, weight = 1.1, size = Vector3.new(1, 0.6, 1) },
    ["bacon_burger"] = { name = "Hambúrguer de Bacon", tier = "uncommon", sellPrice = 30, xpValue = 25, weight = 1.2, size = Vector3.new(1, 0.6, 1) },
    ["pepperoni_pizza"] = { name = "Pizza Pepperoni", tier = "uncommon", sellPrice = 28, xpValue = 22, weight = 0.7, size = Vector3.new(1.5, 0.4, 1) },
    ["chicken_wrap"] = { name = "Wrap de Frango", tier = "uncommon", sellPrice = 22, xpValue = 18, weight = 0.6, size = Vector3.new(1.2, 0.5, 0.8) },
    ["fish_taco"] = { name = "Taco de Peixe", tier = "uncommon", sellPrice = 20, xpValue = 16, weight = 0.5, size = Vector3.new(1, 0.5, 0.8) },
    ["ramen"] = { name = "Ramen", tier = "uncommon", sellPrice = 35, xpValue = 30, weight = 0.8, size = Vector3.new(1.2, 0.8, 1.2) },
    ["sushi_roll"] = { name = "Rolo de Sushi", tier = "uncommon", sellPrice = 25, xpValue = 20, weight = 0.4, size = Vector3.new(0.8, 0.5, 0.8) },
    ["dumplings"] = { name = "Bolinhos", tier = "uncommon", sellPrice = 18, xpValue = 15, weight = 0.3, size = Vector3.new(0.6, 0.5, 0.6) },
    ["spring_rolls"] = { name = "Rolinhos Primavera", tier = "uncommon", sellPrice = 15, xpValue = 12, weight = 0.3, size = Vector3.new(1.2, 0.4, 0.4) },
    ["nachos"] = { name = "Nachos", tier = "uncommon", sellPrice = 22, xpValue = 18, weight = 0.6, size = Vector3.new(1.5, 0.5, 1.5) },
    ["quesadilla"] = { name = "Quesadilla", tier = "uncommon", sellPrice = 20, xpValue = 16, weight = 0.5, size = Vector3.new(1.2, 0.4, 1.2) },
    ["falafel"] = { name = "Falafel", tier = "uncommon", sellPrice = 15, xpValue = 12, weight = 0.4, size = Vector3.new(0.6, 0.6, 0.6) },
    ["gyro"] = { name = "Gyro", tier = "uncommon", sellPrice = 25, xpValue = 20, weight = 0.7, size = Vector3.new(1, 0.6, 0.8) },
    ["shawarma"] = { name = "Shawarma", tier = "uncommon", sellPrice = 28, xpValue = 22, weight = 0.8, size = Vector3.new(1, 0.7, 0.8) },
    ["poutine"] = { name = "Poutine", tier = "uncommon", sellPrice = 30, xpValue = 25, weight = 0.9, size = Vector3.new(1.2, 0.6, 1.2) },
    ["chicken_tenders"] = { name = "Tiras de Frango", tier = "uncommon", sellPrice = 18, xpValue = 15, weight = 0.5, size = Vector3.new(1.5, 0.4, 0.6) },
    ["mozzarella_sticks"] = { name = "Palitos de Mussarela", tier = "uncommon", sellPrice = 15, xpValue = 12, weight = 0.3, size = Vector3.new(1, 0.3, 0.3) },
    ["onion_rings"] = { name = "Anéis de Cebola", tier = "uncommon", sellPrice = 12, xpValue = 10, weight = 0.3, size = Vector3.new(0.8, 0.2, 0.8) },
    ["chicken_nuggets"] = { name = "Nuggets de Frango", tier = "uncommon", sellPrice = 15, xpValue = 12, weight = 0.4, size = Vector3.new(0.6, 0.4, 0.6) },

    ["lobster_roll"] = { name = "Lobster Roll", tier = "rare", sellPrice = 50, xpValue = 40, weight = 0.6, size = Vector3.new(1.2, 0.5, 0.8) },
    ["steak"] = { name = "Bife", tier = "rare", sellPrice = 60, xpValue = 50, weight = 1.0, size = Vector3.new(1.5, 0.5, 1.5) },
    ["ribs"] = { name = "Costelinha", tier = "rare", sellPrice = 55, xpValue = 45, weight = 0.8, size = Vector3.new(1.5, 0.6, 1.2) },
    ["salmon"] = { name = "Salmão", tier = "rare", sellPrice = 45, xpValue = 35, weight = 0.7, size = Vector3.new(1.2, 0.4, 0.8) },
    ["shrimp"] = { name = "Camarão", tier = "rare", sellPrice = 40, xpValue = 32, weight = 0.3, size = Vector3.new(0.6, 0.3, 0.6) },
    ["oysters"] = { name = "Ostras", tier = "rare", sellPrice = 60, xpValue = 50, weight = 0.4, size = Vector3.new(0.8, 0.4, 0.8) },
    ["caviar"] = { name = "Caviar", tier = "rare", sellPrice = 100, xpValue = 80, weight = 0.1, size = Vector3.new(0.4, 0.3, 0.4) },
    ["truffle_fries"] = { name = "Batata Frita com Trufa", tier = "rare", sellPrice = 50, xpValue = 40, weight = 0.5, size = Vector3.new(0.8, 0.3, 0.8) },
    ["foie_gras"] = { name = "Foie Gras", tier = "rare", sellPrice = 80, xpValue = 65, weight = 0.3, size = Vector3.new(0.8, 0.5, 0.6) },
    ["wagyu_burger"] = { name = "Hambúrguer Wagyu", tier = "rare", sellPrice = 70, xpValue = 55, weight = 1.2, size = Vector3.new(1, 0.7, 1) },
    ["lamb_chops"] = { name = "Costeletas de Cordeiro", tier = "rare", sellPrice = 55, xpValue = 45, weight = 0.6, size = Vector3.new(1, 0.6, 0.8) },
    ["duck_confit"] = { name = "Confit de Pato", tier = "rare", sellPrice = 65, xpValue = 52, weight = 0.7, size = Vector3.new(1.2, 0.5, 1) },
    ["king_crab"] = { name = "Caranguejo Rei", tier = "rare", sellPrice = 80, xpValue = 65, weight = 1.5, size = Vector3.new(1.5, 0.8, 1.5) },
    ["scallops"] = { name = "Vieiras", tier = "rare", sellPrice = 55, xpValue = 44, weight = 0.4, size = Vector3.new(0.6, 0.4, 0.6) },

    ["golden_steak"] = { name = "Bife Dourado", tier = "epic", sellPrice = 150, xpValue = 120, weight = 1.0, size = Vector3.new(1.5, 0.5, 1.5) },
    ["diamond_cake"] = { name = "Bolo de Diamante", tier = "epic", sellPrice = 200, xpValue = 160, weight = 0.8, size = Vector3.new(1.2, 1.5, 1.2) },
    ["rainbow_sushi"] = { name = "Sushi Arco-íris", tier = "epic", sellPrice = 180, xpValue = 140, weight = 0.5, size = Vector3.new(0.8, 0.5, 0.8) },
    ["phoenix_ramen"] = { name = "Ramen Fênix", tier = "epic", sellPrice = 220, xpValue = 180, weight = 0.9, size = Vector3.new(1.2, 0.8, 1.2) },
    ["void_burger"] = { name = "Hambúrguer do Vazio", tier = "epic", sellPrice = 250, xpValue = 200, weight = 1.2, size = Vector3.new(1, 0.7, 1) },
    ["celestial_pizza"] = { name = "Pizza Celestial", tier = "epic", sellPrice = 300, xpValue = 250, weight = 0.8, size = Vector3.new(1.5, 0.4, 1.5) },
    ["obsidian_steak"] = { name = "Bife Obsidiana", tier = "epic", sellPrice = 280, xpValue = 220, weight = 1.1, size = Vector3.new(1.5, 0.5, 1.5) },
    ["shadow_sushi"] = { name = "Sushi Sombrio", tier = "epic", sellPrice = 200, xpValue = 160, weight = 0.5, size = Vector3.new(0.8, 0.5, 0.8) },
    ["galactic_taco"] = { name = "Taco Galáctico", tier = "epic", sellPrice = 240, xpValue = 190, weight = 0.6, size = Vector3.new(1, 0.6, 0.8) },
    ["quantum_sandwich"] = { name = "Sanduíche Quântico", tier = "epic", sellPrice = 260, xpValue = 210, weight = 0.7, size = Vector3.new(1.2, 0.6, 1) },

    ["legendary_burger"] = { name = "Hambúrguer Lendário", tier = "legendary", sellPrice = 500, xpValue = 400, weight = 1.2, size = Vector3.new(1, 0.8, 1) },
    ["legendary_pizza"] = { name = "Pizza Lendária", tier = "legendary", sellPrice = 600, xpValue = 500, weight = 0.9, size = Vector3.new(1.5, 0.5, 1.5) },
    ["legendary_cake"] = { name = "Bolo Lendário", tier = "legendary", sellPrice = 550, xpValue = 450, weight = 1.0, size = Vector3.new(1.2, 1.8, 1.2) },
    ["legendary_steak"] = { name = "Bife Lendário", tier = "legendary", sellPrice = 500, xpValue = 400, weight = 1.2, size = Vector3.new(1.5, 0.6, 1.5) },
    ["legendary_sushi"] = { name = "Sushi Lendário", tier = "legendary", sellPrice = 450, xpValue = 360, weight = 0.5, size = Vector3.new(0.8, 0.5, 0.8) },
    ["legendary_ramen"] = { name = "Ramen Lendário", tier = "legendary", sellPrice = 500, xpValue = 400, weight = 1.0, size = Vector3.new(1.2, 0.9, 1.2) },

    ["mythic_burger"] = { name = "Hambúrguer Mítico", tier = "mythic", sellPrice = 1500, xpValue = 1200, weight = 1.5, size = Vector3.new(1.2, 1, 1.2) },
    ["mythic_cake"] = { name = "Bolo Mítico", tier = "mythic", sellPrice = 2000, xpValue = 1600, weight = 1.2, size = Vector3.new(1.5, 2, 1.5) },
    ["mythic_steak"] = { name = "Bife Mítico", tier = "mythic", sellPrice = 1800, xpValue = 1500, weight = 1.3, size = Vector3.new(1.5, 0.7, 1.5) },
}

-- =============================================================================
-- FLAT PET TABLE (for server systems)
-- =============================================================================

Config.Pets = {
    ["corgi_common"] = { id = "corgi_common", name = "Corgi", archetype = "Quadruped", rarity = "common", baseStats = { carryBonus = 2, speedBonus = 1.1, stabilityBonus = 0.15 }, skills = { "fetch", "herd" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "dog_treat" } }, [3] = { level = 30, items = { "golden_bone" } } }, modelPath = "pets/corgi_common.glb", scale = 1.0 },
    ["shiba_inu_common"] = { id = "shiba_inu_common", name = "Shiba Inu", archetype = "Quadruped", rarity = "common", baseStats = { carryBonus = 1, speedBonus = 1.2, stabilityBonus = 0.1 }, skills = { "track", "herd" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "dog_treat" } }, [3] = { level = 30, items = { "golden_bone" } } }, modelPath = "pets/shiba_inu_common.glb", scale = 1.0 },
    ["beagle_common"] = { id = "beagle_common", name = "Beagle", archetype = "Quadruped", rarity = "common", baseStats = { carryBonus = 1, speedBonus = 1.1, stabilityBonus = 0.15 }, skills = { "track", "fetch" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "dog_treat" } }, [3] = { level = 30, items = { "golden_bone" } } }, modelPath = "pets/beagle_common.glb", scale = 1.0 },
    ["pug_common"] = { id = "pug_common", name = "Pug", archetype = "Quadruped", rarity = "common", baseStats = { carryBonus = 2, speedBonus = 1.0, stabilityBonus = 0.2 }, skills = { "guard", "fetch" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "dog_treat" } }, [3] = { level = 30, items = { "golden_bone" } } }, modelPath = "pets/pug_common.glb", scale = 0.9 },
    ["french_bulldog_common"] = { id = "french_bulldog_common", name = "Buldogue Francês", archetype = "Quadruped", rarity = "common", baseStats = { carryBonus = 2, speedBonus = 1.0, stabilityBonus = 0.2 }, skills = { "guard", "herd" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "dog_treat" } }, [3] = { level = 30, items = { "golden_bone" } } }, modelPath = "pets/french_bulldog_common.glb", scale = 0.9 },
    ["golden_retriever_uncommon"] = { id = "golden_retriever_uncommon", name = "Golden Retriever", archetype = "Quadruped", rarity = "uncommon", baseStats = { carryBonus = 3, speedBonus = 1.2, stabilityBonus = 0.2 }, skills = { "fetch", "herd", "guard" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_bone" } }, [3] = { level = 40, items = { "diamond_collar" } } }, modelPath = "pets/golden_retriever_uncommon.glb", scale = 1.1 },
    ["husky_uncommon"] = { id = "husky_uncommon", name = "Husky", archetype = "Quadruped", rarity = "uncommon", baseStats = { carryBonus = 2, speedBonus = 1.3, stabilityBonus = 0.15 }, skills = { "track", "herd", "fetch" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_bone" } }, [3] = { level = 40, items = { "diamond_collar" } } }, modelPath = "pets/husky_uncommon.glb", scale = 1.1 },
    ["border_collie_uncommon"] = { id = "border_collie_uncommon", name = "Border Collie", archetype = "Quadruped", rarity = "uncommon", baseStats = { carryBonus = 2, speedBonus = 1.3, stabilityBonus = 0.15 }, skills = { "herd", "fetch", "track" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_bone" } }, [3] = { level = 40, items = { "diamond_collar" } } }, modelPath = "pets/border_collie_uncommon.glb", scale = 1.0 },
    ["australian_shepherd_uncommon"] = { id = "australian_shepherd_uncommon", name = "Pastor Australiano", archetype = "Quadruped", rarity = "uncommon", baseStats = { carryBonus = 2, speedBonus = 1.2, stabilityBonus = 0.2 }, skills = { "herd", "guard", "fetch" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_bone" } }, [3] = { level = 40, items = { "diamond_collar" } } }, modelPath = "pets/australian_shepherd_uncommon.glb", scale = 1.1 },
    ["german_shepherd_rare"] = { id = "german_shepherd_rare", name = "Pastor Alemão", archetype = "Quadruped", rarity = "rare", baseStats = { carryBonus = 4, speedBonus = 1.2, stabilityBonus = 0.25 }, skills = { "guard", "track", "herd", "fetch" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_collar" } }, [3] = { level = 50, items = { "rainbow_leash" } } }, modelPath = "pets/german_shepherd_rare.glb", scale = 1.2 },
    ["rottweiler_rare"] = { id = "rottweiler_rare", name = "Rottweiler", archetype = "Quadruped", rarity = "rare", baseStats = { carryBonus = 4, speedBonus = 1.1, stabilityBonus = 0.3 }, skills = { "guard", "herd", "fetch" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_collar" } }, [3] = { level = 50, items = { "rainbow_leash" } } }, modelPath = "pets/rottweiler_rare.glb", scale = 1.2 },
    ["doberman_rare"] = { id = "doberman_rare", name = "Doberman", archetype = "Quadruped", rarity = "rare", baseStats = { carryBonus = 3, speedBonus = 1.3, stabilityBonus = 0.2 }, skills = { "guard", "track", "fetch" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_collar" } }, [3] = { level = 50, items = { "rainbow_leash" } } }, modelPath = "pets/doberman_rare.glb", scale = 1.1 },
    ["great_dane_epic"] = { id = "great_dane_epic", name = "Dogue Alemão", archetype = "Quadruped", rarity = "epic", baseStats = { carryBonus = 6, speedBonus = 1.1, stabilityBonus = 0.35 }, skills = { "guard", "herd", "track", "fetch" }, evolutionStages = 4, evolutionRequirements = { [2] = { level = 30, items = { "rainbow_leash" } }, [3] = { level = 55, items = { "celestial_tag" } }, [4] = { level = 75, items = { "void_collar" } } }, modelPath = "pets/great_dane_epic.glb", scale = 1.5 },
    ["irish_wolfhound_epic"] = { id = "irish_wolfhound_epic", name = "Wolfhound Irlandês", archetype = "Quadruped", rarity = "epic", baseStats = { carryBonus = 5, speedBonus = 1.2, stabilityBonus = 0.3 }, skills = { "track", "guard", "fetch", "herd" }, evolutionStages = 4, evolutionRequirements = { [2] = { level = 30, items = { "rainbow_leash" } }, [3] = { level = 55, items = { "celestial_tag" } }, [4] = { level = 75, items = { "void_collar" } } }, modelPath = "pets/irish_wolfhound_epic.glb", scale = 1.4 },
    ["saint_bernard_legendary"] = { id = "saint_bernard_legendary", name = "São Bernardo", archetype = "Quadruped", rarity = "legendary", baseStats = { carryBonus = 8, speedBonus = 1.0, stabilityBonus = 0.4 }, skills = { "guard", "fetch", "herd", "track", "rescue" }, evolutionStages = 5, evolutionRequirements = { [2] = { level = 35, items = { "celestial_tag" } }, [3] = { level = 60, items = { "void_collar" } }, [4] = { level = 80, items = { "mythic_medal" } }, [5] = { level = 100, items = { "divine_bell" } } }, modelPath = "pets/saint_bernard_legendary.glb", scale = 1.6 },

    ["chicken_common"] = { id = "chicken_common", name = "Galinha", archetype = "Biped", rarity = "common", baseStats = { carryBonus = 1, speedBonus = 1.2, stabilityBonus = 0.1, throwBonus = 1.5 }, skills = { "throw", "stack" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "corn" } }, [3] = { level = 30, items = { "golden_egg" } } }, modelPath = "pets/chicken_common.glb", scale = 0.8 },
    ["penguin_common"] = { id = "penguin_common", name = "Pinguim", archetype = "Biped", rarity = "common", baseStats = { carryBonus = 1, speedBonus = 1.1, stabilityBonus = 0.15, throwBonus = 1.3 }, skills = { "stack", "balance" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "fish" } }, [3] = { level = 30, items = { "golden_fish" } } }, modelPath = "pets/penguin_common.glb", scale = 0.7 },
    ["ostrich_uncommon"] = { id = "ostrich_uncommon", name = "Avestruz", archetype = "Biped", rarity = "uncommon", baseStats = { carryBonus = 2, speedBonus = 1.4, stabilityBonus = 0.1, throwBonus = 1.6 }, skills = { "throw", "stack", "balance" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_egg" } }, [3] = { level = 40, items = { "diamond_feather" } } }, modelPath = "pets/ostrich_uncommon.glb", scale = 1.3 },
    ["flamingo_uncommon"] = { id = "flamingo_uncommon", name = "Flamingo", archetype = "Biped", rarity = "uncommon", baseStats = { carryBonus = 1, speedBonus = 1.2, stabilityBonus = 0.2, throwBonus = 1.4 }, skills = { "balance", "stack", "juggle" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_egg" } }, [3] = { level = 40, items = { "diamond_feather" } } }, modelPath = "pets/flamingo_uncommon.glb", scale = 1.1 },
    ["roadrunner_rare"] = { id = "roadrunner_rare", name = "Papa-Léguas", archetype = "Biped", rarity = "rare", baseStats = { carryBonus = 2, speedBonus = 1.6, stabilityBonus = 0.15, throwBonus = 1.8 }, skills = { "throw", "stack", "balance", "juggle" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_feather" } }, [3] = { level = 50, items = { "rainbow_feather" } } }, modelPath = "pets/roadrunner_rare.glb", scale = 0.9 },
    ["peacock_rare"] = { id = "peacock_rare", name = "Pavão", archetype = "Biped", rarity = "rare", baseStats = { carryBonus = 1, speedBonus = 1.2, stabilityBonus = 0.2, throwBonus = 1.5 }, skills = { "balance", "juggle", "stack", "throw" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_feather" } }, [3] = { level = 50, items = { "rainbow_feather" } } }, modelPath = "pets/peacock_rare.glb", scale = 1.0 },
    ["secretary_bird_epic"] = { id = "secretary_bird_epic", name = "Secretário", archetype = "Biped", rarity = "epic", baseStats = { carryBonus = 3, speedBonus = 1.4, stabilityBonus = 0.25, throwBonus = 2.0 }, skills = { "throw", "stack", "balance", "juggle", "stomp" }, evolutionStages = 4, evolutionRequirements = { [2] = { level = 30, items = { "rainbow_feather" } }, [3] = { level = 55, items = { "celestial_feather" } }, [4] = { level = 75, items = { "void_feather" } } }, modelPath = "pets/secretary_bird_epic.glb", scale = 1.2 },
    ["phoenix_chick_epic"] = { id = "phoenix_chick_epic", name = "Filhote de Fênix", archetype = "Biped", rarity = "epic", baseStats = { carryBonus = 2, speedBonus = 1.5, stabilityBonus = 0.2, throwBonus = 2.2 }, skills = { "throw", "stack", "balance", "juggle", "rebirth" }, evolutionStages = 4, evolutionRequirements = { [2] = { level = 30, items = { "rainbow_feather" } }, [3] = { level = 55, items = { "celestial_feather" } }, [4] = { level = 75, items = { "void_feather" } } }, modelPath = "pets/phoenix_chick_epic.glb", scale = 0.8 },
    ["ostrich_king_legendary"] = { id = "ostrich_king_legendary", name = "Rei dos Avestruzes", archetype = "Biped", rarity = "legendary", baseStats = { carryBonus = 5, speedBonus = 1.6, stabilityBonus = 0.3, throwBonus = 2.5 }, skills = { "throw", "stack", "balance", "juggle", "stomp", "charge" }, evolutionStages = 5, evolutionRequirements = { [2] = { level = 35, items = { "celestial_feather" } }, [3] = { level = 60, items = { "void_feather" } }, [4] = { level = 80, items = { "mythic_feather" } }, [5] = { level = 100, items = { "divine_crown" } } }, modelPath = "pets/ostrich_king_legendary.glb", scale = 1.5 },

    ["parrot_common"] = { id = "parrot_common", name = "Papagaio", archetype = "Flyer", rarity = "common", baseStats = { carryBonus = 0, speedBonus = 1.5, stabilityBonus = 0.05, glideBonus = true }, skills = { "scout", "airlift" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "sunflower_seeds" } }, [3] = { level = 30, items = { "golden_seed" } } }, modelPath = "pets/parrot_common.glb", scale = 0.6 },
    ["hummingbird_common"] = { id = "hummingbird_common", name = "Beija-Flor", archetype = "Flyer", rarity = "common", baseStats = { carryBonus = 0, speedBonus = 1.6, stabilityBonus = 0.0, glideBonus = true }, skills = { "scout", "dive" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "nectar" } }, [3] = { level = 30, items = { "golden_nectar" } } }, modelPath = "pets/hummingbird_common.glb", scale = 0.3 },
    ["eagle_uncommon"] = { id = "eagle_uncommon", name = "Águia", archetype = "Flyer", rarity = "uncommon", baseStats = { carryBonus = 1, speedBonus = 1.5, stabilityBonus = 0.1, glideBonus = true }, skills = { "scout", "airlift", "dive" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_seed" } }, [3] = { level = 40, items = { "diamond_talon" } } }, modelPath = "pets/eagle_uncommon.glb", scale = 1.0 },
    ["owl_uncommon"] = { id = "owl_uncommon", name = "Coruja", archetype = "Flyer", rarity = "uncommon", baseStats = { carryBonus = 0, speedBonus = 1.3, stabilityBonus = 0.15, glideBonus = true }, skills = { "scout", "airlift", "wind_gust" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_seed" } }, [3] = { level = 40, items = { "diamond_talon" } } }, modelPath = "pets/owl_uncommon.glb", scale = 0.8 },
    ["dragon_whelp_rare"] = { id = "dragon_whelp_rare", name = "Filhote de Dragão", archetype = "Flyer", rarity = "rare", baseStats = { carryBonus = 2, speedBonus = 1.4, stabilityBonus = 0.15, glideBonus = true }, skills = { "scout", "airlift", "dive", "wind_gust" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_talon" } }, [3] = { level = 50, items = { "rainbow_scale" } } }, modelPath = "pets/dragon_whelp_rare.glb", scale = 1.1 },
    ["griffin_rare"] = { id = "griffin_rare", name = "Grifo", archetype = "Flyer", rarity = "rare", baseStats = { carryBonus = 2, speedBonus = 1.5, stabilityBonus = 0.1, glideBonus = true }, skills = { "airlift", "dive", "wind_gust", "scout" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_talon" } }, [3] = { level = 50, items = { "rainbow_scale" } } }, modelPath = "pets/griffin_rare.glb", scale = 1.3 },
    ["phoenix_epic"] = { id = "phoenix_epic", name = "Fênix", archetype = "Flyer", rarity = "epic", baseStats = { carryBonus = 3, speedBonus = 1.6, stabilityBonus = 0.2, glideBonus = true }, skills = { "scout", "airlift", "dive", "wind_gust", "rebirth" }, evolutionStages = 4, evolutionRequirements = { [2] = { level = 30, items = { "rainbow_scale" } }, [3] = { level = 55, items = { "celestial_feather" } }, [4] = { level = 75, items = { "void_feather" } } }, modelPath = "pets/phoenix_epic.glb", scale = 1.2 },
    ["thunderbird_legendary"] = { id = "thunderbird_legendary", name = "Pássaro Trovejante", archetype = "Flyer", rarity = "legendary", baseStats = { carryBonus = 4, speedBonus = 1.7, stabilityBonus = 0.25, glideBonus = true }, skills = { "scout", "airlift", "dive", "wind_gust", "rebirth", "storm_call" }, evolutionStages = 5, evolutionRequirements = { [2] = { level = 35, items = { "celestial_feather" } }, [3] = { level = 60, items = { "void_feather" } }, [4] = { level = 80, items = { "mythic_feather" } }, [5] = { level = 100, items = { "divine_talon" } } }, modelPath = "pets/thunderbird_legendary.glb", scale = 1.5 },

    ["goldfish_common"] = { id = "goldfish_common", name = "Peixe Dourado", archetype = "Swimmer", rarity = "common", baseStats = { carryBonus = 1, speedBonus = 1.0, stabilityBonus = 0.2, waterBonus = 1.3 }, skills = { "dive", "current_ride" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "fish_food" } }, [3] = { level = 30, items = { "golden_flake" } } }, modelPath = "pets/goldfish_common.glb", scale = 0.5 },
    ["betta_fish_common"] = { id = "betta_fish_common", name = "Betta", archetype = "Swimmer", rarity = "common", baseStats = { carryBonus = 0, speedBonus = 1.1, stabilityBonus = 0.15, waterBonus = 1.2 }, skills = { "current_ride", "bubble_shield" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 15, items = { "fish_food" } }, [3] = { level = 30, items = { "golden_flake" } } }, modelPath = "pets/betta_fish_common.glb", scale = 0.4 },
    ["turtle_uncommon"] = { id = "turtle_uncommon", name = "Tartaruga", archetype = "Swimmer", rarity = "uncommon", baseStats = { carryBonus = 2, speedBonus = 0.8, stabilityBonus = 0.4, waterBonus = 1.4 }, skills = { "bubble_shield", "dive", "current_ride" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_flake" } }, [3] = { level = 40, items = { "diamond_shell" } } }, modelPath = "pets/turtle_uncommon.glb", scale = 0.8 },
    ["otter_uncommon"] = { id = "otter_uncommon", name = "Lontra", archetype = "Swimmer", rarity = "uncommon", baseStats = { carryBonus = 1, speedBonus = 1.2, stabilityBonus = 0.2, waterBonus = 1.5 }, skills = { "sonar", "dive", "current_ride" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 20, items = { "golden_flake" } }, [3] = { level = 40, items = { "diamond_shell" } } }, modelPath = "pets/otter_uncommon.glb", scale = 0.7 },
    ["dolphin_rare"] = { id = "dolphin_rare", name = "Golfinho", archetype = "Swimmer", rarity = "rare", baseStats = { carryBonus = 1, speedBonus = 1.4, stabilityBonus = 0.25, waterBonus = 1.6 }, skills = { "sonar", "current_ride", "bubble_shield", "dive" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_shell" } }, [3] = { level = 50, items = { "rainbow_pearl" } } }, modelPath = "pets/dolphin_rare.glb", scale = 1.2 },
    ["shark_rare"] = { id = "shark_rare", name = "Tubarão", archetype = "Swimmer", rarity = "rare", baseStats = { carryBonus = 2, speedBonus = 1.5, stabilityBonus = 0.2, waterBonus = 1.5 }, skills = { "sonar", "dive", "current_ride", "hunt" }, evolutionStages = 3, evolutionRequirements = { [2] = { level = 25, items = { "diamond_shell" } }, [3] = { level = 50, items = { "rainbow_pearl" } } }, modelPath = "pets/shark_rare.glb", scale = 1.4 },
    ["leviathan_legendary"] = { id = "leviathan_legendary", name = "Leviatã", archetype = "Swimmer", rarity = "legendary", baseStats = { carryBonus = 5, speedBonus = 1.3, stabilityBonus = 0.4, waterBonus = 2.0 }, skills = { "sonar", "dive", "current_ride", "bubble_shield", "hunt", "tsunami" }, evolutionStages = 5, evolutionRequirements = { [2] = { level = 35, items = { "celestial_pearl" } }, [3] = { level = 60, items = { "void_pearl" } }, [4] = { level = 80, items = { "mythic_pearl" } }, [5] = { level = 100, items = { "divine_trident" } } }, modelPath = "pets/leviathan_legendary.glb", scale = 2.0 },
}

-- =============================================================================
-- REBIRTH CONSTANTS
-- =============================================================================

Config.RebirthRequiredLevel = 50
Config.RebirthStatPoints = 5
Config.BaseCarryCapacity = 8
Config.StatPointsPerLevel = 1

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

function Config.GetXPForLevel(level: number): number
    local base = Config.Progression.Level.baseXp
    local growth = Config.Progression.Level.xpGrowth
    return math.floor(base * (growth ^ (level - 1)))
end

-- =============================================================================
-- SUB-CONFIG MODULES (lazy-loaded)
-- =============================================================================

local _monetizationConfig = nil
local _liveOpsConfig = nil
local _analyticsConfig = nil
local _uiConfig = nil
local _localizationConfig = nil
local _worldCatalog = nil

function Config.GetWorldCatalog()
    if not _worldCatalog then
        _worldCatalog = require(script.Parent.WorldCatalog)
    end
    return _worldCatalog
end

function Config.GetMonetizationConfig()
    if not _monetizationConfig then
        _monetizationConfig = require(script.Parent.MonetizationConfig)
    end
    return _monetizationConfig
end

function Config.GetLiveOpsConfig()
    if not _liveOpsConfig then
        _liveOpsConfig = require(script.Parent.LiveOpsConfig)
    end
    return _liveOpsConfig
end

function Config.GetAnalyticsConfig()
    if not _analyticsConfig then
        _analyticsConfig = require(script.Parent.AnalyticsConfig)
    end
    return _analyticsConfig
end

function Config.GetUIConfig()
    if not _uiConfig then
        _uiConfig = require(script.Parent.UIConfig)
    end
    return _uiConfig
end

function Config.GetLocalizationConfig()
    if not _localizationConfig then
        _localizationConfig = require(script.Parent.LocalizationConfig)
    end
    return _localizationConfig
end

return Config