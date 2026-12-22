-- Efeito de atributo: muda a velocidade de corrida do personagem.
-- Contrato dos efeitos: Apply(character, real) é chamado ao mudar de nível e a cada respawn.
-- real: o valor real do atributo, já calculado a partir do nível.

local WalkSpeed = {}

function WalkSpeed.Apply(character: Model, real: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = math.max(real, 0)
	end
end

return WalkSpeed
