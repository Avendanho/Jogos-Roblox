-- Painel do modo debug. Só aparece quando o servidor manda abrir (DebugToggle), o que ele faz
-- apenas para quem tem permissão. Cada sistema acrescenta a própria seção com AddSection.
-- O cliente só envia intenções (DebugAction): quem valida e aplica é o DebugService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.shared.Net)
local TextStyle = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("TextStyle"))

export type Section = {
	id: string, -- nome da seção no painel
	title: string,
	order: number, -- seções menores ficam em cima
	-- Monta os controles dentro de container. send(ação, ...) manda a ação ao servidor.
	build: (container: Frame, send: (action: string, ...any) -> ()) -> (),
}

local DebugController = {}

local player = Players.LocalPlayer
local sections: { Section } = {}
local panel: ScreenGui? = nil
local list: ScrollingFrame? = nil

local function send(action: string, ...: any)
	Net.Event("DebugAction"):FireServer(action, ...)
end

-- Botão padrão do painel, para as seções não precisarem montar o próprio.
function DebugController.Button(name: string, text: string, width: number, onClick: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = text
	button.AutoButtonColor = true
	button.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
	button.Size = UDim2.fromOffset(width, 28)
	TextStyle.Apply(button, 16)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = button
	button.Activated:Connect(onClick)
	return button
end

local function buildSection(section: Section)
	local frame = Instance.new("Frame")
	frame.Name = section.id
	frame.LayoutOrder = section.order
	frame.BackgroundTransparency = 1
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.Size = UDim2.new(1, 0, 0, 0)

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = frame

	local title = TextStyle.Label("Title", section.title, 20)
	title.Size = UDim2.new(1, 0, 0, 26)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.LayoutOrder = 0
	title.Parent = frame

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.LayoutOrder = 1
	content.BackgroundTransparency = 1
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.Size = UDim2.new(1, 0, 0, 0)
	content.Parent = frame

	frame.Parent = list
	local ok, err = pcall(section.build, content, send)
	if not ok then
		warn(`Seção de debug "{section.id}" falhou: {err}`)
	end
end

local function buildPanel(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "DebugPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.Enabled = false

	-- Botão sem texto em vez de Frame: absorve o clique no fundo, para não ativar o item na mão.
	local window = Instance.new("TextButton")
	window.Name = "Window"
	window.Text = ""
	window.AutoButtonColor = false
	window.AnchorPoint = Vector2.new(1, 0.5)
	window.Position = UDim2.new(1, -12, 0.5, 0)
	window.Size = UDim2.fromOffset(430, 360)
	window.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	window.BackgroundTransparency = 0.15
	window.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = window

	local header = TextStyle.Label("Header", "MODO DEBUG", 22)
	header.Position = UDim2.fromOffset(12, 6)
	header.Size = UDim2.new(1, -60, 0, 30)
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = window

	local close = DebugController.Button("Close", "X", 32, function()
		gui.Enabled = false
	end)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 8)
	close.Parent = window

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Sections"
	scroll.Position = UDim2.fromOffset(12, 44)
	scroll.Size = UDim2.new(1, -24, 1, -56)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = window
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 12)
	layout.Parent = scroll
	list = scroll

	for _, section in sections do
		buildSection(section)
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui
end

function DebugController.AddSection(section: Section)
	table.insert(sections, section)
	if panel then
		buildSection(section)
	end
end

local function toggle()
	-- O painel só é criado na primeira vez que o servidor libera.
	if not panel then
		panel = buildPanel()
	end
	local gui = panel :: ScreenGui
	gui.Enabled = not gui.Enabled
end

function DebugController.Start()
	Net.Event("DebugToggle").OnClientEvent:Connect(toggle)
end

return DebugController
