-- Maçã: números provisórios, para ajustar jogando.
return {
	id = "apple",
	name = "Maçã",
	rarity = "common", -- faixa do sorteio (Content/Rarities)
	speed = 10, -- studs/s ao fugir; andando à toa vai mais devagar (Config/Foods)
	strength = 1, -- força de base; a exigida é ceil(base × tier × tamanho)
	behaviors = { "Wander" }, -- módulos em server/FoodBehaviors, em ordem de prioridade
	color = Color3.fromRGB(220, 40, 40),
}
