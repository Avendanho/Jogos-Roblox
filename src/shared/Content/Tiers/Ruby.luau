-- Tier: cor sorteada só na entrega na base. Multiplica o valor; não muda força nem minigame.
return {
	id = "ruby",
	name = "Rubi",
	order = 4, -- do menos (1) ao mais raro
	weight = 2.5, -- chance relativa no sorteio
	valueMultiplier = 12,
	color = Color3.fromRGB(220, 20, 60), -- cor da comida depois de revelada; nil = cor da própria comida
}
