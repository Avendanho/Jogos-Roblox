--!strict
-- Pure shared Restaurant metadata helpers for client UI (keeps server RestaurantTycoon in ServerScriptService)

local RestaurantHelpers = {}

local TIERS = {
	[1] = { tier = 1, name = "Stall", slots = 6, layout = "2x3", cost = 0, incomeMult = 1.0 },
	[2] = { tier = 2, name = "Food Truck", slots = 8, layout = "2x4", cost = 1000, incomeMult = 1.25 },
	[3] = { tier = 3, name = "Diner", slots = 10, layout = "2x5", cost = 5000, incomeMult = 1.6 },
	[4] = { tier = 4, name = "Restaurant", slots = 12, layout = "3x4", cost = 25000, incomeMult = 2.1 },
	[5] = { tier = 5, name = "Bistro", slots = 16, layout = "4x4", cost = 100000, incomeMult = 3.0 },
	[6] = { tier = 6, name = "Skyscraper", slots = 20, layout = "4x5", cost = 500000, incomeMult = 5.0 },
}

local UPGRADES = {
	{
		id = "faster_service",
		name = "Express Kitchen",
		description = "+20% passive income generation speed",
		cost = 500,
		minTier = 1,
		icon = "$",
	},
	{
		id = "tip_jar",
		name = "Golden Tip Jar",
		description = "+15% bonus tips on every food delivery",
		cost = 1500,
		minTier = 2,
		icon = "*",
	},
	{
		id = "vip_decor",
		name = "VIP Decor",
		description = "+35% multiplier on rare & mythic displayed foods",
		cost = 8000,
		minTier = 3,
		icon = "+",
	},
	{
		id = "offline_vault",
		name = "Auto Vault",
		description = "Extends offline earnings cap to 6 hours",
		cost = 30000,
		minTier = 4,
		icon = "V",
	},
}

function RestaurantHelpers.GetTierData(tier: number): { tier: number, name: string, slots: number, layout: string, cost: number, incomeMult: number }
	local clamped = math.clamp(math.floor(tier or 1), 1, #TIERS)
	return TIERS[clamped]
end

function RestaurantHelpers.GetAvailableUpgrades(currentTier: number): { { id: string, name: string, description: string, cost: number, minTier: number, icon: string } }
	local result = {}
	for _, upg in ipairs(UPGRADES) do
		if currentTier >= upg.minTier then
			table.insert(result, upg)
		end
	end
	return result
end

function RestaurantHelpers.IsUpgradeUnlocked(upgradeId: string, restaurantData: { [string]: any }?): boolean
	local tier = if restaurantData and type(restaurantData.tier) == "number" then restaurantData.tier else 1
	for _, upg in ipairs(UPGRADES) do
		if upg.id == upgradeId then
			return tier >= upg.minTier
		end
	end
	return false
end

return RestaurantHelpers
