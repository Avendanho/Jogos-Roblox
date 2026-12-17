-- Mostra os atributos atuais do jogador (nome e valor) e monta a seção deles no painel debug.
-- Só lê o que o StatService publica no Player; nunca mostra quanto algo exige.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Stats)
local Registry = require(shared.Registry)
local TextStyle = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("TextStyle"))
local DebugController = require(script.Parent.DebugController)

local StatController = {}

local player = Players.LocalPlayer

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

local function valueText(statId: string): string
	local value = player:GetAttribute(Config.attributePrefix .. statId)
	return if type(value) == "number" then tostring(value) else "-"
end

-- Atualiza o texto sempre que o servidor mudar o total.
local function bind(statId: string, update: () -> ())
	update()
	player:GetAttributeChangedSignal(Config.attributePrefix .. statId):Connect(update)
end

local function buildHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StatsHud"
	gui.ResetOnSpawn = false -- não some no respawn

	local frame = Instance.new("Frame")
	frame.Name = "List"
	frame.AnchorPoint = Vector2.new(0, 0.5)
	frame.Position = UDim2.new(0, 16, 0.5, 0)
	frame.Size = UDim2.fromOffset(240, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.BackgroundTransparency = 1
	frame.Active = false
	frame.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = frame

	for _, definition in sortedStats() do
		local label = TextStyle.Label(definition.id, "", 24)
		label.LayoutOrder = definition.order
		label.Size = UDim2.new(1, 0, 0, 30)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = frame
		bind(definition.id, function()
			label.Text = `{definition.name}: {valueText(definition.id)}`
		end)
	end

	gui.Parent = player:WaitForChild("PlayerGui")
end

local function buildDebugSection(container: Frame, send: (string, ...any) -> ())
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = container

	for _, definition in sortedStats() do
		local row = Instance.new("Frame")
		row.Name = definition.id
		row.LayoutOrder = definition.order
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, 28)
		row.Parent = container
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
		rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		rowLayout.Padding = UDim.new(0, 4)
		rowLayout.Parent = row

		local name = TextStyle.Label("Name", definition.name, 16)
		name.Size = UDim2.fromOffset(100, 28)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.LayoutOrder = 1
		name.Parent = row

		local value = TextStyle.Label("Value", "", 16)
		value.Size = UDim2.fromOffset(44, 28)
		value.LayoutOrder = 2
		value.Parent = row
		bind(definition.id, function()
			value.Text = valueText(definition.id)
		end)

		for index, step in Config.debugSteps do
			local text = if step > 0 then `+{step}` else tostring(step)
			local button = DebugController.Button(`Step{text}`, text, 40, function()
				send("stats.add", definition.id, step)
			end)
			button.LayoutOrder = 2 + index
			button.Parent = row
		end

		local reset = DebugController.Button("Reset", "Reset", 60, function()
			send("stats.reset", definition.id)
		end)
		reset.LayoutOrder = 100
		reset.Parent = row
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
