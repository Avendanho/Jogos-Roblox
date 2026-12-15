--!strict
-- LiveOpsConfig: Events, Daily Rewards, Battle Pass, Codes, Seasonal Content

local LiveOpsConfig = {}

-- =============================================================================
-- DAILY REWARDS
-- =============================================================================

export type DailyReward = {
    day: number,
    rewardType: "money" | "gems" | "xp" | "food" | "pet" | "cosmetic" | "boost",
    rewardId: string,
    amount: number,
    isPremium: boolean?, -- VIP only
}

LiveOpsConfig.DailyRewards = {
    -- Week 1
    [1] = { day = 1, rewardType = "money", rewardId = "money", amount = 500 },
    [2] = { day = 2, rewardType = "gems", rewardId = "gems", amount = 10 },
    [3] = { day = 3, rewardType = "food", rewardId = "hamburger", amount = 3 },
    [4] = { day = 4, rewardType = "money", rewardId = "money", amount = 1000 },
    [5] = { day = 5, rewardType = "boost", rewardId = "xpBoost1h", amount = 1 },
    [6] = { day = 6, rewardType = "gems", rewardId = "gems", amount = 25 },
    [7] = { day = 7, rewardType = "pet", rewardId = "random_common_pet", amount = 1, isPremium = false },

    -- Week 2
    [8] = { day = 8, rewardType = "money", rewardId = "money", amount = 1500 },
    [9] = { day = 9, rewardType = "food", rewardId = "pizza", amount = 2 },
    [10] = { day = 10, rewardType = "gems", rewardId = "gems", amount = 30 },
    [11] = { day = 11, rewardType = "boost", rewardId = "luckBoost1h", amount = 1 },
    [12] = { day = 12, rewardType = "money", rewardId = "money", amount = 2000 },
    [13] = { day = 13, rewardType = "food", rewardId = "taco", amount = 5 },
    [14] = { day = 14, rewardType = "pet", rewardId = "random_uncommon_pet", amount = 1, isPremium = false },

    -- Week 3
    [15] = { day = 15, rewardType = "money", rewardId = "money", amount = 3000 },
    [16] = { day = 16, rewardType = "gems", rewardId = "gems", amount = 50 },
    [17] = { day = 17, rewardType = "food", rewardId = "sushi", amount = 3 },
    [18] = { day = 18, rewardType = "boost", rewardId = "xpBoost8h", amount = 1 },
    [19] = { day = 19, rewardType = "money", rewardId = "money", amount = 4000 },
    [20] = { day = 20, rewardType = "food", rewardId = "burger", amount = 2 },
    [21] = { day = 21, rewardType = "pet", rewardId = "random_rare_pet", amount = 1, isPremium = false },

    -- Week 4 (VIP exclusive on day 28)
    [22] = { day = 22, rewardType = "money", rewardId = "money", amount = 5000 },
    [23] = { day = 23, rewardType = "gems", rewardId = "gems", amount = 75 },
    [24] = { day = 24, rewardType = "food", rewardId = "steak", amount = 1 },
    [25] = { day = 25, rewardType = "boost", rewardId = "luckBoost8h", amount = 1 },
    [26] = { day = 26, rewardType = "money", rewardId = "money", amount = 7500 },
    [27] = { day = 27, rewardType = "food", rewardId = "legendary_burger", amount = 1 },
    [28] = { day = 28, rewardType = "pet", rewardId = "vip_exclusive_pet", amount = 1, isPremium = true },
}

LiveOpsConfig.MaxStreak = 28
LiveOpsConfig.StreakResetGracePeriod = 86400 * 2 -- 48 hours grace

-- =============================================================================
-- WEEKLY QUESTS
-- =============================================================================

export type WeeklyQuest = {
    id: string,
    name: string,
    description: string,
    objective: {
        type: "pickup_food" | "sell_food" | "earn_money" | "gain_xp" | "visit_restaurant" | "equip_pet" | "trade" | "collect_income" | "mutate_food" | "rebirth",
        target: number,
        foodTier: string?,
    },
    rewards: {
        money: number?,
        gems: number?,
        xp: number?,
        food: { id: string, amount: number }?,
        pet: string?, -- pet template ID
        cosmetic: string?,
    },
    resetDay: number, -- 1=Monday, 7=Sunday
}

