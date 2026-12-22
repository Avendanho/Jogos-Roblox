-- Comportamento: anda até um ponto aleatório da área, para um pouco e repete.
-- Contrato dos comportamentos: Step(mob, memory, dt, world) devolve a velocidade desejada
-- (Vector3 no plano, em studs/s) ou nil para deixar o próximo comportamento da lista decidir.
-- mob: { position, speed, blocked, fleeDistance?, wanderSpeedFactor? }; memory: tabela livre deste
-- comportamento para esta comida; world: { now, rng, config, RandomPoint(mob), NearestPlayer(position, radius) }.

local Wander = {}

function Wander.Step(mob, memory, dt: number, world): Vector3?
	local config = world.config.wander
	if not memory.target then
		if world.now < (memory.waitUntil or 0) then
			return Vector3.zero
		end
		memory.target = world.RandomPoint(mob)
	end

	local offset = memory.target - mob.position
	offset = Vector3.new(offset.X, 0, offset.Z)
	-- Chegou, ou bateu na borda/num degrau alto: descansa e escolhe outro ponto depois.
	if offset.Magnitude <= config.arriveDistance or mob.blocked then
		memory.target = nil
		memory.waitUntil = world.now + world.rng:NextNumber(config.pause[1], config.pause[2])
		return Vector3.zero
	end
	-- Não passa do ponto em um passo só: comida rápida ficaria indo e voltando em volta dele.
	local speed = mob.speed * (mob.wanderSpeedFactor or config.speedFactor)
	return offset.Unit * math.min(speed, offset.Magnitude / math.max(dt, 1e-3))
end

return Wander
