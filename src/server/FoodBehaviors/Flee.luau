-- Comportamento: foge do jogador mais próximo, na velocidade da comida.
-- Sem ninguém perto, devolve nil e o próximo comportamento da lista (ex.: Wander) decide.
-- Contrato: ver Wander.

local Flee = {}

function Flee.Step(mob, memory, _dt: number, world): Vector3?
	local threat = world.NearestPlayer(mob.position, world.config.flee.distance)
	if not threat then
		memory.direction = nil
		return nil
	end
	local away = mob.position - threat
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude < 1e-3 then
		-- Em cima dela: escolhe um lado e mantém, para não tremer.
		local angle = world.rng:NextNumber(0, math.pi * 2)
		memory.direction = memory.direction or Vector3.new(math.cos(angle), 0, math.sin(angle))
		away = memory.direction
	end
	return away.Unit * mob.speed
end

return Flee
