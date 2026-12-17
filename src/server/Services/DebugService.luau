-- Modo debug: só para desenvolvimento. O comando do chat abre o painel no cliente e cada
-- clique chega como uma ação. A permissão é conferida aqui em toda requisição.
-- Cada sistema registra as próprias ações com DebugService.RegisterAction.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Debug)
local Net = require(shared.Net)
local Access = require(script.Parent.Parent.Config.DebugAccess)

local DebugService = {}

-- Cada ação recebe o jogador e os argumentos crus do cliente: ela mesma valida tipos e valores.
local actions: { [string]: (player: Player, ...any) -> () } = {}
local recent: { [Player]: { windowStart: number, count: number } } = {}

function DebugService.IsAllowed(player: Player): boolean
	if Access.allowInStudio and RunService:IsStudio() then
		return true
	end
	return table.find(Access.userIds, player.UserId) ~= nil
end

function DebugService.RegisterAction(name: string, handler: (player: Player, ...any) -> ())
	assert(not actions[name], `Ação de debug repetida: {name}`)
	actions[name] = handler
end

local function withinRate(player: Player): boolean
	local now = os.clock()
	local entry = recent[player]
	if not entry or now - entry.windowStart >= 1 then
		recent[player] = { windowStart = now, count = 1 }
		return true
	end
	entry.count += 1
	return entry.count <= Config.maxActionsPerSecond
end

local function onAction(player: Player, name: any, ...: any)
	if not DebugService.IsAllowed(player) or not withinRate(player) then
		return
	end
	if type(name) ~= "string" or #name > Config.maxActionNameLength then
		return
	end
	local handler = actions[name]
	if not handler then
		return
	end
	local ok, err = pcall(handler, player, ...)
	if not ok then
		warn(`Ação de debug "{name}" falhou: {err}`)
	end
end

local function onCommand(source: TextSource)
	local player = Players:GetPlayerByUserId(source.UserId)
	if player and DebugService.IsAllowed(player) then
		Net.Event("DebugToggle"):FireClient(player)
	end
end

function DebugService.Start()
	Net.Event("DebugAction").OnServerEvent:Connect(onAction)

	local command = Instance.new("TextChatCommand")
	command.Name = "DebugCommand"
	command.PrimaryAlias = Config.command
	command.AutocompleteVisible = false -- não aparece nas sugestões de quem não sabe dele
	command.Triggered:Connect(onCommand)
	command.Parent = TextChatService

	Players.PlayerRemoving:Connect(function(player)
		recent[player] = nil
	end)
end

return DebugService
