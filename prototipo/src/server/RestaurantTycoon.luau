--!strict
-- RestaurantTycoon: 6-tier restaurant progression with slots, income, upgrades

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.shared.Config.Config)
local ProfileStoreCore = require(script.Parent.ProfileStoreCore)
local RemoteGateway = require(script.Parent.RemoteGateway)

local RestaurantTycoon = {}

export type RestaurantTierConfig = {
    tier: number,
    name: string,
    baseSlots: number,
    maxSlots: number,
    baseIncome: number,
    incomePerSlot: number,
    upgradeCost: number,
    unlockRequirements: { level: number?, rebirths: number?, money: number? },
}

-- Restaurant tier definitions (matching Config)
local TIER_CONFIGS: { [number]: RestaurantTierConfig } = {
    [1] = { tier = 1, name = "Barraquinha", baseSlots = 6, maxSlots = 6, baseIncome = 10, incomePerSlot = 2, upgradeCost = 500, unlockRequirements = {} },
    [2] = { tier = 2, name = "Food Truck", baseSlots = 8, maxSlots = 10, baseIncome = 25, incomePerSlot = 3, upgradeCost = 2000, unlockRequirements = { level = 5 } },
    [3] = { tier = 3, name = "Restaurante Familiar", baseSlots = 10, maxSlots = 12, baseIncome = 50, incomePerSlot = 5, upgradeCost = 10000, unlockRequirements = { level = 15 } },
    [4] = { tier = 4, name = "Franquia", baseSlots = 12, maxSlots = 14, baseIncome = 120, incomePerSlot = 8, upgradeCost = 50000, unlockRequirements = { level = 30 } },
    [5] = { tier = 5, name = "Palácio Gastronômico", baseSlots = 14, maxSlots = 16, baseIncome = 300, incomePerSlot = 12, upgradeCost = 200000, unlockRequirements = { level = 50, rebirths = 1 } },
    [6] = { tier = 6, name = "Arranha-céu Gourmet", baseSlots = 16, maxSlots = 16, baseIncome = 1000, incomePerSlot = 20, upgradeCost = 0, unlockRequirements = { level = 75, rebirths = 3 } },
}

-- Slot configuration
local SLOT_PREP_TIMES: { [string]: number } = {
    ["hamburger"] = 30,
    ["pizza"] = 45,
    ["sushi"] = 60,
    ["taco"] = 20,
    ["salad"] = 15,
    ["icecream"] = 10,
    ["cake"] = 120,
    ["steak"] = 90,
}

local SLOT_BASE_PRICES: { [string]: number } = {
    ["hamburger"] = 15,
    ["pizza"] = 25,
    ["sushi"] = 35,
    ["taco"] = 12,
    ["salad"] = 10,
    ["icecream"] = 8,
    ["cake"] = 50,
    ["steak"] = 40,
}

-- Active restaurant data per player
local activeRestaurants: { [number]: RestaurantTycoon.RestaurantData } = {}

export type RestaurantData = ProfileStoreCore.RestaurantData

-- =============================================================================
-- INCOME CALCULATION
-- =============================================================================

function RestaurantTycoon.CalculateIncomeRate(restaurant: RestaurantData): number
    local tierConfig = TIER_CONFIGS[restaurant.tier]
    if not tierConfig then return 0 end

    local activeSlots = 0
    for _, slot in pairs(restaurant.slots) do
        if slot.isActive and slot.foodId and slot.quantity > 0 then
            activeSlots += 1
        end
    end

    -- Base income + per-slot income * active slots
    local rate = tierConfig.baseIncome + (tierConfig.incomePerSlot * activeSlots)

    -- Apply upgrades
    for _, upgradeId in ipairs(restaurant.upgrades) do
        local upgrade = Config.RestaurantUpgrades[upgradeId]
        if upgrade and upgrade.incomeMultiplier then
            rate = rate * upgrade.incomeMultiplier
        end
    end

    -- Pet bonus
    local profile = ProfileStoreCore.GetProfile(restaurant.ownerId)
    if profile and profile.equippedPet then
        local pet = profile.pets[profile.equippedPet]
        if pet and pet.stats.carryBonus > 0 then
            rate = rate * (1 + pet.stats.carryBonus * 0.05) -- 5% per carry bonus point
        end
    end

    return math.floor(rate)
end

function RestaurantTycoon.CalculateOfflineIncome(restaurant: RestaurantData, elapsedSeconds: number): number
    local rate = RestaurantTycoon.CalculateIncomeRate(restaurant)
    -- Offline income at 50% efficiency, capped at 8 hours
    local cappedSeconds = math.min(elapsedSeconds, 8 * 3600)
    return math.floor(rate * (cappedSeconds / 60) * 0.5)
end

