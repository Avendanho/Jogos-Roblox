-- Tier: sorteado à parte, multiplica o valor e a força exigida. Não deixa o minigame mais difícil.
return {
	id = "gold",
	name = "Dourado",
	order = 2, -- do menos (1) ao mais raro
	weight = 12, -- chance relativa no sorteio
	valueMultiplier = 3,
	strengthMultiplier = 1.5,
	color = Color3.fromRGB(255, 200, 40), -- cor do bloco provisório; nil = cor da própria comida
}
