-- Valores da pilha. Todos provisórios, para ajustar jogando.
return {
	-- Limite de itens na pilha: base + a soma das outras origens (upgrades, debug...).
	limit = {
		base = 1,
		minimum = 1,
		maximum = 100,
		sources = { "upgrades", "debug" },
	},
	-- Se o limite cair abaixo do que o jogador carrega: "keep" mantém os itens (só não pega novos),
	-- "drop" derruba os que passaram do limite.
	overLimit = "keep",

	-- Nomes dos atributos de instância no Player que levam os números ao cliente.
	limitAttribute = "StackLimit",
	countAttribute = "StackCount",
	-- Atributo no personagem enquanto ele joga o minigame.
	capturingAttribute = "Capturing",

	-- Posição da base da pilha em relação ao HumanoidRootPart (R15): à frente, na altura da cintura/mãos.
	-- Cada item vai em cima do anterior.
	holdOffset = CFrame.new(0, -0.9, -1.7),
	gap = 0.05, -- espaço entre um item e outro, em studs

	-- Prompt de E em cada item que pode ser pego.
	prompt = {
		actionText = "Pegar",
		key = Enum.KeyCode.E,
		maxDistance = 8, -- em studs
		-- Folga na conferência do servidor: com 0,2 s de atraso, uma comida a 40 studs/s já está 8 studs adiante.
		distanceTolerance = 8,
	},

	-- Regras ainda não decididas pela equipe (padrões provisórios).
	rules = {
		minigameOnCapture = true, -- toda captura tem minigame; false = pega na hora
		minigameOnDropped = true, -- item derrubado também exige minigame
		dropStackOnFail = false, -- falhar no minigame derruba a pilha atual?
		cancelCaptureOnSlap = true, -- levar tapa durante o minigame cancela a captura
	},
	-- Morrer, renascer ou sair do jogo sempre derruba a pilha e cancela a captura.

	-- Comida derrubada
	droppedLifetime = 15, -- segundos até sumir se ninguém pegar
	droppedFolder = "DroppedItems", -- pasta no Workspace
	-- Impulso ao cair, em studs/s: para cima e para os lados (sorteado).
	stackImpulse = { up = 18, side = 10 }, -- pilha derrubada (tapa, morte...)
	lostImpulse = { up = 6, side = 2 }, -- item do minigame perdido (falha, tapa, morte): cai ali mesmo
	dropNoCollideSeconds = 0.5, -- tempo em que o item caído não colide com quem o soltou

	-- Avisos na tela
	messages = {
		stackFull = "Sua pilha está cheia!",
		failed = "A comida escapou!",
		busy = "Alguém já está pegando essa comida!",
		dropped = "Você derrubou a pilha!",
	},
	noticeSeconds = 2,

	-- Modo debug
	debugSteps = { -10, -1, 1, 10 },
	debugMaxStep = 100,
}
