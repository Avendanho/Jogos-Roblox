-- Atributos de cada jogador (força, velocidade...). O servidor é a autoridade.
-- O valor é guardado por origem (base, treino, pontos, Robux, debug) e o total é a soma.
-- O total vai ao cliente como atributo de instância no Player ("Stat_" .. id).
-- Outros sistemas usam Get, Add, Set e o sinal Changed; nunca o estado interno.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Stats)
local Registry = require(shared.Registry)
local DebugService = require(script.Parent.DebugService)

local StatService = {}

local changedEvent = Instance.new("BindableEvent")
-- Dispara com (player, statId, total) sempre que o total de um atributo muda.
StatService.Changed = changedEvent.Event

local values: { [Player]: { [string]: { [string]: number } } } = {}
local lastTotals: { [Player]: { [string]: number } } = {}
local effects: { [string]: { Apply: (character: Model, total: number) -> () } } = {}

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

local function rawTotal(sources: { [string]: number }): number
	local total = 0
	for _, value in sources do
		total += value
	end
	return total
end

local function applyEffect(player: Player, statId: string, total: number)
	local effect = effects[statId]
	local character = player.Character
	if effect and character then
		effect.Apply(character, total)
	end
end

-- Publica o total para o cliente, avisa quem escuta e aplica o efeito no personagem.
local function refresh(player: Player, statId: string)
	local total = StatService.Get(player, statId)
	player:SetAttribute(Config.attributePrefix .. statId, total)

	local totals = lastTotals[player]
	if not totals then
		totals = {}
		lastTotals[player] = totals
	end
	local previous = totals[statId]
	totals[statId] = total
	applyEffect(player, statId, total)
	if previous ~= total then
		changedEvent:Fire(player, statId, total)
	end
end

function StatService.Get(player: Player, statId: string): number
	local total = rawTotal(getSources(player, statId))
	return math.clamp(total, Config.minimum, Config.maximum)
end

function StatService.GetSource(player: Player, statId: string, source: string): number
	assertSource(source)
	return getSources(player, statId)[source] or 0
end

-- Define a parte de uma origem. Ajusta o valor para o total ficar entre o mínimo e o máximo.
function StatService.Set(player: Player, statId: string, source: string, value: number)
	assertSource(source)
	assert(isFiniteNumber(value), `Valor de atributo inválido: {value}`)
	local sources = getSources(player, statId)
	local others = rawTotal(sources) - (sources[source] or 0)
	value = math.clamp(value, Config.minimum - others, Config.maximum - others)
	sources[source] = if value ~= 0 then value else nil
	refresh(player, statId)
end

function StatService.Add(player: Player, statId: string, source: string, amount: number)
	assert(isFiniteNumber(amount), `Ajuste de atributo inválido: {amount}`)
	StatService.Set(player, statId, source, StatService.GetSource(player, statId, source) + amount)
end

local function applyAllEffects(player: Player)
	for statId in effects do
		applyEffect(player, statId, StatService.Get(player, statId))
	end
end

local function onCharacterAdded(player: Player, character: Model)
	if character:WaitForChild("Humanoid", 10) and character.Parent then
		applyAllEffects(player)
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

-- Ações do painel debug. Os argumentos vêm do cliente: tudo é conferido antes de usar.
local function isStatId(value: any): boolean
	return type(value) == "string" and #value <= 64 and Registry.GetAll("Stats")[value] ~= nil
end

local function isDebugAmount(value: any): boolean
	return isFiniteNumber(value) and math.abs(value) <= Config.debugMaxStep and value == math.floor(value)
end

local function registerDebugActions()
	DebugService.RegisterAction("stats.add", function(player, statId, amount)
		if isStatId(statId) and isDebugAmount(amount) then
			StatService.Add(player, statId, "debug", amount)
		end
	end)
	-- Zera só o ajuste do debug; as outras origens continuam.
	DebugService.RegisterAction("stats.reset", function(player, statId)
		if isStatId(statId) then
			StatService.Set(player, statId, "debug", 0)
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
		lastTotals[player] = nil
	end)
end

return StatService
