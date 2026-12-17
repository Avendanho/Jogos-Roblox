-- Tier: sorteado à parte, multiplica o valor e a força exigida. Não deixa o minigame mais difícil.
return {
	id = "ruby",
	name = "Rubi",
	order = 4, -- do menos (1) ao mais raro
	weight = 2.5, -- chance relativa no sorteio
	valueMultiplier = 12,
	strengthMultiplier = 3,
	color = Color3.fromRGB(220, 20, 60), -- cor do bloco provisório; nil = cor da própria comida
}
