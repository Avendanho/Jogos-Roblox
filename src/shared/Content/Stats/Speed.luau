-- Velocidade: corre mais rápido e alcança comidas mais rápidas.
return {
	id = "speed",
	name = "Velocidade",
	order = 2, -- posição na interface
	color = Color3.fromRGB(60, 190, 255), -- cor na interface
	real = { base = 16, perLevel = 0.5 }, -- corrida em studs/s: no nível 1 e quanto sobe por nível
	effect = "WalkSpeed", -- módulo em server/StatEffects que aplica o valor real no personagem
}
