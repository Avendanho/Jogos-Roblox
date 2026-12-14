--!strict
-- MonetizationConfig: Gamepass IDs, Developer Product IDs, Prices, Rewards

local Config = require(script.Parent.Config)
local MonetizationConfig = {}

-- =============================================================================
-- GAMEPASSES (Permanent unlocks)
-- =============================================================================

export type GamepassConfig = {
    id: number,
    name: string,
    description: string,
    price: number, -- Robux
    iconAssetId: number?,
    benefits: { string },
}

MonetizationConfig.Gamepasses = {
    AutoCollector = {
        id = 0, -- TODO: Replace with actual Gamepass ID
        name = "Coletor Automático",
        description = "Coleta alimentos automaticamente ao passar por eles",
        price = 400,
        iconAssetId = 0,
        benefits = { "Auto-pickup food", "No click required", "Works while moving" },
    },

    ExtraPetSlot = {
        id = 0,
        name = "Slot Extra de Pet",
        description = "Equipe um pet adicional (+1 slot de pet equipado)",
        price = 600,
        iconAssetId = 0,
        benefits = { "+1 Equipped Pet Slot", "Stack pet bonuses", "More synergy combos" },
    },

    StackVisualizer = {
        id = 0,
        name = "Visualizador de Pilha",
        description = "Veja a física da pilha em tempo real (trajetória, estabilidade, previsão de queda)",
        price = 300,
        iconAssetId = 0,
        benefits = { "Stability indicator", "Drop prediction", "Wobble visualization" },
    },

    MutationHunter = {
        id = 0,
        name = "Caçador de Mutações",
        description = "Aumenta a chance de mutação em +50% e destaca alimentos mutados no mundo",
        price = 800,
        iconAssetId = 0,
        benefits = { "+50% Mutation Chance", "Mutation highlight", "Rarity tracker" },
    },

    VIP = {
        id = 0,
        name = "VIP",
        description = "Acesso VIP: recompensas diárias dobradas, chat tag, cosmetics exclusivos, fila prioritária",
        price = 1500,
        iconAssetId = 0,
        benefits = {
            "2x Daily Rewards",
            "VIP Chat Tag",
            "Exclusive Cosmetics",
            "Priority Queue",
            "VIP-only Restaurant Skin",
            "Exclusive Pet: Golden Corgi",
        },
    },
}

-- =============================================================================
-- DEVELOPER PRODUCTS (Consumables)
-- =============================================================================

export type ProductConfig = {
    id: number,
    name: string,
    description: string,
    price: number, -- Robux
    iconAssetId: number?,
    reward: { [string]: any }, -- Dynamic reward data
    cooldown: number?, -- Seconds before repurchase (nil = no limit)
}

