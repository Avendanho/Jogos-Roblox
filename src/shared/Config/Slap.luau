-- Valores do tapa. Todos provisórios, para ajustar jogando.
return {
	range = 8, -- distância máxima até o alvo, em studs
	maxAngle = 70, -- abertura para cada lado da frente de quem bate, em graus
	cooldown = 1.2, -- segundos entre um tapa e outro
	hitDelay = 0.3, -- segundos entre o clique e o impacto; casa com o momento da batida na animação

	-- O arremesso é uma parábola: diga o tamanho dela e a velocidade é calculada.
	arcHeight = 7, -- altura do ponto mais alto, em studs
	arcDistance = 13, -- distância até tocar o chão, em studs (depois disso ele ainda desliza um pouco)
	spin = 7, -- giro do corpo no ar, em radianos/s

	ragdollSeconds = 2.5, -- tempo no chão
	targetTag = "SlapTarget", -- quem tem esta tag pode levar tapa
	hitSound = "rbxassetid://89589573386788", -- som de soco, toca quando o tapa acerta
	hitSoundVolume = 1,
}
