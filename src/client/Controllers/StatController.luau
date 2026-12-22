-- Mostra os atributos do jogador (nível, quantidade e barra), avisa quando um nível sobe e monta
-- a seção deles no painel debug. Só lê a quantidade que o StatService publica no Player.
-- Nunca mostra o valor real nem quanto algo exige.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Stats)
local Registry = require(shared.Registry)
local StatLevels = require(shared.StatLevels)
local UI = script.Parent.Parent:WaitForChild("UI")
local TextStyle = require(UI:WaitForChild("TextStyle"))
local NumberText = require(UI:WaitForChild("NumberText"))
local StatCard = require(UI:WaitForChild("StatCard"))
local DebugController = require(script.Parent.DebugController)

local StatController = {}

local player = Players.LocalPlayer
local noticeLabel: TextLabel
local noticeToken = 0

local function sortedStats(): { any }
	local list = {}
	for _, definition in Registry.GetAll("Stats") do
		table.insert(list, definition)
	end
	table.sort(list, function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		end
		return a.id < b.id
	end)
	return list
end

-- Chama update(quantidade, nível e barra) agora e sempre que o servidor mudar a quantidade.
local function bind(statId: string, update: (amount: number, state: StatLevels.Progress) -> ())
	local attribute = Config.attributePrefix .. statId
	local function refresh()
		local amount = player:GetAttribute(attribute)
		if type(amount) == "number" then
			update(amount, StatLevels.FromAmount(amount))
		end
	end
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
	refresh()
end

local function showLevelUp(definition: any, level: number)
	noticeToken += 1
	local token = noticeToken
	noticeLabel.Text = `{definition.name} subiu para o nível {NumberText.Thousands(level)}!`
	noticeLabel.TextColor3 = definition.color
	noticeLabel.Visible = true
	task.delay(Config.levelUpNoticeSeconds, function()
		if noticeToken == token then
			noticeLabel.Visible = false
		end
	end)
end

local function buildHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StatsHud"
	gui.ResetOnSpawn = false -- não some no respawn

	-- Acima do contador da pilha (StackHud); atributos novos crescem para cima.
	local frame = Instance.new("Frame")
	frame.Name = "List"
	frame.AnchorPoint = Vector2.new(0, 1)
	frame.Position = UDim2.new(0, 16, 0.5, 38)
	frame.Size = UDim2.fromOffset(210, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.BackgroundTransparency = 1
	frame.Active = false
	frame.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 5)
	layout.Parent = frame

	noticeLabel = TextStyle.Label("LevelUp", "", 28)
	noticeLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	noticeLabel.Position = UDim2.fromScale(0.5, 0.18)
	noticeLabel.Size = UDim2.new(0.9, 0, 0, 40)
	noticeLabel.TextWrapped = true
	noticeLabel.Visible = false
	noticeLabel.Parent = gui

	for _, definition in sortedStats() do
		local card, updateCard = StatCard.new(definition)
		card.Parent = frame
		local lastLevel: number? = nil -- a primeira leitura não é uma subida de nível
		bind(definition.id, function(amount, state)
			updateCard(amount, state)
			if lastLevel and state.level > lastLevel then
				showLevelUp(definition, state.level)
			end
			lastLevel = state.level
		end)
	end

	gui.Parent = player:WaitForChild("PlayerGui")
end

local function debugRow(name: string, order: number, parent: Instance): Frame
	local row = Instance.new("Frame")
	row.Name = name
	row.LayoutOrder = order
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 28)
	row.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.Parent = row
	return row
end

local function buildDebugSection(container: Frame, send: (string, ...any) -> ())
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = container

	-- Cada atributo ocupa quatro linhas: situação, níveis, + quantidade e − quantidade.
	for index, definition in sortedStats() do
		local first = index * 10

		local info = TextStyle.Label(`{definition.id}Info`, definition.name, 16)
		info.LayoutOrder = first
		info.Size = UDim2.new(1, 0, 0, 24)
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.TextColor3 = definition.color
		info.Parent = container
		bind(definition.id, function(amount, state)
			info.Text = `{definition.name}: nível {NumberText.Thousands(state.level)} ({NumberText.Thousands(amount)})`
		end)

		local levels = debugRow(`{definition.id}Levels`, first + 1, container)
		for signIndex, sign in { -1, 1 } do
			for stepIndex, step in Config.debugLevelSteps do
				local text = `{if sign > 0 then "+" else "-"}{step} nv`
				local button = DebugController.Button(`Level{text}`, text, 70, function()
					send("stats.addLevels", definition.id, sign * step)
				end)
				-- −10, −1, +1, +10
				button.LayoutOrder = signIndex * 100 + sign * stepIndex
				button.Parent = levels
			end
		end
		local reset = DebugController.Button("Reset", "Reset", 70, function()
			send("stats.reset", definition.id)
		end)
		reset.LayoutOrder = 1000
		reset.Parent = levels

		for signIndex, sign in { 1, -1 } do
			local amounts = debugRow(`{definition.id}Amounts{signIndex}`, first + 1 + signIndex, container)
			for stepIndex, step in Config.debugSteps do
				local text = `{if sign > 0 then "+" else "-"}{NumberText.Short(step)}`
				local button = DebugController.Button(`Step{text}`, text, 60, function()
					send("stats.add", definition.id, sign * step)
				end)
				button.LayoutOrder = stepIndex
				button.Parent = amounts
			end
		end
	end
end

function StatController.Start()
	buildHud()
	DebugController.AddSection({
		id = "Stats",
		title = "Atributos",
		order = 1,
		build = buildDebugSection,
	})
end

return StatController
