--!strict
-- AnalyticsConfig: Event definitions, parameter schemas, funnel tracking

local AnalyticsConfig = {}

-- =============================================================================
-- EVENT NAMES (Consistent naming convention: category_action)
-- =============================================================================

AnalyticsConfig.Events = {
    -- Player Lifecycle
    player_join = "player_join",
    player_leave = "player_leave",
    player_first_join = "player_first_join",
    player_return = "player_return", -- After 7+ days

    -- Progression
    level_up = "level_up",
    rebirth = "rebirth",
    stat_allocated = "stat_allocated",
    xp_gained = "xp_gained",

    -- Economy
    money_earned = "money_earned",
    money_spent = "money_spent",
    gems_earned = "gems_earned",
    gems_spent = "gems_spent",
    food_sold = "food_sold",
    food_bought = "food_bought",
    food_eaten = "food_eaten",
    food_picked_up = "food_picked_up",
    food_dropped = "food_dropped",
    food_mutated = "food_mutated",

    -- Inventory
    inventory_opened = "inventory_opened",
    item_sold = "item_sold",
    item_used = "item_used",

    -- Stack Physics
    stack_item_added = "stack_item_added",
    stack_item_removed = "stack_item_removed",
    stack_wobble = "stack_wobble",
    stack_near_drop = "stack_near_drop",
    stack_drop = "stack_drop",
    stack_recovery = "stack_recovery",
    stack_max_height = "stack_max_height",

    -- Restaurant
    restaurant_upgraded = "restaurant_upgraded",
    restaurant_slot_assigned = "restaurant_slot_assigned",
    restaurant_slot_upgraded = "restaurant_slot_upgraded",
    restaurant_income_collected = "restaurant_income_collected",
    restaurant_offline_income = "restaurant_offline_income",

    -- Pets
    pet_equipped = "pet_equipped",
    pet_unequipped = "pet_unequipped",
    pet_fed = "pet_fed",
    pet_leveled_up = "pet_leveled_up",
    pet_evolved = "pet_evolved",
    pet_skill_activated = "pet_skill_activated",
    pet_obtained = "pet_obtained",
    pet_synergy_triggered = "pet_synergy_triggered",

    -- Trading
    trade_initiated = "trade_initiated",
    trade_accepted = "trade_accepted",
    trade_completed = "trade_completed",
    trade_cancelled = "trade_cancelled",
    gift_sent = "gift_sent",
    gift_received = "gift_received",

    -- Hazards
    hazard_encountered = "hazard_encountered",
    hazard_damaged = "hazard_damaged",
    hazard_avoided = "hazard_avoided",
    hazard_stack_destabilized = "hazard_stack_destabilized",

    -- Monetization
    gamepass_purchased = "gamepass_purchased",
    gamepass_owned = "gamepass_owned",
    product_purchased = "product_purchased",
    product_consumed = "product_consumed",
    shop_opened = "shop_opened",
    shop_category_viewed = "shop_category_viewed",
    purchase_failed = "purchase_failed",
    purchase_restored = "purchase_restored",

    -- LiveOps
    daily_reward_claimed = "daily_reward_claimed",
    daily_streak_broken = "daily_streak_broken",
    weekly_quest_started = "weekly_quest_started",
    weekly_quest_completed = "weekly_quest_completed",
    event_quest_started = "event_quest_started",
    event_quest_completed = "event_quest_completed",
    event_shop_purchase = "event_shop_purchase",
    battle_pass_tier_claimed = "battle_pass_tier_claimed",
    battle_pass_premium_purchased = "battle_pass_premium_purchased",
    code_redeemed = "code_redeemed",
    code_failed = "code_failed",

    -- UI/UX
    ui_opened = "ui_opened",
    ui_closed = "ui_closed",
    button_clicked = "button_clicked",
    tab_switched = "tab_switched",
    setting_changed = "setting_changed",
    tutorial_step = "tutorial_step",
    tutorial_completed = "tutorial_completed",
    tutorial_skipped = "tutorial_skipped",

    -- Social
    friend_added = "friend_added",
    friend_joined = "friend_joined",
    party_created = "party_created",
    party_joined = "party_joined",
    leaderboard_viewed = "leaderboard_viewed",

    -- Performance/Technical
    client_error = "client_error",
    server_error = "server_error",
    datastore_error = "datastore_error",
    remote_invocation_failed = "remote_invocation_failed",
    asset_load_failed = "asset_load_failed",
    fps_drop = "fps_drop",
    memory_warning = "memory_warning",
    network_latency_high = "network_latency_high",

    -- Session
    session_start = "session_start",
    session_end = "session_end",
    session_length = "session_length",
    afk_start = "afk_start",
    afk_end = "afk_end",
}

