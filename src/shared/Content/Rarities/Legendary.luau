-- Raridade: uma faixa do sorteio. weight = largura da faixa (chance relativa).
return {
	id = "legendary",
	name = "Lendária",
	order = 5, -- do mais comum (1) ao mais raro
	weight = 1,
	baseValue = 1000, -- valor de base, multiplicado pelo tier e pelo tamanho
	minStrength = 130, -- faixa de força exigida pelas comidas desta raridade
	maxStrength = 200,
	captureSeconds = 6, -- duração do minigame de equilíbrio
	color = Color3.fromRGB(255, 190, 40),
}
