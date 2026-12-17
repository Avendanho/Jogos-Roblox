-- Efeito de atributo: muda a velocidade de corrida do personagem.
-- Contrato dos efeitos: Apply(character, total) é chamado ao mudar o valor e a cada respawn.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.shared.Config.Stats).walkSpeed

local WalkSpeed = {}

function WalkSpeed.Apply(character: Model, total: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = math.max(Config.base + Config.perPoint * (total - 1), 0)
	end
end

return WalkSpeed
