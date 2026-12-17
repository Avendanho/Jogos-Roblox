-- Valores dos atributos. Todos provisórios, para ajustar jogando.
return {
	start = 1, -- valor inicial de cada atributo
	minimum = 1, -- o total nunca fica abaixo disto
	maximum = 9999, -- nem acima disto

	-- De onde vem cada parte do valor. O total é a soma de todas.
	-- "base" guarda o valor inicial; "debug" é o ajuste do modo debug.
	sources = { "base", "training", "points", "robux", "debug" },

	-- Nome do atributo de instância no Player que leva o total ao cliente: prefixo .. id.
	attributePrefix = "Stat_",

	-- Velocidade de corrida: base + porPonto * (valor - 1), sem teto.
	walkSpeed = {
		base = 16, -- velocidade padrão do Roblox, com 1 ponto
		perPoint = 1,
	},

	-- Modo debug
	debugSteps = { -10, -1, 1, 10 }, -- botões de cada atributo no painel
	debugMaxStep = 1000, -- maior ajuste aceito em uma requisição
}