LiveOpsConfig.WeeklyQuests = {
    {
        id = "food_collector",
        name = "Coletor de Alimentos",
        description = "Colete 100 alimentos quaisquer",
        objective = { type = "pickup_food", target = 100 },
        rewards = { money = 5000, gems = 50 },
        resetDay = 1,
    },
    {
        id = "master_chef",
        name = "Mestre Cuca",
        description = "Venda 50 alimentos de tier Rare ou superior",
        objective = { type = "sell_food", target = 50, foodTier = "rare" },
        rewards = { money = 10000, gems = 100, food = { id = "golden_steak", amount = 1 } },
        resetDay = 1,
    },
    {
        id = "money_maker",
        name = "Fazedor de Dinheiro",
        description = "Ganhe 100.000 moedas",
        objective = { type = "earn_money", target = 100000 },
        rewards = { money = 15000, gems = 75 },
        resetDay = 1,
    },
    {
        id = "xp_grinder",
        name = "Caçador de XP",
        description = "Ganhe 50.000 XP",
        objective = { type = "gain_xp", target = 50000 },
        rewards = { money = 8000, xp = 10000 },
        resetDay = 1,
    },
    {
        id = "restaurant_tycoon",
        name = "Magnata de Restaurante",
        description = "Visite seu restaurante 10 vezes",
        objective = { type = "visit_restaurant", target = 10 },
        rewards = { money = 5000, gems = 50 },
        resetDay = 1,
    },
    {
        id = "pet_trainer",
        name = "Treinador de Pets",
        description = "Equipe um pet por 1 hora total",
        objective = { type = "equip_pet", target = 3600 },
        rewards = { money = 3000, gems = 25, pet = "random_common_pet" },
        resetDay = 1,
    },
    {
        id = "social_trader",
        name = "Comerciante Social",
        description = "Complete 3 trocas com outros jogadores",
        objective = { type = "trade", target = 3 },
        rewards = { money = 5000, gems = 50 },
        resetDay = 1,
    },
    {
        id = "income_collector",
        name = "Coletor de Renda",
        description = "Colete renda do restaurante 20 vezes",
        objective = { type = "collect_income", target = 20 },
        rewards = { money = 10000, gems = 100 },
        resetDay = 1,
    },
    {
        id = "mutation_hunter",
        name = "Caçador de Mutações",
        description = "Obtenha 5 alimentos mutados",
        objective = { type = "mutate_food", target = 5 },
        rewards = { money = 15000, gems = 150, food = { id = "diamond_cake", amount = 1 } },
        resetDay = 1,
    },
    {
        id = "rebirth_seeker",
        name = "Buscador de Renascimento",
        description = "Faça 1 Renascimento",
        objective = { type = "rebirth", target = 1 },
        rewards = { money = 50000, gems = 500, pet = "random_epic_pet" },
        resetDay = 1,
    },
}

-- =============================================================================
-- SEASONAL EVENTS
-- =============================================================================

export type SeasonalEvent = {
    id: string,
    name: string,
    description: string,
    startDate: { month: number, day: number }, -- Month/Day
    endDate: { month: number, day: number },
    yearly: boolean,
    eventCurrency: string?, -- e.g., "candy_canes", "pumpkins"
    shop: { [string]: { cost: number, reward: any } }, -- currency -> reward
    quests: { string }, -- Quest IDs
    rewards: {
        participation: any?,
        completion: any?,
        leaderboard: { [number]: any }?, -- rank -> reward
    },
    decorations: { string }, -- Asset IDs for map decorations
    music: string?, -- Sound ID
}

