-- Kiwi: números provisórios, para ajustar jogando.
return {
	id = "kiwi",
	name = "Kiwi",
	rarity = "rare", -- faixa do sorteio (Content/Rarities)
	speed = 24, -- studs/s ao fugir; andando à toa vai mais devagar (Config/Foods)
	strength = 20, -- força de base; a exigida é ceil(base × tier × tamanho)
	behaviors = { "Flee", "Wander" }, -- módulos em server/FoodBehaviors, em ordem de prioridade
	color = Color3.fromRGB(120, 170, 50),
}
