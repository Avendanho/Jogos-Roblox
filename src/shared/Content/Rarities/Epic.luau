-- Raridade: uma faixa do sorteio. weight = largura da faixa (chance relativa).
return {
	id = "epic",
	name = "Épica",
	order = 4, -- do mais comum (1) ao mais raro
	weight = 4,
	baseValue = 200, -- valor de base, multiplicado pelo tier e pelo tamanho
	minStrength = 70, -- faixa de força exigida pelas comidas desta raridade
	maxStrength = 130,
	captureSeconds = 5, -- duração do minigame de equilíbrio
	color = Color3.fromRGB(180, 80, 255),
}
