-- Força: pegar comidas mais pesadas. Quem confere é o sistema de comidas.
return {
	id = "strength",
	name = "Força",
	order = 1, -- posição na interface
	color = Color3.fromRGB(255, 95, 70), -- cor na interface
	real = { base = 1, perLevel = 1 }, -- força no nível 1 e quanto sobe por nível
	effect = nil, -- não muda nada no personagem
}
