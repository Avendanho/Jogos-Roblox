-- Raridade: uma faixa do sorteio. weight = largura da faixa (chance relativa).
return {
	id = "rare",
	name = "Rara",
	order = 3, -- do mais comum (1) ao mais raro
	weight = 10,
	baseValue = 50, -- valor de base, multiplicado pelo tier e pelo tamanho
	minStrength = 30, -- faixa de força exigida pelas comidas desta raridade
	maxStrength = 70,
	captureSeconds = 4, -- duração do minigame de equilíbrio
	color = Color3.fromRGB(70, 140, 255),
}
