-- Tier: sorteado à parte, multiplica o valor e a força exigida. Não deixa o minigame mais difícil.
return {
	id = "normal",
	name = "Comum",
	order = 1, -- do menos (1) ao mais raro
	weight = 80, -- chance relativa no sorteio
	valueMultiplier = 1,
	strengthMultiplier = 1,
	color = nil :: Color3?, -- cor do bloco provisório; nil = cor da própria comida
}
