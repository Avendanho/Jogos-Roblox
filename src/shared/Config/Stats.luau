-- Atributos: regra dos níveis. Todos provisórios, para ajustar jogando.
-- O valor real de cada atributo (base e quanto sobe por nível) fica na definição dele, em Content/Stats.
-- A conta é feita em shared/StatLevels.
return {
	start = 0, -- quantidade inicial de cada atributo

	-- Quantidade para sair do nível n: coefficient × n ^ exponent, arredondada. Níveis infinitos.
	levelCost = {
		coefficient = 30,
		exponent = 1.5,
	},

	-- Não é limite de jogo: só mantém a conta exata (inteiros até 2^53) se algo mandar um valor absurdo.
	safetyMaxAmount = 1e15,

	-- De onde vem cada parte da quantidade. O total é a soma de todas.
	-- "base" guarda a quantidade inicial; "debug" é o ajuste do modo debug.
	sources = { "base", "training", "points", "robux", "debug" },

	-- Nome do atributo de instância no Player que leva a quantidade ao cliente: prefixo .. id.
	attributePrefix = "Stat_",

	levelUpNoticeSeconds = 2, -- tempo do aviso de "subiu de nível"

	-- Modo debug: botões do painel, sempre em + e −. O servidor só aceita os valores destas listas.
	debugSteps = { 10, 100, 1000, 10000, 100000, 1000000 },
	debugLevelSteps = { 1, 10 },
}
