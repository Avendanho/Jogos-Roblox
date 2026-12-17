-- Estilo de texto do jogo: Montserrat ExtraBold, branco com contorno preto.

local TextStyle = {}

TextStyle.Font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)

function TextStyle.Apply(object: TextLabel | TextButton, size: number)
	object.FontFace = TextStyle.Font
	object.TextSize = size
	object.TextColor3 = Color3.new(1, 1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 2
	stroke.Parent = object
end

-- Texto sem fundo, que não captura cliques.
function TextStyle.Label(name: string, text: string, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Text = text
	label.BackgroundTransparency = 1
	label.Active = false
	TextStyle.Apply(label, size)
	return label
end

return TextStyle
