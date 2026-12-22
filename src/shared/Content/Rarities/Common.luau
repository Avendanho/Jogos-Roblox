-- Raridade: uma faixa do sorteio. weight = largura da faixa (chance relativa).
return {
	id = "common",
	name = "Comum",
	order = 1, -- do mais comum (1) ao mais raro
	weight = 60,
	baseValue = 5, -- valor de base, multiplicado pelo tier e pelo tamanho
	captureSeconds = 3, -- duração do minigame de equilíbrio
	color = Color3.fromRGB(200, 200, 200),
}
