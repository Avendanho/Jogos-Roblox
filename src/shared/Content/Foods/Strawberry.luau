-- Morango: números provisórios, para ajustar jogando.
return {
	id = "strawberry",
	name = "Morango",
	rarity = "uncommon", -- faixa do sorteio (Content/Rarities)
	speed = 18, -- studs/s ao fugir; andando à toa vai mais devagar (Config/Foods)
	strength = 10, -- força REAL exigida; precisa caber na faixa da raridade
	behaviors = { "Wander" }, -- módulos em server/FoodBehaviors, em ordem de prioridade
	scale = 1, -- tamanho dela no mundo (multiplica o bloco provisório)
	color = Color3.fromRGB(255, 70, 110),
}