-- =============================================================================
-- EVENT PARAMETER SCHEMAS (for validation & documentation)
-- =============================================================================

export type EventSchema = {
    required: { string },
    optional: { string },
    types: { [string]: string }, -- parameter -> type
}

AnalyticsConfig.Schemas = {
    player_join = {
        required = { "userId", "username", "level", "rebirths", "playtime" },
        optional = { "platform", "deviceType", "locale", "referralSource" },
        types = { userId = "number", username = "string", level = "number", rebirths = "number", playtime = "number" },
    },

    player_leave = {
        required = { "userId", "sessionLength", "moneyEarned", "moneySpent", "levelGained" },
        optional = { "leaveReason" },
        types = { userId = "number", sessionLength = "number", moneyEarned = "number", moneySpent = "number", levelGained = "number" },
    },

    level_up = {
        required = { "userId", "oldLevel", "newLevel", "xpGained", "statPointsGained" },
        optional = { "source" }, -- "food", "quest", "boost", "rebirth_bonus"
        types = { userId = "number", oldLevel = "number", newLevel = "number", xpGained = "number", statPointsGained = "number" },
    },

    rebirth = {
        required = { "userId", "rebirthNumber", "levelAtRebirth", "totalPlaytime", "statsKept" },
        optional = { "moneyBefore", "moneyAfter" },
        types = { userId = "number", rebirthNumber = "number", levelAtRebirth = "number", totalPlaytime = "number", statsKept = "table" },
    },

    money_earned = {
        required = { "userId", "amount", "source", "newBalance" },
        optional = { "foodId", "mutation", "restaurantTier" },
        types = { userId = "number", amount = "number", source = "string", newBalance = "number" },
    },

    money_spent = {
        required = { "userId", "amount", "category", "itemId", "newBalance" },
        optional = { "wasDiscounted", "originalPrice" },
        types = { userId = "number", amount = "number", category = "string", itemId = "string", newBalance = "number" },
    },

    food_sold = {
        required = { "userId", "foodId", "tier", "mutation", "sellPrice", "quantity" },
        optional = { "petBonus", "restaurantBonus" },
        types = { userId = "number", foodId = "string", tier = "string", mutation = "string", sellPrice = "number", quantity = "number" },
    },

    food_mutated = {
        required = { "userId", "baseFoodId", "mutation", "tier", "chance", "luckBonus" },
        optional = { "petBonus", "gamepassBonus" },
        types = { userId = "number", baseFoodId = "string", mutation = "string", tier = "number", chance = "number", luckBonus = "number" },
    },

    stack_drop = {
        required = { "userId", "stackHeight", "droppedItemIndex", "totalItems", "cause" },
        optional = { "wobbleIntensity", "recoveryAttempted", "recoverySuccess" },
        types = { userId = "number", stackHeight = "number", droppedItemIndex = "number", totalItems = "number", cause = "string" },
    },

    stack_recovery = {
        required = { "userId", "stackHeight", "recoveryType", "success" },
        optional = { "inputLatency", "difficulty" },
        types = { userId = "number", stackHeight = "number", recoveryType = "string", success = "boolean" },
    },

    restaurant_upgraded = {
        required = { "userId", "oldTier", "newTier", "cost", "newSlots", "newIncomeRate" },
        optional = { "upgradesPurchased" },
        types = { userId = "number", oldTier = "number", newTier = "number", cost = "number", newSlots = "number", newIncomeRate = "number" },
    },

    restaurant_income_collected = {
        required = { "userId", "amount", "tier", "activeSlots", "offlineTime" },
        optional = { "petBonus", "upgradeBonus" },
        types = { userId = "number", amount = "number", tier = "number", activeSlots = "number", offlineTime = "number" },
    },

    pet_equipped = {
        required = { "userId", "petInstanceId", "petTemplateId", "archetype", "rarity", "level" },
        optional = { "previousPet", "synergyActive" },
        types = { userId = "number", petInstanceId = "string", petTemplateId = "string", archetype = "string", rarity = "string", level = "number" },
    },

    pet_evolved = {
        required = { "userId", "petInstanceId", "oldStage", "newStage", "cost", "newStats" },
        optional = { "usedToken" },
        types = { userId = "number", petInstanceId = "string", oldStage = "number", newStage = "number", cost = "table", newStats = "table" },
    },

    trade_completed = {
        required = { "initiatorId", "targetId", "initiatorItems", "targetItems", "initiatorMoney", "targetMoney" },
        optional = { "duration" },
        types = { initiatorId = "number", targetId = "number", initiatorItems = "table", targetItems = "table", initiatorMoney = "number", targetMoney = "number" },
    },

    gamepass_purchased = {
        required = { "userId", "gamepassId", "price", "currency" },
        optional = { "wasOnSale", "originalPrice" },
        types = { userId = "number", gamepassId = "string", price = "number", currency = "string" },
    },

    product_purchased = {
        required = { "userId", "productId", "price", "currency", "receiptId" },
        optional = { "wasOnSale", "originalPrice" },
        types = { userId = "number", productId = "string", price = "number", currency = "string", receiptId = "string" },
    },

    daily_reward_claimed = {
        required = { "userId", "day", "rewardType", "rewardId", "amount", "isPremium", "streak" },
        optional = { "vipActive" },
        types = { userId = "number", day = "number", rewardType = "string", rewardId = "string", amount = "number", isPremium = "boolean", streak = "number" },
    },

    weekly_quest_completed = {
        required = { "userId", "questId", "rewards" },
        optional = { "timeToComplete" },
        types = { userId = "number", questId = "string", rewards = "table" },
    },

    code_redeemed = {
        required = { "userId", "code", "rewards" },
        optional = { "source" },
        types = { userId = "number", code = "string", rewards = "table" },
    },

    ui_opened = {
        required = { "userId", "uiName" },
        optional = { "entryPoint", "previousUI" },
        types = { userId = "number", uiName = "string" },
    },

    tutorial_step = {
        required = { "userId", "stepId", "stepName", "completed" },
        optional = { "timeSpent", "attempts" },
        types = { userId = "number", stepId = "string", stepName = "string", completed = "boolean" },
    },

    client_error = {
        required = { "userId", "errorMessage", "stackTrace", "scriptName" },
        optional = { "context", "severity" },
        types = { userId = "number", errorMessage = "string", stackTrace = "string", scriptName = "string" },
    },

    fps_drop = {
        required = { "userId", "fps", "avgFps", "duration" },
        optional = { "scene", "particleCount", "partCount" },
        types = { userId = "number", fps = "number", avgFps = "number", duration = "number" },
    },
}

