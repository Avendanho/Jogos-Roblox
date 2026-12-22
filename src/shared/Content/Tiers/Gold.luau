-- Tier: cor sorteada só na entrega na base. Multiplica o valor; não muda força nem minigame.
return {
	id = "gold",
	name = "Dourado",
	order = 2, -- do menos (1) ao mais raro
	weight = 12, -- chance relativa no sorteio
	valueMultiplier = 3,
	color = Color3.fromRGB(255, 200, 40), -- cor da comida depois de revelada; nil = cor da própria comida
}
