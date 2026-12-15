--!strict
-- Pure shared Pet metadata helpers for client UI (keeps server PetSystem isolated in ServerScriptService)

local PetHelpers = {}

local EVOLUTION_STAGES = {
	{ tier = 1, suffix = "Baby", image = "rbxassetid://0" },
	{ tier = 2, suffix = "Adult", image = "rbxassetid://0" },
	{ tier = 3, suffix = "Mega", image = "rbxassetid://0" },
	{ tier = 4, suffix = "Mythic", image = "rbxassetid://0" },
}

function PetHelpers.GetEvolutionPath(archetype: string?, _currentTier: number?): { { tier: number, name: string, image: string } }
	local base = archetype or "Pet"
	local path = {}
	for _, stage in ipairs(EVOLUTION_STAGES) do
		table.insert(path, {
			tier = stage.tier,
			name = stage.suffix .. " " .. base,
			image = stage.image,
		})
	end
	return path
end

function PetHelpers.GetEvolutionRequirements(_archetype: string?, nextTier: number?): { { label: string, current: number, required: number, icon: string } }?
	local tier = nextTier or 2
	if tier > #EVOLUTION_STAGES then
		return nil
	end
	local reqLevel = (tier - 1) * 10
	local reqCost = 500 * math.pow(4, tier - 2)
	return {
		{ label = "Level", current = 1, required = reqLevel, icon = "LV" },
		{ label = "Money", current = 0, required = math.floor(reqCost), icon = "$" },
	}
end

function PetHelpers.GetPetSkills(archetype: string?, _tier: number?): { { id: string, name: string, description: string, unlockLevel: number, icon: string } }
	local arch = archetype or "Quadruped"
	return {
		{
			id = "carry_boost",
			name = "Strong Back",
			description = "+2 carry capacity while equipped (" .. arch .. ")",
			unlockLevel = 1,
			icon = "+",
		},
		{
			id = "steady_aura",
			name = "Steady Aura",
			description = "-15% stack wobble while carrying foods",
			unlockLevel = 5,
			icon = "S",
		},
		{
			id = "lucky_find",
			name = "Lucky Nose",
			description = "+10% mutation chance on food pickups",
			unlockLevel = 10,
			icon = "*",
		},
	}
end

return PetHelpers