LiveOpsConfig.SeasonalEvents = {
    {
        id = "new_year",
        name = "Ano Novo",
        description = "Celebre a virada do ano com fogos de artifício e comidas festivas!",
        startDate = { month = 12, day = 26 },
        endDate = { month = 1, day = 7 },
        yearly = true,
        eventCurrency = "fireworks",
        shop = {
            firework_food = { cost = 50, reward = { food = "firework_cake", amount = 1 } },
            party_hat = { cost = 100, reward = { cosmetic = "party_hat" } },
            new_year_pet = { cost = 500, reward = { pet = "phoenix_chick_epic" } },
        },
        quests = { "ny_pickup", "ny_sell", "ny_mutate" },
        rewards = {
            participation = { money = 10000, gems = 100 },
            completion = { money = 50000, gems = 500, pet = "phoenix_epic" },
            leaderboard = {
                [1] = { money = 500000, gems = 5000, pet = "thunderbird_legendary", title = "Rei do Ano Novo" },
                [2] = { money = 200000, gems = 2000, pet = "phoenix_epic" },
                [3] = { money = 100000, gems = 1000 },
                [10] = { money = 50000, gems = 500 },
            },
        },
        decorations = { "fireworks_show", "confetti_cannons", "countdown_clock" },
        music = "rbxassetid://0",
    },
    {
        id = "valentines",
        name = "Dia dos Namorados",
        description = "Amor está no ar! Colete corações e ganhe pets românticos.",
        startDate = { month = 2, day = 1 },
        endDate = { month = 2, day = 14 },
        yearly = true,
        eventCurrency = "hearts",
        shop = {
            chocolate_box = { cost = 30, reward = { food = "chocolate_box", amount = 1 } },
            rose_petals = { cost = 50, reward = { cosmetic = "rose_petals_trail" } },
            lovebird_pet = { cost = 300, reward = { pet = "lovebird_rare" } },
        },
        quests = { "val_collect", "val_gift", "val_trade" },
        rewards = {
            participation = { money = 5000, gems = 50 },
            completion = { money = 25000, gems = 250, pet = "lovebird_rare" },
        },
        decorations = { "heart_balloons", "cupid_arrows", "rose_arches" },
        music = "rbxassetid://0",
    },
    {
        id = "easter",
        name = "Páscoa",
        description = "Caça aos ovos! Encontre ovos escondidos pelo mapa.",
        startDate = { month = 3, day = 20 },
        endDate = { month = 4, day = 10 },
        yearly = true,
        eventCurrency = "easter_eggs",
        shop = {
            chocolate_egg = { cost = 20, reward = { food = "chocolate_egg", amount = 1 } },
            bunny_ears = { cost = 80, reward = { cosmetic = "bunny_ears" } },
            easter_bunny = { cost = 400, reward = { pet = "easter_bunny_epic" } },
        },
        quests = { "easter_hunt", "easter_hatch", "easter_share" },
        rewards = {
            participation = { money = 10000, gems = 100 },
            completion = { money = 50000, gems = 500, pet = "easter_bunny_epic" },
        },
        decorations = { "giant_eggs", "bunny_trails", "spring_flowers" },
        music = "rbxassetid://0",
    },
    {
        id = "halloween",
        name = "Halloween",
        description = "Doces ou travessuras! Cuidado com os fantasmas na cozinha.",
        startDate = { month = 10, day = 15 },
        endDate = { month = 11, day = 5 },
        yearly = true,
        eventCurrency = "candy_corn",
        shop = {
            candy_bag = { cost = 25, reward = { food = "candy_bag", amount = 1 } },
            pumpkin_head = { cost = 100, reward = { cosmetic = "pumpkin_head" } },
            ghost_pet = { cost = 450, reward = { pet = "ghost_pet_legendary" } },
        },
        quests = { "halloween_trick", "halloween_treat", "halloween_costume" },
        rewards = {
            participation = { money = 15000, gems = 150 },
            completion = { money = 75000, gems = 750, pet = "ghost_pet_legendary" },
            leaderboard = {
                [1] = { money = 1000000, gems = 10000, pet = "void_burger", title = "Rei do Halloween" },
                [2] = { money = 500000, gems = 5000 },
                [3] = { money = 250000, gems = 2500 },
            },
        },
        decorations = { "pumpkins", "spider_webs", "fog_machines", "haunted_music" },
        music = "rbxassetid://0",
    },
    {
        id = "christmas",
        name = "Natal",
        description = "O Papai Noel visitou seu restaurante! Presentes para todos.",
        startDate = { month = 12, day = 1 },
        endDate = { month = 12, day = 31 },
        yearly = true,
        eventCurrency = "gift_boxes",
        shop = {
            gingerbread = { cost = 30, reward = { food = "gingerbread_man", amount = 1 } },
            santa_hat = { cost = 50, reward = { cosmetic = "santa_hat" } },
            reindeer_pet = { cost = 500, reward = { pet = "reindeer_epic" } },
            santa_pet = { cost = 1000, reward = { pet = "santa_claus_legendary" } },
        },
        quests = { "xmas_deliver", "xmas_bake", "xmas_spirit" },
        rewards = {
            participation = { money = 20000, gems = 200 },
            completion = { money = 100000, gems = 1000, pet = "reindeer_epic" },
            leaderboard = {
                [1] = { money = 1000000, gems = 10000, pet = "santa_claus_legendary", title = "Papai Noel" },
                [2] = { money = 500000, gems = 5000 },
                [3] = { money = 250000, gems = 2500 },
            },
        },
        decorations = { "christmas_tree", "snow_fall", "sled", "gift_piles", "christmas_lights" },
        music = "rbxassetid://0",
    },
    {
        id = "summer_festival",
        name = "Festival de Verão",
        description = "Sol, praia e churrasco! O verão chegou no mundo da comida.",
        startDate = { month = 6, day = 21 },
        endDate = { month = 7, day = 21 },
        yearly = true,
        eventCurrency = "sun_tokens",
        shop = {
            ice_cream = { cost = 15, reward = { food = "giant_ice_cream", amount = 1 } },
            sunglasses = { cost = 60, reward = { cosmetic = "sunglasses" } },
            beach_ball_pet = { cost = 350, reward = { pet = "beach_ball_pet_rare" } },
        },
        quests = { "summer_grill", "summer_swim", "summer_party" },
        rewards = {
            participation = { money = 10000, gems = 100 },
            completion = { money = 50000, gems = 500, pet = "beach_ball_pet_rare" },
        },
        decorations = { "beach_umbrellas", "volleyball_net", "bonfire", "tropical_drinks" },
        music = "rbxassetid://0",
    },
}