MonetizationConfig.Products = {
    -- Money Packs
    MoneySmall = {
        id = 0,
        name = "Pacote Pequeno de Moedas",
        description = "5.000 Moedas instantâneas",
        price = 80,
        iconAssetId = 0,
        reward = { money = 5000 },
        cooldown = nil,
    },

    MoneyMedium = {
        id = 0,
        name = "Pacote Médio de Moedas",
        description = "15.000 Moedas (+20% bônus)",
        price = 200,
        iconAssetId = 0,
        reward = { money = 18000 },
        cooldown = nil,
    },

    MoneyLarge = {
        id = 0,
        name = "Pacote Grande de Moedas",
        description = "50.000 Moedas (+50% bônus)",
        price = 500,
        iconAssetId = 0,
        reward = { money = 75000 },
        cooldown = nil,
    },

    MoneyMega = {
        id = 0,
        name = "Pacote Mega de Moedas",
        description = "200.000 Moedas (+100% bônus)",
        price = 1500,
        iconAssetId = 0,
        reward = { money = 400000 },
        cooldown = 86400, -- Once per day
    },

    -- Gem Packs
    GemsSmall = {
        id = 0,
        name = "Pacote Pequeno de Gemas",
        description = "100 Gemas",
        price = 100,
        iconAssetId = 0,
        reward = { gems = 100 },
        cooldown = nil,
    },

    GemsMedium = {
        id = 0,
        name = "Pacote Médio de Gemas",
        description = "350 Gemas (+15% bônus)",
        price = 300,
        iconAssetId = 0,
        reward = { gems = 400 },
        cooldown = nil,
    },

    GemsLarge = {
        id = 0,
        name = "Pacote Grande de Gemas",
        description = "1.000 Gemas (+40% bônus)",
        price = 800,
        iconAssetId = 0,
        reward = { gems = 1400 },
        cooldown = nil,
    },

    -- Boosts
    XPBoost1h = {
        id = 0,
        name = "Impulso de XP (1h)",
        description = "2x XP por 1 hora",
        price = 100,
        iconAssetId = 0,
        reward = { xpBoost = { multiplier = 2, duration = 3600 } },
        cooldown = nil,
    },

    XPBoost8h = {
        id = 0,
        name = "Impulso de XP (8h)",
        description = "2x XP por 8 horas",
        price = 400,
        iconAssetId = 0,
        reward = { xpBoost = { multiplier = 2, duration = 28800 } },
        cooldown = nil,
    },

    XPBoost24h = {
        id = 0,
        name = "Impulso de XP (24h)",
        description = "2x XP por 24 horas",
        price = 1000,
        iconAssetId = 0,
        reward = { xpBoost = { multiplier = 2, duration = 86400 } },
        cooldown = 86400,
    },

    LuckBoost1h = {
        id = 0,
        name = "Impulso de Sorte (1h)",
        description = "2x Chance de Mutação por 1 hora",
        price = 150,
        iconAssetId = 0,
        reward = { luckBoost = { multiplier = 2, duration = 3600 } },
        cooldown = nil,
    },

    LuckBoost8h = {
        id = 0,
        name = "Impulso de Sorte (8h)",
        description = "2x Chance de Mutação por 8 horas",
        price = 500,
        iconAssetId = 0,
        reward = { luckBoost = { multiplier = 2, duration = 28800 } },
        cooldown = nil,
    },

    LuckBoost24h = {
        id = 0,
        name = "Impulso de Sorte (24h)",
        description = "2x Chance de Mutação por 24 horas",
        price = 1200,
        iconAssetId = 0,
        reward = { luckBoost = { multiplier = 2, duration = 86400 } },
        cooldown = 86400,
    },

    -- Instant Unlocks
    InstantRestaurantUpgrade = {
        id = 0,
        name = "Upgrade Instantâneo de Restaurante",
        description = "Upgrade seu restaurante para o próximo tier instantaneamente (requisitos de nível ainda aplicam)",
        price = 800,
        iconAssetId = 0,
        reward = { instantRestaurantUpgrade = true },
        cooldown = 86400, -- Once per day
    },

    PetEvolutionToken = {
        id = 0,
        name = "Token de Evolução de Pet",
        description = "Evolua instantaneamente um pet para o próximo estágio (sem requisitos de nível/itens)",
        price = 600,
        iconAssetId = 0,
        reward = { petEvolutionToken = 1 },
        cooldown = nil,
    },

    -- Bundles
    StarterBundle = {
        id = 0,
        name = "Pacote Iniciante",
        description = "10.000 Moedas + 50 Gemas + Impulso XP 2h + Pet Comum Aleatório",
        price = 250,
        iconAssetId = 0,
        reward = {
            money = 10000,
            gems = 50,
            xpBoost = { multiplier = 2, duration = 7200 },
            randomCommonPet = true,
        },
        cooldown = 604800, -- Once per week
    },

    ProBundle = {
        id = 0,
        name = "Pacote Profissional",
        description = "50.000 Moedas + 300 Gemas + Impulso Sorte 4h + Token Evolução + Pet Incomum",
        price = 1200,
        iconAssetId = 0,
        reward = {
            money = 50000,
            gems = 300,
            luckBoost = { multiplier = 2, duration = 14400 },
            petEvolutionToken = 1,
            randomUncommonPet = true,
        },
        cooldown = 604800,
    },
}

-- =============================================================================
-- SHOP CATEGORIES & LAYOUT
-- =============================================================================

export type ShopCategory = {
    id: string,
    name: string,
    icon: string,
    order: number,
    products: { string }, -- Product IDs
    gamepasses: { string }?, -- Gamepass IDs
}

MonetizationConfig.ShopCategories = {
    {
        id = "featured",
        name = "Destaque",
        icon = "rbxassetid://0",
        order = 1,
        products = { "StarterBundle", "ProBundle" },
        gamepasses = { "VIP" },
    },
    {
        id = "currency",
        name = "Moedas & Gemas",
        icon = "rbxassetid://0",
        order = 2,
        products = { "MoneySmall", "MoneyMedium", "MoneyLarge", "MoneyMega", "GemsSmall", "GemsMedium", "GemsLarge" },
    },
    {
        id = "boosts",
        name = "Impulsos",
        icon = "rbxassetid://0",
        order = 3,
        products = { "XPBoost1h", "XPBoost8h", "XPBoost24h", "LuckBoost1h", "LuckBoost8h", "LuckBoost24h" },
    },
    {
        id = "unlocks",
        name = "Desbloqueios",
        icon = "rbxassetid://0",
        order = 4,
        products = { "InstantRestaurantUpgrade", "PetEvolutionToken" },
        gamepasses = { "AutoCollector", "ExtraPetSlot", "StackVisualizer", "MutationHunter" },
    },
}

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

