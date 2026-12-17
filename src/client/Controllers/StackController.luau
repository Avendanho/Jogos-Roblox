-- Mostra quantos itens o jogador carrega, os avisos curtos da pilha e a seção dela no painel debug.
-- Só lê o que o StackService publica no Player; quem decide tudo é o servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Stack)
local Net = require(shared.Net)
local TextStyle = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("TextStyle"))
local DebugController = require(script.Parent.DebugController)

local StackController = {}

local player = Players.LocalPlayer
local noticeLabel: TextLabel
local noticeToken = 0

local function number(attribute: string): string
	local value = player:GetAttribute(attribute)
	return if type(value) == "number" then tostring(value) else "-"
end

local function bind(attributes: { string }, update: () -> ())
	update()
	for _, attribute in attributes do
		player:GetAttributeChangedSignal(attribute):Connect(update)
	end
end

local function buildHud()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StackHud"
	gui.ResetOnSpawn = false

	local count = TextStyle.Label("Count", "", 24)
	count.Position = UDim2.new(0, 16, 0.5, 44)
	count.Size = UDim2.fromOffset(240, 30)
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.Parent = gui
	bind({ Config.countAttribute, Config.limitAttribute }, function()
		count.Text = `Pilha: {number(Config.countAttribute)}/{number(Config.limitAttribute)}`
	end)

	noticeLabel = TextStyle.Label("Notice", "", 28)
	noticeLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	noticeLabel.Position = UDim2.fromScale(0.5, 0.3)
	noticeLabel.Size = UDim2.new(0.8, 0, 0, 40)
	noticeLabel.Visible = false
	noticeLabel.Parent = gui

	gui.Parent = player:WaitForChild("PlayerGui")
end

local function showNotice(text: any)
	if type(text) ~= "string" then
		return
	end
	noticeToken += 1
	local token = noticeToken
	noticeLabel.Text = text
	noticeLabel.Visible = true
	task.delay(Config.noticeSeconds, function()
		if noticeToken == token then
			noticeLabel.Visible = false
		end
	end)
end

local function row(name: string, order: number, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, 0, 0, 28)
	frame.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.Parent = frame
	return frame
end

local function buildDebugSection(container: Frame, send: (string, ...any) -> ())
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = container

	local limitRow = row("Limit", 1, container)
	local name = TextStyle.Label("Name", "Limite", 16)
	name.Size = UDim2.fromOffset(100, 28)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.LayoutOrder = 1
	name.Parent = limitRow

	local value = TextStyle.Label("Value", "", 16)
	value.Size = UDim2.fromOffset(44, 28)
	value.LayoutOrder = 2
	value.Parent = limitRow
	bind({ Config.limitAttribute }, function()
		value.Text = number(Config.limitAttribute)
	end)

	for index, amount in Config.debugSteps do
		local text = if amount > 0 then `+{amount}` else tostring(amount)
		local button = DebugController.Button(`Step{text}`, text, 40, function()
			send("stack.addLimit", amount)
		end)
		button.LayoutOrder = 2 + index
		button.Parent = limitRow
	end
	local reset = DebugController.Button("Reset", "Reset", 60, function()
		send("stack.resetLimit")
	end)
	reset.LayoutOrder = 100
	reset.Parent = limitRow

	local placeholderRow = row("Placeholders", 2, container)
	local refill = DebugController.Button("Refill", "Repor blocos", 140, function()
		send("placeholders.refill")
	end)
	refill.Parent = placeholderRow
end

function StackController.Start()
	buildHud()
	Net.Event("StackNotice").OnClientEvent:Connect(showNotice)
	DebugController.AddSection({
		id = "Stack",
		title = "Pilha",
		order = 2,
		build = buildDebugSection,
	})
end

return StackController