-- =============================================================================
-- BATTLE PASS
-- =============================================================================

export type BattlePassTier = {
    tier: number,
    freeReward: any?,
    premiumReward: any?,
    xpRequired: number,
}

LiveOpsConfig.BattlePass = {
    seasonDuration = 60 * 24 * 3600, -- 60 days in seconds
    xpPerTier = 1000,
    maxTier = 50,
    premiumPrice = 1200, -- Robux
    premiumBundlePrice = 2500, -- Robux (includes 10 tier skips)

    tiers = {
        [1] = { tier = 1, freeReward = { money = 1000 }, premiumReward = { money = 2000, gems = 50 }, xpRequired = 0 },
        [2] = { tier = 2, freeReward = { gems = 10 }, premiumReward = { gems = 30 }, xpRequired = 1000 },
        [3] = { tier = 3, freeReward = { food = { id = "hamburger", amount = 5 } }, premiumReward = { food = { id = "cheeseburger", amount = 3 } }, xpRequired = 2000 },
        [4] = { tier = 4, freeReward = { money = 1500 }, premiumReward = { money = 3000, xp = 500 }, xpRequired = 3000 },
        [5] = { tier = 5, freeReward = { cosmetic = "bp_s1_t5" }, premiumReward = { pet = "corgi_common", cosmetic = "bp_s1_t5_premium" }, xpRequired = 4000 },
        [6] = { tier = 6, freeReward = { gems = 15 }, premiumReward = { gems = 50 }, xpRequired = 5000 },
        [7] = { tier = 7, freeReward = { money = 2000 }, premiumReward = { money = 5000, food = { id = "pizza", amount = 2 } }, xpRequired = 6000 },
        [8] = { tier = 8, freeReward = { food = { id = "fries", amount = 10 } }, premiumReward = { food = { id = "onion_rings", amount = 5 } }, xpRequired = 7000 },
        [9] = { tier = 9, freeReward = { gems = 20 }, premiumReward = { gems = 75, boost = "xpBoost1h" }, xpRequired = 8000 },
        [10] = { tier = 10, freeReward = { money = 3000 }, premiumReward = { pet = "shiba_inu_common", money = 10000 }, xpRequired = 9000 },
        [11] = { tier = 11, freeReward = { cosmetic = "bp_s1_t11" }, premiumReward = { cosmetic = "bp_s1_t11_premium" }, xpRequired = 10000 },
        [12] = { tier = 12, freeReward = { money = 4000 }, premiumReward = { money = 8000, gems = 100 }, xpRequired = 11000 },
        [13] = { tier = 13, freeReward = { food = { id = "taco", amount = 5 } }, premiumReward = { food = { id = "fish_taco", amount = 3 } }, xpRequired = 12000 },
        [14] = { tier = 14, freeReward = { gems = 25 }, premiumReward = { gems = 100, boost = "luckBoost1h" }, xpRequired = 13000 },
        [15] = { tier = 15, freeReward = { money = 5000 }, premiumReward = { pet = "beagle_common", money = 15000 }, xpRequired = 14000 },
        [16] = { tier = 16, freeReward = { cosmetic = "bp_s1_t16" }, premiumReward = { cosmetic = "bp_s1_t16_premium" }, xpRequired = 15000 },
        [17] = { tier = 17, freeReward = { money = 6000 }, premiumReward = { money = 12000, food = { id = "sushi", amount = 2 } }, xpRequired = 16000 },
        [18] = { tier = 18, freeReward = { gems = 30 }, premiumReward = { gems = 125 }, xpRequired = 17000 },
        [19] = { tier = 19, freeReward = { food = { id = "salad", amount = 5 } }, premiumReward = { food = { id = "ramen", amount = 1 } }, xpRequired = 18000 },
        [20] = { tier = 20, freeReward = { money = 8000 }, premiumReward = { pet = "golden_retriever_uncommon", money = 25000 }, xpRequired = 19000 },
        [21] = { tier = 21, freeReward = { cosmetic = "bp_s1_t21" }, premiumReward = { cosmetic = "bp_s1_t21_premium" }, xpRequired = 20000 },
        [22] = { tier = 22, freeReward = { money = 10000 }, premiumReward = { money = 20000, gems = 150 }, xpRequired = 21000 },
        [23] = { tier = 23, freeReward = { food = { id = "burrito", amount = 3 } }, premiumReward = { food = { id = "quesadilla", amount = 2 } }, xpRequired = 22000 },
        [24] = { tier = 24, freeReward = { gems = 40 }, premiumReward = { gems = 200, boost = "xpBoost8h" }, xpRequired = 23000 },
        [25] = { tier = 25, freeReward = { money = 12000 }, premiumReward = { pet = "husky_uncommon", money = 30000 }, xpRequired = 24000 },
        [26] = { tier = 26, freeReward = { cosmetic = "bp_s1_t26" }, premiumReward = { cosmetic = "bp_s1_t26_premium" }, xpRequired = 25000 },
        [27] = { tier = 27, freeReward = { money = 15000 }, premiumReward = { money = 30000, food = { id = "steak", amount = 1 } }, xpRequired = 26000 },
        [28] = { tier = 28, freeReward = { gems = 50 }, premiumReward = { gems = 250 }, xpRequired = 27000 },
        [29] = { tier = 29, freeReward = { food = { id = "cake", amount = 2 } }, premiumReward = { food = { id = "diamond_cake", amount = 1 } }, xpRequired = 28000 },
        [30] = { tier = 30, freeReward = { money = 20000 }, premiumReward = { pet = "border_collie_uncommon", money = 50000 }, xpRequired = 29000 },
        [31] = { tier = 31, freeReward = { cosmetic = "bp_s1_t31" }, premiumReward = { cosmetic = "bp_s1_t31_premium" }, xpRequired = 30000 },
        [32] = { tier = 32, freeReward = { money = 25000 }, premiumReward = { money = 50000, gems = 300 }, xpRequired = 31000 },
        [33] = { tier = 33, freeReward = { food = { id = "lobster_roll", amount = 1 } }, premiumReward = { food = { id = "caviar", amount = 1 } }, xpRequired = 32000 },
        [34] = { tier = 34, freeReward = { gems = 75 }, premiumReward = { gems = 300, boost = "luckBoost8h" }, xpRequired = 33000 },
        [35] = { tier = 35, freeReward = { money = 30000 }, premiumReward = { pet = "eagle_uncommon", money = 75000 }, xpRequired = 34000 },
        [36] = { tier = 36, freeReward = { cosmetic = "bp_s1_t36" }, premiumReward = { cosmetic = "bp_s1_t36_premium" }, xpRequired = 35000 },
        [37] = { tier = 37, freeReward = { money = 35000 }, premiumReward = { money = 70000, food = { id = "wagyu_burger", amount = 1 } }, xpRequired = 36000 },
        [38] = { tier = 38, freeReward = { gems = 100 }, premiumReward = { gems = 400 }, xpRequired = 37000 },
        [39] = { tier = 39, freeReward = { food = { id = "legendary_burger", amount = 1 } }, premiumReward = { food = { id = "mythic_burger", amount = 1 } }, xpRequired = 38000 },
        [40] = { tier = 40, freeReward = { money = 50000 }, premiumReward = { pet = "german_shepherd_rare", money = 100000 }, xpRequired = 39000 },
        [41] = { tier = 41, freeReward = { cosmetic = "bp_s1_t41" }, premiumReward = { cosmetic = "bp_s1_t41_premium" }, xpRequired = 40000 },
        [42] = { tier = 42, freeReward = { money = 60000 }, premiumReward = { money = 120000, gems = 500 }, xpRequired = 41000 },
        [43] = { tier = 43, freeReward = { food = { id = "golden_steak", amount = 1 } }, premiumReward = { food = { id = "void_burger", amount = 1 } }, xpRequired = 42000 },
        [44] = { tier = 44, freeReward = { gems = 150 }, premiumReward = { gems = 600, boost = "xpBoost24h" }, xpRequired = 43000 },
        [45] = { tier = 45, freeReward = { money = 75000 }, premiumReward = { pet = "phoenix_epic", money = 150000 }, xpRequired = 44000 },
        [46] = { tier = 46, freeReward = { cosmetic = "bp_s1_t46" }, premiumReward = { cosmetic = "bp_s1_t46_premium" }, xpRequired = 45000 },
        [47] = { tier = 47, freeReward = { money = 100000 }, premiumReward = { money = 200000, food = { id = "celestial_pizza", amount = 1 } }, xpRequired = 46000 },
        [48] = { tier = 48, freeReward = { gems = 200 }, premiumReward = { gems = 800 }, xpRequired = 47000 },
        [49] = { tier = 49, freeReward = { money = 150000 }, premiumReward = { pet = "great_dane_epic", money = 300000 }, xpRequired = 48000 },
        [50] = { tier = 50, freeReward = { cosmetic = "bp_s1_t50_grand" }, premiumReward = { pet = "saint_bernard_legendary", money = 500000, gems = 2000, title = "Campeão da Temporada 1" }, xpRequired = 49000 },
    },
}

