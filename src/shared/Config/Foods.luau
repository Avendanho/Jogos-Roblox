-- Comidas no mapa: onde nascem, quantas, como andam e fogem. Todos provisórios, para ajustar jogando.
-- Chances, valores e forças ficam nas definições em Content/ (Rarities, Tiers, Sizes, Foods).
return {
	enabled = true,
	folder = "Foods", -- pasta no Workspace com as comidas soltas

	-- Área retangular onde as comidas nascem e andam (no plano X/Z). Elas nunca saem dela.
	area = {
		center = Vector3.new(0, 0, -45),
		size = Vector2.new(90, 50), -- largura em X e em Z, em studs
	},
	groundSearch = 60, -- distância procurada acima e abaixo para achar o chão, em studs
	maxStepHeight = 2.5, -- degrau máximo que uma comida sobe ou desce de uma vez
	spawnAttempts = 10, -- tentativas de achar chão para nascer

	-- Quantidade
	maxAlive = 12, -- comidas soltas ao mesmo tempo
	spawnInterval = 3, -- segundos entre um nascimento e outro, enquanto houver vaga

	-- Proteção contra azar: no máximo `seconds` sem nascer uma comida desta raridade ou acima.
	-- Nunca força o tier (Arco-íris continua só na sorte).
	pity = {
		enabled = true,
		seconds = 120,
		minRarity = "rare",
	},

	-- Andar à toa (comportamento Wander)
	wander = {
		speedFactor = 0.4, -- fração da velocidade da comida
		pause = { 1, 3 }, -- parada entre um passeio e outro (mín., máx.), em segundos
		arriveDistance = 1, -- considera que chegou a esta distância, em studs
	},
	-- Fugir (comportamento Flee): corre na velocidade da comida
	flee = {
		distance = 16, -- foge de jogadores mais perto que isto, em studs
	},

	-- Bloco provisório
	bodySize = Vector3.new(2, 2, 2), -- tamanho "Comum"; os outros tamanhos multiplicam
	labelHeight = 1.5, -- altura do nome acima do bloco, em studs
	labelMaxDistance = 80, -- some de longe

	-- Atributos de instância no Model de cada comida (replicam para os clientes).
	attributes = {
		food = "FoodId",
		rarity = "Rarity",
		tier = "Tier",
		size = "Size",
		value = "Value",
		strength = "RequiredStrength",
	},

	messages = {
		noStrength = "Você não tem força suficiente!",
	},

	-- Modo debug
	debugSpawnDistance = 8, -- a comida pedida nasce a esta distância à frente do jogador
	simulateRolls = 10000, -- quantos sorteios a simulação roda
}
