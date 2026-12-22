-- Comidas no mapa: onde nascem, quantas, como andam e fogem. Todos provisórios, para ajustar jogando.
-- Chances, valores, velocidades e forças ficam nas definições em Content/ (Rarities, Tiers, Sizes, Foods).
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
		-- Encurralada (borda da área ou canto): desliza junto à parede para o lado que mais se afasta.
		slideLookahead = 6, -- distância testada em cada direção, em studs
		slideHoldSeconds = 0.6, -- mantém o lado escolhido por este tempo, para não tremer
	},

	-- Comida fujona: a que caiu da pilha (tapa, falha, morte) ou que alguém tentou levantar sem força.
	-- Corre até o prazo `droppedLifetime` de Config/Stack; se ninguém pegar, escapa com fumaça.
	runaway = {
		behaviors = { "Flee", "Wander" }, -- todas fogem, mesmo as que normalmente não fogem
		fleeDistance = 30, -- foge de jogadores mais perto que isto, em studs
		wanderSpeedFactor = 1, -- sem ninguém perto, corre à toa na velocidade cheia
		landDelay = 1, -- segundos voando com física depois de cair, antes de sair correndo
		roamRadius = 30, -- se cair fora da área, corre num quadrado deste raio em volta de onde caiu
		legSize = Vector3.new(0.35, 1, 0.35), -- perninhas provisórias
		legColor = Color3.fromRGB(40, 40, 40),
		legSwing = 50, -- ângulo do balanço das pernas, em graus
		legSwingSpeed = 14, -- velocidade do balanço, em radianos/s
	},

	-- Sem força: ao apertar E, ele tenta levantar e não consegue; depois a comida sai correndo.
	struggle = {
		seconds = 1.5, -- duração da animação
		protect = true, -- durante ela ninguém dá tapa nele nem pega essa comida
		attribute = "Struggling", -- atributo no personagem durante a animação
	},

	-- Despawn por perseguição (só comidas selvagens, soltas no mapa): não deixa o mapa lotado.
	chase = {
		radius = 20, -- jogador a menos disto, em studs, conta como perseguição
		despawnSeconds = 12, -- perseguida por este tempo somado, some com fumaça
		resetSeconds = 6, -- sem ninguém perto por este tempo, o cronômetro zera
	},

	-- Fumaça de quando a comida escapa ou some
	smoke = {
		folder = "FoodEffects", -- pasta no Workspace
		emitSeconds = 0.25, -- tempo soltando fumaça
		rate = 120, -- partículas por segundo enquanto solta
		lifetime = { 0.6, 1.1 }, -- vida de cada partícula (mín., máx.), em segundos
		size = { 1.5, 4 }, -- tamanho no começo e no fim
		speed = { 3, 7 },
		color = Color3.fromRGB(230, 230, 230),
		texture = "rbxasset://textures/particles/smoke_main.dds",
	},

	-- Bloco provisório
	bodySize = Vector3.new(2, 2, 2), -- multiplicado pela escala (scale) de cada comida
	labelHeight = 1.5, -- altura do nome acima do bloco, em studs
	labelMaxDistance = 80, -- some de longe

	-- Atributos de instância no Model de cada comida (replicam para os clientes).
	-- Nada que entregue o tier, o tamanho ou a força exigida pode entrar aqui.
	attributes = {
		food = "FoodId",
		rarity = "Rarity",
	},

	messages = {
		noStrength = "Você não tem força suficiente!",
	},

	-- Modo debug
	debugSpawnDistance = 8, -- a comida pedida nasce a esta distância à frente do jogador
	-- "Soltar a pilha" usa StackService.DropStack: as comidas caem e saem correndo.
	simulateRolls = 10000, -- quantos sorteios a simulação roda
}
