-- Raridade: uma faixa do sorteio. weight = largura da faixa (chance relativa).
return {
	id = "uncommon",
	name = "Incomum",
	order = 2, -- do mais comum (1) ao mais raro
	weight = 25,
	baseValue = 15, -- valor de base, multiplicado pelo tier e pelo tamanho
	minStrength = 10, -- faixa de força exigida pelas comidas desta raridade
	maxStrength = 30,
	captureSeconds = 3.5, -- duração do minigame de equilíbrio
	color = Color3.fromRGB(90, 220, 90),
}