-- =============================================================================
-- CODES SYSTEM
-- =============================================================================

export type RedeemCode = {
    code: string,
    rewards: {
        money: number?,
        gems: number?,
        xp: number?,
        food: { id: string, amount: number }?,
        pet: string?,
        cosmetic: string?,
        boost: { type: string, multiplier: number, duration: number }?,
    },
    uses: number, -- Max uses per player (1 = single use)
    expiresAt: number?, -- Unix timestamp, nil = never expires
    maxGlobalUses: number?, -- Global limit across all players
    requiredLevel: number?,
    requiredRebirths: number?,
    notes: string?,
}

LiveOpsConfig.RedeemCodes = {
    -- Launch codes
    WELCOME = {
        code = "WELCOME",
        rewards = { money = 5000, gems = 50, food = { id = "hamburger", amount = 5 } },
        uses = 1,
        expiresAt = nil,
        maxGlobalUses = nil,
        requiredLevel = 1,
        notes = "Código de boas-vindas para novos jogadores",
    },

    FIRSTFOOD = {
        code = "FIRSTFOOD",
        rewards = { money = 2000, gems = 20, pet = "chicken_common" },
        uses = 1,
        expiresAt = nil,
        maxGlobalUses = 100000,
        requiredLevel = 1,
        notes = "Primeiro pet grátis",
    },

    -- Social media codes
    TWITTER = {
        code = "TWITTER",
        rewards = { money = 10000, gems = 100, cosmetic = "twitter_badge" },
        uses = 1,
        expiresAt = nil,
        maxGlobalUses = 50000,
        requiredLevel = 5,
        notes = "Siga-nos no Twitter/X",
    },

    YOUTUBE = {
        code = "YOUTUBE",
        rewards = { money = 15000, gems = 150, food = { id = "pizza", amount = 3 } },
        uses = 1,
        expiresAt = nil,
        maxGlobalUses = 50000,
        requiredLevel = 5,
        notes = "Inscreva-se no YouTube",
    },

    DISCORD = {
        code = "DISCORD",
        rewards = { money = 10000, gems = 100, pet = "pug_common" },
        uses = 1,
        expiresAt = nil,
        maxGlobalUses = 50000,
        requiredLevel = 5,
        notes = "Entre no Discord",
    },

    -- Update codes (rotated per update)
    UPDATE1 = {
        code = "UPDATE1",
        rewards = { money = 25000, gems = 250, boost = { type = "xpBoost", multiplier = 2, duration = 3600 } },
        uses = 1,
        expiresAt = 1798761600, -- Example: 2026-12-31
        maxGlobalUses = 200000,
        requiredLevel = 10,
        notes = "Código da Atualização 1.0",
    },

    -- Milestone codes
    MILESTONE_10K = {
        code = "10KPLAYERS",
        rewards = { money = 50000, gems = 500, pet = "golden_retriever_uncommon" },
        uses = 1,
        expiresAt = nil,
        maxGlobalUses = 10000,
        requiredLevel = 1,
        notes = "10.000 jogadores!",
    },

    MILESTONE_100K = {
        code = "100KPLAYERS",
        rewards = { money = 100000, gems = 1000, pet = "german_shepherd_rare", cosmetic = "100k_badge" },
        uses = 1,
        expiresAt = nil,
        maxGlobalUses = 5000,
        requiredLevel = 1,
        notes = "100.000 jogadores!",
    },

    -- Holiday codes (auto-activated during events)
    HAPPYNEWYEAR = {
        code = "HAPPYNEWYEAR",
        rewards = { money = 20000, gems = 200, food = { id = "firework_cake", amount = 1 } },
        uses = 1,
        expiresAt = 1767225600, -- Jan 1, 2026
        maxGlobalUses = nil,
        requiredLevel = 1,
        notes = "Feliz Ano Novo!",
    },

    VALENTINES = {
        code = "VALENTINES",
        rewards = { money = 15000, gems = 150, pet = "lovebird_rare" },
        uses = 1,
        expiresAt = 1771670400, -- Feb 14, 2026
        maxGlobalUses = nil,
        requiredLevel = 1,
        notes = "Feliz Dia dos Namorados!",
    },

    HALLOWEEN2025 = {
        code = "SPOOKY",
        rewards = { money = 25000, gems = 250, food = { id = "candy_bag", amount = 5 }, cosmetic = "pumpkin_head" },
        uses = 1,
        expiresAt = 1778112000, -- Nov 5, 2025
        maxGlobalUses = nil,
        requiredLevel = 1,
        notes = "Feliz Halloween!",
    },

    MERRYCHRISTMAS = {
        code = "MERRYCHRISTMAS",
        rewards = { money = 50000, gems = 500, pet = "reindeer_epic", cosmetic = "santa_hat" },
        uses = 1,
        expiresAt = 1798761600, -- Dec 31, 2025
        maxGlobalUses = nil,
        requiredLevel = 1,
        notes = "Feliz Natal!",
    },
}