-- =============================================================================
-- RESTAURANT OPERATIONS
-- =============================================================================

function RestaurantTycoon.InitializeRestaurant(profile: ProfileStoreCore.PlayerProfile): RestaurantData
    local restaurant = profile.restaurant

    -- Calculate offline income
    local now = os.time()
    local elapsed = now - restaurant.lastIncomeCollection
    if elapsed > 60 then -- Only if more than 1 minute passed
        local offlineIncome = RestaurantTycoon.CalculateOfflineIncome(restaurant, elapsed)
        restaurant.offlineIncome += offlineIncome
    end
    restaurant.lastIncomeCollection = now

    -- Initialize slots if empty
    if next(restaurant.slots) == nil then
        local tierConfig = TIER_CONFIGS[restaurant.tier]
        for i = 1, tierConfig.baseSlots do
            restaurant.slots[i] = {
                foodId = nil,
                quantity = 0,
                price = 0,
                prepTimeRemaining = 0,
                isActive = false,
            }
        end
    end

    activeRestaurants[profile.userId] = restaurant
    return restaurant
end

function RestaurantTycoon.GetRestaurantData(player: Player): RestaurantData?
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return nil end

    if not activeRestaurants[player.UserId] then
        RestaurantTycoon.InitializeRestaurant(profile)
    end

    local restaurant = activeRestaurants[player.UserId]
    restaurant.incomeRate = RestaurantTycoon.CalculateIncomeRate(restaurant)

    return restaurant
end

function RestaurantTycoon.CanAffordUpgrade(player: Player, targetTier: number): (boolean, string?)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false, "No profile" end

    local currentTier = profile.restaurant.tier
    if targetTier <= currentTier then
        return false, "Already at or above this tier"
    end

    if targetTier > 6 then
        return false, "Max tier reached"
    end

    -- Check requirements
    local tierConfig = TIER_CONFIGS[targetTier]
    if not tierConfig then return false, "Invalid tier" end

    local req = tierConfig.unlockRequirements
    if req.level and profile.level < req.level then
        return false, string.format("Requires level %d", req.level)
    end
    if req.rebirths and profile.rebirths < req.rebirths then
        return false, string.format("Requires %d rebirth(s)", req.rebirths)
    end
    if req.money and profile.money < req.money then
        return false, string.format("Requires $%d", req.money)
    end

    -- Check upgrade cost
    if tierConfig.upgradeCost > 0 and profile.money < tierConfig.upgradeCost then
        return false, string.format("Upgrade costs $%d", tierConfig.upgradeCost)
    end

    return true, nil
end

function RestaurantTycoon.UpgradeRestaurant(player: Player, targetTier: number): (boolean, string?)
    local canAfford, err = RestaurantTycoon.CanAffordUpgrade(player, targetTier)
    if not canAfford then return false, err end

    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false, "No profile" end

    local tierConfig = TIER_CONFIGS[targetTier]

    -- Deduct cost
    if tierConfig.upgradeCost > 0 then
        profile.money -= tierConfig.upgradeCost
    end

    -- Apply upgrade
    profile.restaurant.tier = targetTier

    -- Add new slots
    local prevTierConfig = TIER_CONFIGS[targetTier - 1]
    local oldMaxSlots = if prevTierConfig then prevTierConfig.maxSlots else 0
    local newMaxSlots = tierConfig.maxSlots
    for i = oldMaxSlots + 1, newMaxSlots do
        profile.restaurant.slots[i] = {
            foodId = nil,
            quantity = 0,
            price = 0,
            prepTimeRemaining = 0,
            isActive = false,
        }
    end

    -- Recalculate income
    profile.restaurant.incomeRate = RestaurantTycoon.CalculateIncomeRate(profile.restaurant)

    -- Update active
    activeRestaurants[player.UserId] = profile.restaurant

    return true, nil
end

function RestaurantTycoon.PlaceFoodInSlot(player: Player, slotIndex: number, foodId: string, quantity: number): (boolean, string?)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false, "No profile" end

    -- Check inventory
    local invCount = profile.foodInventory[foodId] or 0
    if invCount < quantity then
        return false, "Not enough food in inventory"
    end

    -- Check slot
    local slot = profile.restaurant.slots[slotIndex]
    if not slot then
        return false, "Invalid slot"
    end

    if slot.isActive and slot.foodId ~= foodId then
        return false, "Slot occupied by different food"
    end

    -- Deduct from inventory
    profile.foodInventory[foodId] = invCount - quantity
    if profile.foodInventory[foodId] == 0 then
        profile.foodInventory[foodId] = nil
    end

    -- Update slot
    slot.foodId = foodId
    slot.quantity += quantity
    slot.price = SLOT_BASE_PRICES[foodId] or 10
    slot.prepTimeRemaining = SLOT_PREP_TIMES[foodId] or 30
    slot.isActive = true

    -- Recalculate income
    profile.restaurant.incomeRate = RestaurantTycoon.CalculateIncomeRate(profile.restaurant)

    return true, nil
