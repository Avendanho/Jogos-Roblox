-- Cartão provisório de um atributo: nome, nível, quantidade total e a barra até o próximo nível.
-- Só desenha o que recebe; quem lê os valores é o StatController.

local TextStyle = require(script.Parent.TextStyle)
local NumberText = require(script.Parent.NumberText)

local StatCard = {}

local function round(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

-- Texto que diminui para caber quando o número fica muito grande.
local function fittedLabel(name: string, maxSize: number, parent: Instance): TextLabel
	local label = TextStyle.Label(name, "", maxSize)
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	label.Parent = parent
	return label
end

-- Devolve o cartão e a função que o atualiza.
-- state: { level, progress, cost } de shared/StatLevels.
function StatCard.new(definition: any): (Frame, (amount: number, state: any) -> ())
	local card = Instance.new("Frame")
	card.Name = definition.id
	card.LayoutOrder = definition.order
	card.Size = UDim2.new(1, 0, 0, 66)
	card.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	card.BackgroundTransparency = 0.35
	card.BorderSizePixel = 0
	card.Active = false
	round(card, 8)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 5)
	padding.Parent = card

	local name = fittedLabel("StatName", 16, card)
	name.Text = definition.name
	name.TextColor3 = definition.color
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Size = UDim2.new(0.55, 0, 0, 18)

	local level = fittedLabel("Level", 16, card)
	level.TextXAlignment = Enum.TextXAlignment.Right
	level.Position = UDim2.fromScale(0.55, 0)
	level.Size = UDim2.new(0.45, 0, 0, 18)

	local total = fittedLabel("Amount", 20, card)
	total.TextXAlignment = Enum.TextXAlignment.Left
	total.Position = UDim2.fromOffset(0, 18)
	total.Size = UDim2.new(1, 0, 0, 21)

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Position = UDim2.fromScale(0, 1)
	bar.Size = UDim2.new(1, 0, 0, 17)
	bar.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
	bar.BorderSizePixel = 0
	bar.Active = false
	bar.Parent = card
	round(bar, 6)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = definition.color
	fill.BorderSizePixel = 0
	fill.Active = false
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = bar
	round(fill, 6)

	local progress = fittedLabel("Progress", 13, bar)
	progress.ZIndex = 2
	progress.Size = UDim2.fromScale(1, 1)

	return card, function(amount: number, state: any)
		level.Text = `Nível {NumberText.Thousands(state.level)}`
		total.Text = NumberText.Thousands(amount)
		progress.Text = `{NumberText.Thousands(state.progress)} / {NumberText.Thousands(state.cost)}`
		fill.Size = UDim2.fromScale(math.clamp(state.progress / state.cost, 0, 1), 1)
	end
end

return StatCard
