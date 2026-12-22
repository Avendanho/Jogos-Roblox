-- Maçã: números provisórios, para ajustar jogando.
return {
	id = "apple",
	name = "Maçã",
	rarity = "common", -- faixa do sorteio (Content/Rarities)
	speed = 14, -- studs/s ao fugir; andando à toa vai mais devagar (Config/Foods)
	strength = 1, -- força REAL exigida; precisa caber na faixa da raridade
	behaviors = { "Wander" }, -- módulos em server/FoodBehaviors, em ordem de prioridade
	scale = 1, -- tamanho dela no mundo (multiplica o bloco provisório)
	color = Color3.fromRGB(220, 40, 40),
}
