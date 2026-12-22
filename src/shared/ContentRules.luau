-- Regras que vão além do tipo de cada campo, conferidas pelo Registry no carregamento.
-- Cada categoria tem uma função (definition, loaded), que dá erro se a definição estiver errada.
-- loaded: todas as categorias já carregadas, com as referências conferidas.

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local ContentRules: { [string]: (definition: any, loaded: { [string]: { [string]: any } }) -> () } = {}

function ContentRules.Stats(stat)
	for _, field in { "base", "perLevel" } do
		assert(isFinite(stat.real[field]), `campo "real.{field}" deveria ser um número`)
	end
end

function ContentRules.Rarities(rarity)
	assert(
		rarity.minStrength >= 1 and rarity.minStrength <= rarity.maxStrength,
		`faixa de força inválida ({rarity.minStrength} a {rarity.maxStrength})`
	)
end

function ContentRules.Foods(food, loaded)
	assert(isFinite(food.speed) and food.speed > 0, `velocidade inválida ({food.speed})`)
	assert(isFinite(food.scale) and food.scale > 0, `escala inválida ({food.scale})`)
	local rarity = loaded.Rarities[food.rarity]
	assert(
		food.strength >= rarity.minStrength and food.strength <= rarity.maxStrength,
		`força {food.strength} fora da faixa da raridade {rarity.name} ({rarity.minStrength} a {rarity.maxStrength})`
	)
end

return ContentRules