-- =============================================================================
-- FUNNEL DEFINITIONS
-- =============================================================================

export type FunnelStep = {
    event: string,
    filters: { [string]: any }?,
    timeWindow: number?, -- Seconds to complete this step after previous
}

export type Funnel = {
    id: string,
    name: string,
    steps: { FunnelStep },
    completionWindow: number, -- Total seconds to complete funnel
}

AnalyticsConfig.Funnels = {
    {
        id = "first_time_user_experience",
        name = "First Time User Experience (FTUE)",
        completionWindow = 3600, -- 1 hour
        steps = {
            { event = "player_first_join" },
            { event = "tutorial_step", filters = { stepId = "welcome" }, timeWindow = 60 },
            { event = "tutorial_step", filters = { stepId = "movement" }, timeWindow = 120 },
            { event = "tutorial_step", filters = { stepId = "pickup_food" }, timeWindow = 180 },
            { event = "tutorial_step", filters = { stepId = "stack_physics" }, timeWindow = 240 },
            { event = "tutorial_step", filters = { stepId = "sell_food" }, timeWindow = 300 },
            { event = "tutorial_step", filters = { stepId = "equip_pet" }, timeWindow = 360 },
            { event = "tutorial_step", filters = { stepId = "visit_restaurant" }, timeWindow = 420 },
            { event = "tutorial_completed" },
        },
    },
    {
        id = "first_purchase",
        name = "First Purchase Funnel",
        completionWindow = 604800, -- 7 days
        steps = {
            { event = "player_first_join" },
            { event = "shop_opened" },
            { event = "product_purchased", timeWindow = 86400 },
        },
    },
    {
        id = "first_rebirth",
        name = "First Rebirth Funnel",
        completionWindow = 2592000, -- 30 days
        steps = {
            { event = "player_first_join" },
            { event = "level_up", filters = { newLevel = 10 } },
            { event = "level_up", filters = { newLevel = 25 } },
            { event = "level_up", filters = { newLevel = 50 } },
            { event = "rebirth", filters = { rebirthNumber = 1 } },
        },
    },
    {
        id = "restaurant_progression",
        name = "Restaurant Progression Funnel",
        completionWindow = 2592000,
        steps = {
            { event = "restaurant_upgraded", filters = { newTier = 2 } },
            { event = "restaurant_upgraded", filters = { newTier = 3 } },
            { event = "restaurant_upgraded", filters = { newTier = 4 } },
            { event = "restaurant_upgraded", filters = { newTier = 5 } },
            { event = "restaurant_upgraded", filters = { newTier = 6 } },
        },
    },
    {
        id = "pet_collection",
        name = "Pet Collection Funnel",
        completionWindow = 2592000,
        steps = {
            { event = "pet_obtained", filters = { rarity = "common" } },
            { event = "pet_obtained", filters = { rarity = "uncommon" } },
            { event = "pet_obtained", filters = { rarity = "rare" } },
            { event = "pet_obtained", filters = { rarity = "epic" } },
            { event = "pet_obtained", filters = { rarity = "legendary" } },
            { event = "pet_obtained", filters = { rarity = "mythic" } },
        },
    },
    {
        id = "mutation_mastery",
        name = "Mutation Mastery Funnel",
        completionWindow = 2592000,
        steps = {
            { event = "food_mutated", filters = { mutation = "Dourada" } },
            { event = "food_mutated", filters = { mutation = "Diamante" } },
            { event = "food_mutated", filters = { mutation = "Arcoiris" } },
            { event = "food_mutated", filters = { mutation = "Radioativa" } },
        },
    },
}

