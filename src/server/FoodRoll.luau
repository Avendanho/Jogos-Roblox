-- Sorteio das comidas. Módulo puro: recebe as definições e um gerador de números (Random ou
-- qualquer objeto com NextNumber/NextInteger), sem tocar em instâncias. Assim dá para simular.
--
-- 1. Sorteia um número; ele cai numa faixa (raridade) cuja largura é o peso dela.
-- 2. Sorteia o índice entre as comidas daquela faixa.
-- São dois sorteios separados: RollFood (nascimento) diz qual comida é; RollVariant (entrega na
-- base) diz o tier e o tamanho, cada um com as próprias faixas. Antes da entrega eles não existem.
-- Faixa sem comida ou com peso 0 nunca é sorteada.

export type Rng = {
	NextNumber: (self: any, min: number, max: number) -> number,
	NextInteger: (self: any, min: number, max: number) -> number,
}

export type FoodResult = { food: any, rarity: any }

export type VariantResult = { tier: any, size: any }

export type Pity = {
	seconds: number, -- tempo máximo sem nascer uma comida desta raridade ou acima
	minRarityOrder: number,
}

type Band = { definition: any, weight: number }

local FoodRoll = {}
FoodRoll.__index = FoodRoll

local function byOrderThenId(a, b)
	if (a.order or 0) ~= (b.order or 0) then
		return (a.order or 0) < (b.order or 0)
	end
	return a.id < b.id
end

local function sortedValues(map: { [string]: any }): { any }
	local list = {}
	for _, definition in map do
		table.insert(list, definition)
	end
	table.sort(list, byOrderThenId)
	return list
end

local function makeBands(definitions: { any }): { Band }
	local bands = {}
	for _, definition in definitions do
		local weight = definition.weight
		assert(type(weight) == "number" and weight >= 0 and weight == weight, `{definition.id}: peso inválido`)
		if weight > 0 then
			table.insert(bands, { definition = definition, weight = weight })
		end
	end
	return bands
end

-- Escolhe uma faixa: um número de 0 até a soma dos pesos; a faixa em que ele cai é a sorteada.
local function pick(bands: { Band }, rng: Rng): any
	local total = 0
	for _, band in bands do
		total += band.weight
	end
	assert(total > 0, "Nenhuma faixa para sortear")
	local roll = rng:NextNumber(0, total)
	for _, band in bands do
		roll -= band.weight
		if roll < 0 then
			return band.definition
		end
	end
	return bands[#bands].definition -- arredondamento no limite
end

-- definitions: { Rarities, Foods, Tiers, Sizes }, cada um como o Registry entrega (id → definição).
function FoodRoll.new(definitions: { [string]: { [string]: any } }, pity: Pity?)
	local self = setmetatable({}, FoodRoll)

	-- Comidas agrupadas por raridade, em ordem estável (o índice sorteado depende dela).
	self.foodsByRarity = {}
	for _, food in sortedValues(definitions.Foods) do
		local list = self.foodsByRarity[food.rarity]
		if not list then
			list = {}
			self.foodsByRarity[food.rarity] = list
		end
		table.insert(list, food)
	end

	local rarities = {}
	for _, rarity in sortedValues(definitions.Rarities) do
		if self.foodsByRarity[rarity.id] then
			table.insert(rarities, rarity)
		end
	end
	self.rarityBands = makeBands(rarities)
	self.tierBands = makeBands(sortedValues(definitions.Tiers))
	self.sizeBands = makeBands(sortedValues(definitions.Sizes))
	assert(#self.rarityBands > 0, "Nenhuma raridade com comida para sortear")

	-- Proteção contra azar: só raridades de ordem mínima, quando o tempo estoura.
	self.pity = pity
	if pity then
		self.pityBands = {}
		for _, band in self.rarityBands do
			if band.definition.order >= pity.minRarityOrder then
				table.insert(self.pityBands, band)
			end
		end
		if #self.pityBands == 0 then
			self.pity = nil
		end
	end
	self.lastGoodAt = nil :: number?
	return self
end

-- Sorteia a comida que nasce.
-- now (segundos) liga a proteção contra azar; sem now, o sorteio é puro (para simular).
function FoodRoll:RollFood(rng: Rng, now: number?): FoodResult
	local bands = self.rarityBands
	local pity = self.pity
	if pity and now then
		self.lastGoodAt = self.lastGoodAt or now
		if now - self.lastGoodAt >= pity.seconds then
			bands = self.pityBands
		end
	end

	local rarity = pick(bands, rng)
	local foods = self.foodsByRarity[rarity.id]
	local food = foods[rng:NextInteger(1, #foods)]

	if pity and now and rarity.order >= pity.minRarityOrder then
		self.lastGoodAt = now
	end
	return { food = food, rarity = rarity }
end

-- Sorteia o tier e o tamanho, na entrega na base. Não depende da comida.
function FoodRoll:RollVariant(rng: Rng): VariantResult
	return { tier = pick(self.tierBands, rng), size = pick(self.sizeBands, rng) }
end

-- Valor (dinheiro) de uma combinação: raridade × tier × tamanho, arredondado para cima.
-- Os números ficam nas definições (Content/Rarities, Tiers e Sizes).
function FoodRoll.Value(rarity: any, tier: any, size: any): number
	return math.ceil(rarity.baseValue * tier.valueMultiplier * size.valueMultiplier)
end

return FoodRoll
