-- Tier: cor sorteada só na entrega na base. Multiplica o valor; não muda força nem minigame.
return {
	id = "diamond",
	name = "Diamante",
	order = 3, -- do menos (1) ao mais raro
	weight = 5, -- chance relativa no sorteio
	valueMultiplier = 6,
	color = Color3.fromRGB(120, 230, 255), -- cor da comida depois de revelada; nil = cor da própria comida
}
