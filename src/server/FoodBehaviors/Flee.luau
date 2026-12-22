-- Comportamento: foge do jogador mais próximo, na velocidade da comida.
-- Sem ninguém perto, devolve nil e o próximo comportamento da lista (ex.: Wander) decide.
-- Encurralada contra a borda, desliza junto a ela para o lado que mais se afasta do jogador.
-- Contrato: ver Wander.

local Flee = {}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- Entre fugir reto e as duas direções ao longo da parede, a que leva mais longe do jogador.
local function bestSlide(mob, away: Vector3, threat: Vector3, world): Vector3
	local config = world.config.flee
	local tangent = Vector3.new(-away.Z, 0, away.X)
	local best, bestDistance = away, -1
	for _, direction in { away, tangent, -tangent } do
		local reach = world.Clamp(mob, mob.position + direction * config.slideLookahead)
		local distance = flat(reach - threat).Magnitude
		if distance > bestDistance + 1e-3 then
			best, bestDistance = direction, distance
		end
	end
	return best
end

function Flee.Step(mob, memory, _dt: number, world): Vector3?
	local threat = world.NearestPlayer(mob.position, mob.fleeDistance or world.config.flee.distance)
	if not threat then
		memory.direction = nil
		memory.slide = nil
		return nil
	end
	local away = flat(mob.position - threat)
	if away.Magnitude < 1e-3 then
		-- Em cima dela: escolhe um lado e mantém, para não tremer.
		local angle = world.rng:NextNumber(0, math.pi * 2)
		memory.direction = memory.direction or Vector3.new(math.cos(angle), 0, math.sin(angle))
		away = memory.direction
	end
	away = away.Unit

	-- Bateu na borda: escolhe um lado e o mantém por um tempo.
	if mob.blocked and not (memory.slide and world.now < memory.slideUntil) then
		memory.slide = bestSlide(mob, away, threat, world)
		memory.slideUntil = world.now + world.config.flee.slideHoldSeconds
	end
	if memory.slide and world.now < memory.slideUntil then
		return memory.slide * mob.speed
	end
	memory.slide = nil
	return away * mob.speed
end

return Flee
