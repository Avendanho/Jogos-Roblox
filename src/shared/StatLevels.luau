-- Conta dos níveis de atributo. Módulo puro: recebe números e devolve números.
-- A quantidade é o total acumulado; o nível, a barra e o valor real saem dela.
-- Não há nível máximo: as somas são calculadas sob demanda e guardadas em marcos,
-- para uma quantidade enorme não refazer a conta desde o nível 1.

local Config = require(script.Parent.Config.Stats)

export type Progress = {
	level: number,
	progress: number, -- quantidade já juntada dentro do nível (começa em 0)
	cost: number, -- quantidade que o nível inteiro exige
}

local StatLevels = {}

local MAX = Config.safetyMaxAmount
local STRIDE = 128 -- níveis entre um marco e outro

-- milestones[i] = quantidade total para chegar ao nível (i - 1) * STRIDE + 1.
local milestones: { number } = { 0 }

-- Quantidade para sair do nível `level`.
function StatLevels.Cost(level: number): number
	return math.floor(Config.levelCost.coefficient * level ^ Config.levelCost.exponent + 0.5)
end

-- Calcula o próximo marco. false = já passou do valor de segurança.
local function extend(): boolean
	local count = #milestones
	local total = milestones[count]
	if total >= MAX then
		return false
	end
	local first = (count - 1) * STRIDE + 1
	for level = first, first + STRIDE - 1 do
		total += StatLevels.Cost(level)
	end
	milestones[count + 1] = total
	return true
end

-- Inteiro entre 0 e o valor de segurança.
function StatLevels.ClampAmount(amount: number): number
	if amount ~= amount then
		return 0
	end
	return math.floor(math.clamp(amount, 0, MAX))
end

-- Quantidade total necessária para chegar ao começo de `level`.
function StatLevels.TotalForLevel(level: number): number
	assert(level == level, "Nível inválido")
	level = math.max(math.floor(level), 1)
	local index = math.floor((level - 1) / STRIDE) + 1
	while #milestones < index do
		if not extend() then
			return MAX
		end
	end
	local total = milestones[index]
	for current = (index - 1) * STRIDE + 1, level - 1 do
		total += StatLevels.Cost(current)
	end
	return math.min(total, MAX)
end

-- Nível e barra de quem tem `amount` no total.
function StatLevels.FromAmount(amount: number): Progress
	amount = StatLevels.ClampAmount(amount)
	while milestones[#milestones] <= amount do
		if not extend() then
			break
		end
	end

	-- Último marco que a quantidade alcança (busca binária).
	local low, high = 1, #milestones
	while low < high do
		local middle = math.ceil((low + high) / 2)
		if milestones[middle] <= amount then
			low = middle
		else
			high = middle - 1
		end
	end

	local level = (low - 1) * STRIDE + 1
	local progress = amount - milestones[low]
	local cost = StatLevels.Cost(level)
	while progress >= cost do
		progress -= cost
		level += 1
		cost = StatLevels.Cost(level)
	end
	return { level = level, progress = progress, cost = cost }
end

-- Valor que vale no jogo (nunca mostrado ao jogador). definition: um atributo de Content/Stats.
function StatLevels.RealValue(definition: any, level: number): number
	return definition.real.base + definition.real.perLevel * (level - 1)
end

return StatLevels
