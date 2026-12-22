-- Tier: cor sorteada só na entrega na base. Multiplica o valor; não muda força nem minigame.
return {
	id = "normal",
	name = "Comum",
	order = 1, -- do menos (1) ao mais raro
	weight = 80, -- chance relativa no sorteio
	valueMultiplier = 1,
	color = nil :: Color3?, -- cor da comida depois de revelada; nil = cor da própria comida
}