-- =============================================================================
-- RETENTION COHORTS
-- =============================================================================

AnalyticsConfig.RetentionCohorts = {
    { name = "Day 1", days = 1 },
    { name = "Day 3", days = 3 },
    { name = "Day 7", days = 7 },
    { name = "Day 14", days = 14 },
    { name = "Day 30", days = 30 },
    { name = "Day 60", days = 60 },
    { name = "Day 90", days = 90 },
}

-- =============================================================================
-- ECONOMY TRACKING
-- =============================================================================

AnalyticsConfig.EconomySources = {
    -- Money sources (positive)
    food_sell = "food_sell",
    restaurant_income = "restaurant_income",
    quest_reward = "quest_reward",
    daily_reward = "daily_reward",
    code_redeem = "code_redeem",
    event_reward = "event_reward",
    battle_pass = "battle_pass",
    trade_received = "trade_received",
    gift_received = "gift_received",
    admin_grant = "admin_grant",

    -- Money sinks (negative)
    shop_purchase = "shop_purchase",
    restaurant_upgrade = "restaurant_upgrade",
    slot_upgrade = "slot_upgrade",
    pet_feed = "pet_feed",
    pet_evolve = "pet_evolve",
    stat_allocate = "stat_allocate",
    trade_given = "trade_given",
    gift_sent = "gift_sent",
    tax = "tax",
}

AnalyticsConfig.GemSources = {
    -- Gem sources
    quest_reward = "quest_reward",
    daily_reward = "daily_reward",
    code_redeem = "code_redeem",
    event_reward = "event_reward",
    battle_pass = "battle_pass",
    level_up = "level_up",
    rebirth = "rebirth",
    admin_grant = "admin_grant",
    purchase = "purchase", -- Robux -> Gems

    -- Gem sinks
    shop_purchase = "shop_purchase",
    pet_reroll = "pet_reroll",
    cosmetic_purchase = "cosmetic_purchase",
    boost_purchase = "boost_purchase",
}

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

function AnalyticsConfig.GetEventName(eventKey: string): string
    return AnalyticsConfig.Events[eventKey] or eventKey
end

function AnalyticsConfig.GetSchema(eventName: string): EventSchema?
    return AnalyticsConfig.Schemas[eventName]
end

function AnalyticsConfig.GetAllFunnels(): { Funnel }
    return AnalyticsConfig.Funnels
end

function AnalyticsConfig.GetFunnel(funnelId: string): Funnel?
    for _, funnel in ipairs(AnalyticsConfig.Funnels) do
        if funnel.id == funnelId then
            return funnel
        end
    end
    return nil
end

function AnalyticsConfig.ValidateEvent(eventName: string, parameters: { [string]: any }): (boolean, { string }?)
    local schema = AnalyticsConfig.Schemas[eventName]
    if not schema then
        return true, nil -- No schema = allow
    end

    local errors: { string } = {}

    -- Check required parameters
    for _, req in ipairs(schema.required) do
        if parameters[req] == nil then
            table.insert(errors, "Missing required parameter: " .. req)
        elseif schema.types[req] and type(parameters[req]) ~= schema.types[req] then
            table.insert(errors, string.format("Type mismatch for %s: expected %s, got %s", req, schema.types[req], type(parameters[req])))
        end
    end

    -- Check optional parameters types
    for opt, expectedType in pairs(schema.types) do
        if parameters[opt] ~= nil and type(parameters[opt]) ~= expectedType then
            table.insert(errors, string.format("Type mismatch for optional %s: expected %s, got %s", opt, expectedType, type(parameters[opt])))
        end
    end

    if #errors > 0 then
        return false, errors
    end
    return true, nil
end

return AnalyticsConfig