end

function RestaurantTycoon.CollectIncome(player: Player): (boolean, number?)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false, 0 end

    local total = profile.restaurant.offlineIncome
    profile.restaurant.offlineIncome = 0
    profile.restaurant.lastIncomeCollection = os.time()

    if total > 0 then
        profile.money += total
        profile.restaurant.totalEarned += total
    end

    return true, total
end

function RestaurantTycoon.PurchaseUpgrade(player: Player, upgradeId: string): (boolean, string?)
    local profile = ProfileStoreCore.GetProfile(player.UserId)
    if not profile then return false, "No profile" end

    if table.find(profile.restaurant.upgrades, upgradeId) then
        return false, "Already purchased"
    end

    local upgrade = Config.RestaurantUpgrades[upgradeId]
    if not upgrade then return false, "Invalid upgrade" end

    -- Check requirements
    if upgrade.requiredTier and profile.restaurant.tier < upgrade.requiredTier then
        return false, string.format("Requires tier %d", upgrade.requiredTier)
    end

    if profile.money < upgrade.cost then
        return false, string.format("Costs $%d", upgrade.cost)
    end

    -- Purchase
    profile.money -= upgrade.cost
    table.insert(profile.restaurant.upgrades, upgradeId)

    -- Recalculate income
    profile.restaurant.incomeRate = RestaurantTycoon.CalculateIncomeRate(profile.restaurant)

    return true, nil
end

-- =============================================================================
-- INCOME TICK (Server-side, runs every minute)
-- =============================================================================

local INCOME_TICK_INTERVAL = 60 -- seconds

task.spawn(function()
    while true do
        task.wait(INCOME_TICK_INTERVAL)

        for userId, restaurant in pairs(activeRestaurants) do
            local profile = ProfileStoreCore.GetProfile(userId)
            if not profile then continue end

            -- Generate income
            local rate = RestaurantTycoon.CalculateIncomeRate(restaurant)
            local income = math.floor(rate) -- per minute

            if income > 0 then
                profile.money += income
                restaurant.totalEarned += income
            end

            -- Update slot prep times
            for _, slot in pairs(restaurant.slots) do
                if slot.isActive and slot.prepTimeRemaining > 0 then
                    slot.prepTimeRemaining = math.max(0, slot.prepTimeRemaining - INCOME_TICK_INTERVAL)
                    if slot.prepTimeRemaining == 0 and slot.quantity > 0 then
                        -- Food ready to serve (auto-restock logic could go here)
                    end
                end
            end
        end
    end
end)

-- =============================================================================
-- REMOTE HANDLERS
-- =============================================================================

RemoteGateway.OnServerEvent("UpgradeRestaurant", function(player: Player, targetTier: number)
    local success, err = RestaurantTycoon.UpgradeRestaurant(player, targetTier)
    if success then
        RemoteGateway.FireClient("RestaurantUpgraded", player, targetTier)
    else
        RemoteGateway.FireClient("RestaurantError", player, err or "Unknown error")
    end
end)

RemoteGateway.OnServerEvent("PlaceFoodInSlot", function(player: Player, slotIndex: number, foodId: string, quantity: number)
    local success, err = RestaurantTycoon.PlaceFoodInSlot(player, slotIndex, foodId, quantity)
    if success then
        RemoteGateway.FireClient("SlotUpdated", player, slotIndex)
    else
        RemoteGateway.FireClient("RestaurantError", player, err or "Unknown error")
    end
end)

RemoteGateway.OnServerEvent("CollectIncome", function(player: Player)
    local success, amount = RestaurantTycoon.CollectIncome(player)
    if success then
        RemoteGateway.FireClient("IncomeCollected", player, amount or 0)
    else
        RemoteGateway.FireClient("RestaurantError", player, "Failed to collect")
    end
end)

RemoteGateway.OnServerEvent("BuyUpgrade", function(player: Player, upgradeId: string)
    local success, err = RestaurantTycoon.PurchaseUpgrade(player, upgradeId)
    if success then
        RemoteGateway.FireClient("UpgradePurchased", player, upgradeId)
    else
        RemoteGateway.FireClient("RestaurantError", player, err or "Unknown error")
    end
end)

RemoteGateway.OnServerInvoke("GetRestaurantData", function(player: Player)
    return RestaurantTycoon.GetRestaurantData(player)
end)

-- Cleanup on player leave
Players.PlayerRemoving:Connect(function(player)
    activeRestaurants[player.UserId] = nil
end)

RestaurantTycoon.TIER_CONFIGS = TIER_CONFIGS

return RestaurantTycoon