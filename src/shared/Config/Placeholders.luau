-- Blocos provisórios para testar a pilha antes das comidas de verdade.
-- Aparecem também no jogo publicado, enquanto não houver comidas.
return {
	enabled = false, -- desligado: as comidas de verdade (FoodService) tomaram o lugar
	name = "Bloco",
	folder = "StackPlaceholders", -- pasta no Workspace
	size = Vector3.new(1.5, 1.5, 1.5),
	color = Color3.fromRGB(255, 170, 60),
	captureSeconds = nil :: number?, -- nil = padrão do minigame (Config/Balance)
	respawnSeconds = 10, -- depois de pego, outro aparece no mesmo lugar

	-- Onde ficam. O bloco é posto no chão abaixo de cada ponto (se não achar chão, fica na altura dada).
	positions = {
		Vector3.new(-12, 3, -10),
		Vector3.new(-8, 3, -10),
		Vector3.new(-4, 3, -10),
		Vector3.new(4, 3, -10),
		Vector3.new(8, 3, -10),
		Vector3.new(12, 3, -10),
	},
	groundSearch = 50, -- distância procurada acima e abaixo de cada ponto, em studs
}
