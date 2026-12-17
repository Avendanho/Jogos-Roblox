-- Seção "Comidas" do painel debug: escolher comida, tier e tamanho e criar à frente do jogador,
-- limpar todas, simular o sorteio (o resultado sai no Output do servidor) e soltar a pilha.
-- Também toca a animação de tentar levantar comida sem força.
-- Só envia intenções; quem valida e aplica é o FoodService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Registry = require(ReplicatedStorage.shared.Registry)
local Net = require(ReplicatedStorage.shared.Net)
local TextStyle = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("TextStyle"))
local DebugController = require(script.Parent.DebugController)
local Animation = script.Parent.Parent:WaitForChild("Animation")
local PoseAnimator = require(Animation:WaitForChild("PoseAnimator"))
local StruggleLift = require(Animation:WaitForChild("StruggleLift"))

local FoodController = {}

local function sorted(category: string): { any }
	local list = {}
	for _, definition in Registry.GetAll(category) do
		table.insert(list, definition)
	end
	table.sort(list, function(a, b)
		local orderA = if category == "Foods" then Registry.Get("Rarities", a.rarity).order else a.order
		local orderB = if category == "Foods" then Registry.Get("Rarities", b.rarity).order else b.order
		if orderA ~= orderB then
			return orderA < orderB
		end
		return a.id < b.id
	end)
	return list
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

-- Linha com "< valor >" que passa pelas opções. Devolve uma função que diz o id escolhido.
local function selector(title: string, order: number, options: { any }, parent: Instance): () -> string
	local index = 1
	local frame = row(title, order, parent)

	local name = TextStyle.Label("Name", title, 16)
	name.Size = UDim2.fromOffset(100, 28)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.LayoutOrder = 1
	name.Parent = frame

	local value = TextStyle.Label("Value", "", 16)
	value.Size = UDim2.fromOffset(140, 28)
	value.LayoutOrder = 3

	local function update()
		value.Text = options[index].name
	end
	local previous = DebugController.Button("Previous", "<", 32, function()
		index = (index - 2) % #options + 1
		update()
	end)
	previous.LayoutOrder = 2
	previous.Parent = frame
	value.Parent = frame
	local nextButton = DebugController.Button("Next", ">", 32, function()
		index = index % #options + 1
		update()
	end)
	nextButton.LayoutOrder = 4
	nextButton.Parent = frame
	update()

	return function()
		return options[index].id
	end
end

local function buildDebugSection(container: Frame, send: (string, ...any) -> ())
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = container

	local food = selector("Comida", 1, sorted("Foods"), container)
	local tier = selector("Tier", 2, sorted("Tiers"), container)
	local size = selector("Tamanho", 3, sorted("Sizes"), container)

	local actions = row("Actions", 4, container)
	local spawnButton = DebugController.Button("Spawn", "Criar", 80, function()
		send("foods.spawn", food(), tier(), size())
	end)
	spawnButton.LayoutOrder = 1
	spawnButton.Parent = actions
	local clear = DebugController.Button("Clear", "Limpar todas", 120, function()
		send("foods.clear")
	end)
	clear.LayoutOrder = 2
	clear.Parent = actions
	local simulate = DebugController.Button("Simulate", "Simular sorteio", 150, function()
		send("foods.simulate")
	end)
	simulate.LayoutOrder = 3
	simulate.Parent = actions

	local more = row("More", 5, container)
	local drop = DebugController.Button("DropStack", "Soltar a pilha", 150, function()
		send("foods.dropStack")
	end)
	drop.Parent = more
end

-- Tentativa de levantar sem força: toca em todos os clientes, inclusive no de quem tentou.
-- O personagem chega nil se ainda não foi carregado neste cliente (streaming).
local function onStruggle(character: Model?, seconds: any)
	if character and type(seconds) == "number" and seconds > 0 then
		PoseAnimator.Play(character, StruggleLift.Build(seconds))
	end
end

function FoodController.Start()
	Net.Event("FoodStruggle").OnClientEvent:Connect(onStruggle)
	DebugController.AddSection({
		id = "Foods",
		title = "Comidas",
		order = 3,
		build = buildDebugSection,
	})
end

return FoodController
