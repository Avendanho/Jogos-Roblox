-- Minigame de equilíbrio (estilo pesca do Stardew Valley). Todos provisórios, para ajustar jogando.
-- Posições e velocidades são frações da barra: 0 é a ponta esquerda, 1 a direita.
return {
	captureSeconds = 3, -- padrão: tempo para encher a barra com a comida sempre dentro. O item pode trocar.
	startProgress = 0.3, -- progresso inicial (0 a 1)
	drainPerSecond = 0.22, -- quanto o progresso cai por segundo com a comida fora da zona
	graceSeconds = 1.5, -- folga no começo: nesse tempo o progresso não cai, só sobe
	maxSeconds = 60, -- passou disso sem vencer, é falha

	-- Zona verde, controlada pelo jogador: segurar empurra para a direita, soltar volta.
	zone = {
		size = 0.3, -- largura da zona
		holdAcceleration = 2.4, -- aceleração segurando
		gravity = 1.8, -- aceleração de volta soltando
		maxSpeed = 1.3,
		edgeBounce = 0.35, -- quanto da velocidade sobra ao bater na ponta
	},

	-- A comida balança sozinha: escolhe um destino ao acaso de tempos em tempos e vai até ele.
	target = {
		maxSpeed = 0.55,
		responsiveness = 3, -- quanto mais alto, mais rápido ela muda de direção
		changeEvery = { 0.6, 1.6 }, -- intervalo (mín., máx.) entre destinos, em segundos
		size = 0.06, -- largura do desenho na barra
	},

	-- Conferência do servidor
	minTimeFactor = 0.85, -- vitória antes de captureSeconds × isto é recusada
	latencyTolerance = 5, -- segundos a mais antes de o servidor considerar a sessão expirada

	-- Interface
	hint = "Segure o botão esquerdo para mover a zona verde",
	touchButtonText = "SEGURAR",
}
