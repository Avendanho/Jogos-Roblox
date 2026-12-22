-- Tier: sorteado à parte, multiplica o valor e a força exigida. Não deixa o minigame mais difícil.
return {
	id = "diamond",
	name = "Diamante",
	order = 3, -- do menos (1) ao mais raro
	weight = 5, -- chance relativa no sorteio
	valueMultiplier = 6,
	strengthMultiplier = 2,
	color = Color3.fromRGB(120, 230, 255), -- cor do bloco provisório; nil = cor da própria comida
}
