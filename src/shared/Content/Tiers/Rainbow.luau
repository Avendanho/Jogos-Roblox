-- Tier: cor sorteada só na entrega na base. Multiplica o valor; não muda força nem minigame.
return {
	id = "rainbow",
	name = "Arco-íris",
	order = 5, -- do menos (1) ao mais raro
	weight = 0.5, -- chance relativa no sorteio
	valueMultiplier = 50,
	color = Color3.fromRGB(255, 80, 200), -- cor da comida depois de revelada; nil = cor da própria comida
}
