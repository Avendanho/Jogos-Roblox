-- Abacaxi: números provisórios, para ajustar jogando.
return {
	id = "pineapple",
	name = "Abacaxi",
	rarity = "epic", -- faixa do sorteio (Content/Rarities)
	speed = 32, -- studs/s ao fugir; andando à toa vai mais devagar (Config/Foods)
	strength = 60, -- força de base; a exigida é ceil(base × tier × tamanho)
	behaviors = { "Flee", "Wander" }, -- módulos em server/FoodBehaviors, em ordem de prioridade
	color = Color3.fromRGB(240, 180, 40),
}