function MonetizationConfig.GetGamepassConfig(gamepassId: string): GamepassConfig?
    return MonetizationConfig.Gamepasses[gamepassId]
end

function MonetizationConfig.GetProductConfig(productId: string): ProductConfig?
    return MonetizationConfig.Products[productId]
end

function MonetizationConfig.GetAllGamepasses(): { [string]: GamepassConfig }
    return MonetizationConfig.Gamepasses
end

function MonetizationConfig.GetAllProducts(): { [string]: ProductConfig }
    return MonetizationConfig.Products
end

function MonetizationConfig.GetShopCategories(): { ShopCategory }
    return MonetizationConfig.ShopCategories
end

function MonetizationConfig.GetCategories(): { { [string]: any } }
    local result: { { [string]: any } } = {
        { id = "featured", name = "Destaques", icon = "⭐" },
    }
    if MonetizationConfig.ShopCategories then
        for _, cat in ipairs(MonetizationConfig.ShopCategories) do
            table.insert(result, {
                id = cat.id,
                name = cat.name,
                icon = cat.icon or "🛒",
            })
        end
    end
    return result
end

function MonetizationConfig.GetGamepasses(): { { [string]: any } }
    local list: { { [string]: any } } = {}
    for key, gp in pairs(MonetizationConfig.Gamepasses) do
        table.insert(list, {
            id = key,
            name = gp.name,
            description = gp.description,
            price = gp.price,
            image = "",
            category = "gamepasses",
            gamepassId = gp.id,
            featured = key == "VIP" or key == "AutoCollector",
        })
    end
    return list
end

function MonetizationConfig.GetDeveloperProducts(): { { [string]: any } }
    local list: { { [string]: any } } = {}
    for key, prod in pairs(MonetizationConfig.Products) do
        if not prod.reward or not prod.reward.money then
            table.insert(list, {
                id = key,
                name = prod.name,
                description = prod.description,
                price = prod.price,
                image = "",
                category = "boosts",
                productId = prod.id,
                featured = false,
            })
        end
    end
    return list
end

function MonetizationConfig.GetCurrencyPacks(): { { [string]: any } }
    local list: { { [string]: any } } = {}
    for key, prod in pairs(MonetizationConfig.Products) do
        if prod.reward and prod.reward.money then
            table.insert(list, {
                id = key,
                name = prod.name,
                description = prod.description,
                price = prod.price,
                image = "",
                currencyType = "Coins",
                amount = prod.reward.money,
                bonus = 0,
            })
        end
    end
    return list
end

function MonetizationConfig.GetCosmetics(): { { [string]: any } }
    return {}
end

function MonetizationConfig.GetProductByRobloxId(robloxId: number): (string?, ProductConfig?)
    for id, config in pairs(MonetizationConfig.Products) do
        if config.id == robloxId then
            return id, config
        end
    end
    return nil
end

function MonetizationConfig.GetGamepassByRobloxId(robloxId: number): (string?, GamepassConfig?)
    for id, config in pairs(MonetizationConfig.Gamepasses) do
        if config.id == robloxId then
            return id, config
        end
    end
    return nil
end

-- Validate configuration (run on startup)
function MonetizationConfig.Validate(): { string }
    local errors: { string } = {}

    -- Check for duplicate IDs
    local gamepassIds = {}
    for name, config in pairs(MonetizationConfig.Gamepasses) do
        if config.id > 0 then
            if gamepassIds[config.id] then
                table.insert(errors, string.format("Duplicate Gamepass ID %d: %s and %s", config.id, gamepassIds[config.id], name))
            else
                gamepassIds[config.id] = name
            end
        end
    end

    local productIds = {}
    for name, config in pairs(MonetizationConfig.Products) do
        if config.id > 0 then
            if productIds[config.id] then
                table.insert(errors, string.format("Duplicate Product ID %d: %s and %s", config.id, productIds[config.id], name))
            else
                productIds[config.id] = name
            end
        end
    end

    -- Check for placeholder IDs (0)
    for name, config in pairs(MonetizationConfig.Gamepasses) do
        if config.id == 0 then
            table.insert(errors, string.format("Gamepass %s has placeholder ID (0)", name))
        end
    end

    for name, config in pairs(MonetizationConfig.Products) do
        if config.id == 0 then
            table.insert(errors, string.format("Product %s has placeholder ID (0)", name))
        end
    end

    return errors
end

return MonetizationConfig