-- Tier: sorteado à parte, multiplica o valor e a força exigida. Não deixa o minigame mais difícil.
return {
	id = "rainbow",
	name = "Arco-íris",
	order = 5, -- do menos (1) ao mais raro
	weight = 0.5, -- chance relativa no sorteio
	valueMultiplier = 50,
	strengthMultiplier = 5,
	color = Color3.fromRGB(255, 80, 200), -- cor do bloco provisório; nil = cor da própria comida
}
