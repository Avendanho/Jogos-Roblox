-- Kiwi: números provisórios, para ajustar jogando.
return {
	id = "kiwi",
	name = "Kiwi",
	rarity = "rare", -- faixa do sorteio (Content/Rarities)
	speed = 28, -- studs/s ao fugir; andando à toa vai mais devagar (Config/Foods)
	strength = 30, -- força REAL exigida; precisa caber na faixa da raridade
	behaviors = { "Flee", "Wander" }, -- módulos em server/FoodBehaviors, em ordem de prioridade
	scale = 1, -- tamanho dela no mundo (multiplica o bloco provisório)
	color = Color3.fromRGB(120, 170, 50),
}
