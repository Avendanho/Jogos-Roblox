-- Morango: números provisórios, para ajustar jogando.
return {
	id = "strawberry",
	name = "Morango",
	rarity = "uncommon", -- faixa do sorteio (Content/Rarities)
	speed = 14, -- studs/s ao fugir; andando à toa vai mais devagar (Config/Foods)
	strength = 5, -- força de base; a exigida é ceil(base × tier × tamanho)
	behaviors = { "Wander" }, -- módulos em server/FoodBehaviors, em ordem de prioridade
	color = Color3.fromRGB(255, 70, 110),
}
