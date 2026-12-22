-- Atributos de cada jogador (força, velocidade...). O servidor é a autoridade.
-- Quantidade: o total acumulado, guardado por origem (base, treino, pontos, Robux, debug).
-- Nível: sai da quantidade (shared/StatLevels). Valor real: sai do nível; é o que vale no jogo.
-- Só a quantidade vai ao cliente, como atributo de instância no Player ("Stat_" .. id).
-- Outros sistemas usam as funções e os sinais daqui; nunca o estado interno.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Stats)
local Registry = require(shared.Registry)
local StatLevels = require(shared.StatLevels)
local DebugService = require(script.Parent.DebugService)

local StatService = {}

local changedEvent = Instance.new("BindableEvent")
-- (player, statId, quantidade): a quantidade mudou.
StatService.Changed = changedEvent.Event
local leveledUpEvent = Instance.new("BindableEvent")
-- (player, statId, nívelNovo, nívelAnterior): subiu de nível. Dispara uma vez mesmo se pular vários.
StatService.LeveledUp = leveledUpEvent.Event

local values: { [Player]: { [string]: { [string]: number } } } = {}
-- Última quantidade e último nível publicados.
local published: { [Player]: { [string]: { amount: number, level: number } } } = {}
local effects: { [string]: { Apply: (character: Model, real: number) -> () } } = {}

local function assertSource(source: string)
	assert(table.find(Config.sources, source), `Origem de atributo desconhecida: {source}`)
end

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function getSources(player: Player, statId: string): { [string]: number }
	Registry.Get("Stats", statId) -- falha se o id não existir
	local playerValues = values[player]
	if not playerValues then
		playerValues = {}
		values[player] = playerValues
	end
	local sources = playerValues[statId]
	if not sources then
		sources = { base = Config.start }
		playerValues[statId] = sources
	end
	return sources
end

local function sum(sources: { [string]: number }): number
	local total = 0
	for _, value in sources do
		total += value
	end
	return total
end

local function applyEffect(player: Player, statId: string)
	local effect = effects[statId]
	local character = player.Character
	if effect and character then
		effect.Apply(character, StatService.GetReal(player, statId))
	end
end

-- Publica a quantidade para o cliente e avisa quem escuta. O efeito só muda junto com o nível.
local function refresh(player: Player, statId: string)
	local playerPublished = published[player]
	if not playerPublished then
		playerPublished = {}
		published[player] = playerPublished
	end
	local previous = playerPublished[statId]
	local amount = StatService.GetAmount(player, statId)
	if previous and previous.amount == amount then
		return
	end
	local level = StatLevels.FromAmount(amount).level
	playerPublished[statId] = { amount = amount, level = level }
	player:SetAttribute(Config.attributePrefix .. statId, amount)

	if not previous or previous.level ~= level then
		applyEffect(player, statId)
	end
	changedEvent:Fire(player, statId, amount)
	if previous and level > previous.level then
		leveledUpEvent:Fire(player, statId, level, previous.level)
	end
end

-- Leitura -----------------------------------------------------------------------

-- Quantidade total acumulada (o número que o jogador vê).
function StatService.GetAmount(player: Player, statId: string): number
	return StatLevels.ClampAmount(sum(getSources(player, statId)))
end

-- Parte da quantidade que veio de uma origem.
function StatService.GetSource(player: Player, statId: string, source: string): number
	assertSource(source)
	return getSources(player, statId)[source] or 0
end

function StatService.GetLevel(player: Player, statId: string): number
	return StatLevels.FromAmount(StatService.GetAmount(player, statId)).level
end

-- Valor que vale no jogo (studs/s, força para levantar). Nunca mostrar ao jogador.
function StatService.GetReal(player: Player, statId: string): number
	return StatLevels.RealValue(Registry.Get("Stats", statId), StatService.GetLevel(player, statId))
end

-- Escrita -----------------------------------------------------------------------

-- Define a parte de uma origem, arredondada para inteiro. O total nunca fica abaixo de 0.
function StatService.SetAmount(player: Player, statId: string, source: string, value: number)
	assertSource(source)
	assert(isFiniteNumber(value), `Quantidade de atributo inválida: {value}`)
	local sources = getSources(player, statId)
	local others = sum(sources) - (sources[source] or 0)
	value = math.clamp(math.round(value), -others, Config.safetyMaxAmount - others)
	sources[source] = if value ~= 0 then value else nil
	refresh(player, statId)
end

-- Soma (ou tira, se negativo) quantidade de uma origem. Ex.: treino, ponto de nível, compra.
function StatService.AddAmount(player: Player, statId: string, source: string, amount: number)
	assert(isFiniteNumber(amount), `Ajuste de atributo inválido: {amount}`)
	StatService.SetAmount(player, statId, source, StatService.GetSource(player, statId, source) + amount)
end

-- Volta o atributo à quantidade inicial, apagando todas as origens.
function StatService.Reset(player: Player, statId: string)
	local sources = getSources(player, statId)
	table.clear(sources)
	sources.base = Config.start
	refresh(player, statId)
end

-- Jogadores ----------------------------------------------------------------------

local function onCharacterAdded(player: Player, character: Model)
	if character:WaitForChild("Humanoid", 10) and character.Parent then
		for statId in effects do
			applyEffect(player, statId)
		end
	end
end

local function onPlayerAdded(player: Player)
	for statId in Registry.GetAll("Stats") do
		refresh(player, statId)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

-- Debug --------------------------------------------------------------------------
-- Os argumentos vêm do cliente: tudo é conferido antes de usar.

local function isStatId(value: any): boolean
	return type(value) == "string" and #value <= 64 and Registry.GetAll("Stats")[value] ~= nil
end

-- Só os passos que o painel oferece, para mais ou para menos.
local function isStep(value: any, steps: { number }): boolean
	return type(value) == "number" and table.find(steps, math.abs(value)) ~= nil
end

local function registerDebugActions()
	DebugService.RegisterAction("stats.add", function(player, statId, amount)
		if isStatId(statId) and isStep(amount, Config.debugSteps) then
			StatService.AddAmount(player, statId, "debug", amount)
		end
	end)
	-- Vai para o começo de outro nível (barra zerada).
	DebugService.RegisterAction("stats.addLevels", function(player, statId, levels)
		if isStatId(statId) and isStep(levels, Config.debugLevelSteps) then
			local target = StatLevels.TotalForLevel(StatService.GetLevel(player, statId) + levels)
			StatService.AddAmount(player, statId, "debug", target - StatService.GetAmount(player, statId))
		end
	end)
	DebugService.RegisterAction("stats.reset", function(player, statId)
		if isStatId(statId) then
			StatService.Reset(player, statId)
		end
	end)
end

function StatService.Init()
	local folder = script.Parent.Parent:WaitForChild("StatEffects")
	for statId, definition in Registry.GetAll("Stats") do
		if definition.effect ~= nil then
			local module = folder:FindFirstChild(definition.effect)
			assert(module and module:IsA("ModuleScript"), `Stats/{statId}: efeito "{definition.effect}" não existe`)
			local effect = (require :: any)(module)
			assert(type(effect.Apply) == "function", `Efeito "{definition.effect}" sem função Apply`)
			effects[statId] = effect
		end
	end
	registerDebugActions()
end

function StatService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		values[player] = nil
		published[player] = nil
	end)
end

return StatService