-- =============================================================================
-- ANNOUNCEMENTS
-- =============================================================================

export type Announcement = {
    id: string,
    title: string,
    message: string,
    type: "info" | "update" | "event" | "maintenance" | "celebration",
    priority: number, -- Higher = more urgent
    startTime: number,
    endTime: number?,
    actionButton: { text: string, action: string }?, -- e.g., { text = "Jogar Evento", action = "teleport_event" }
    imageAssetId: number?,
}

LiveOpsConfig.Announcements = {
    {
        id = "welcome",
        title = "Bem-vindo ao DON'T DROP THE FOOD!",
        message = "Equilibre pilhas de comida, colete pets, gerencie seu restaurante e chegue ao topo! Use o código WELCOME para recompensas iniciais.",
        type = "info",
        priority = 10,
        startTime = 0, -- Always show to new players
        actionButton = { text = "Resgatar Código", action = "open_codes" },
    },
    {
        id = "update_1_0",
        title = "Atualização 1.0 - Lançamento Oficial!",
        message = "O jogo está oficialmente lançado! Novos alimentos, pets, mutações e o sistema de restaurante tycoon. Confira as notas completas.",
        type = "update",
        priority = 100,
        startTime = 1764547200, -- Dec 1, 2025
        endTime = 1767139200, -- Dec 31, 2025
        actionButton = { text = "Ver Notas", action = "open_patch_notes" },
    },
}

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

