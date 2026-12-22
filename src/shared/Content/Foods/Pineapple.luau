-- Abacaxi: números provisórios, para ajustar jogando.
return {
	id = "pineapple",
	name = "Abacaxi",
	rarity = "epic", -- faixa do sorteio (Content/Rarities)
	speed = 40, -- studs/s ao fugir; andando à toa vai mais devagar (Config/Foods)
	strength = 70, -- força REAL exigida; precisa caber na faixa da raridade
	behaviors = { "Flee", "Wander" }, -- módulos em server/FoodBehaviors, em ordem de prioridade
	scale = 1, -- tamanho dela no mundo (multiplica o bloco provisório)
	color = Color3.fromRGB(240, 180, 40),
}