function LiveOpsConfig.GetDailyReward(day: number): DailyReward?
    local normalizedDay = ((day - 1) % LiveOpsConfig.MaxStreak) + 1
    return LiveOpsConfig.DailyRewards[normalizedDay]
end

function LiveOpsConfig.GetWeeklyQuests(): { WeeklyQuest }
    return LiveOpsConfig.WeeklyQuests
end

function LiveOpsConfig.GetActiveEvents(currentTime: number?): { SeasonalEvent }
    currentTime = currentTime or os.time()
    local active: { SeasonalEvent } = {}
    local date = os.date("*t", currentTime)

    for _, event in ipairs(LiveOpsConfig.SeasonalEvents) do
        local startMonth, startDay = event.startDate.month, event.startDate.day
        local endMonth, endDay = event.endDate.month, event.endDate.day

        local isActive = false
        if startMonth < endMonth or (startMonth == endMonth and startDay <= endDay) then
            -- Same year range
            isActive = (date.month > startMonth or (date.month == startMonth and date.day >= startDay))
                and (date.month < endMonth or (date.month == endMonth and date.day <= endDay))
        else
            -- Cross-year range (e.g., Dec 26 - Jan 7)
            isActive = (date.month > startMonth or (date.month == startMonth and date.day >= startDay))
                or (date.month < endMonth or (date.month == endMonth and date.day <= endDay))
        end

        if isActive then
            table.insert(active, event)
        end
    end

    return active
end

function LiveOpsConfig.GetBattlePassConfig()
    return LiveOpsConfig.BattlePass
end

function LiveOpsConfig.GetRedeemCode(code: string): RedeemCode?
    return LiveOpsConfig.RedeemCodes[code:upper()]
end

function LiveOpsConfig.GetAllRedeemCodes(): { [string]: RedeemCode }
    return LiveOpsConfig.RedeemCodes
end

function LiveOpsConfig.GetAnnouncements(currentTime: number?): { Announcement }
    currentTime = currentTime or os.time()
    local active: { Announcement } = {}

    for _, ann in ipairs(LiveOpsConfig.Announcements) do
        if currentTime >= ann.startTime and (not ann.endTime or currentTime <= ann.endTime) then
            table.insert(active, ann)
        end
    end

    table.sort(active, function(a, b) return a.priority > b.priority end)
    return active
end

return LiveOpsConfig