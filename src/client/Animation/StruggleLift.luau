-- Pose provisória de tentar levantar uma comida pesada e não conseguir: agacha, se inclina para a
-- frente com os braços esticados e treme de esforço. Mesmo formato do SlapSwing (graus X Y Z por
-- junta), montado para durar `seconds`. Para mudar a pose, mude os números.

local CROUCH = {
	Waist = { -30, 0, 0 },
	Neck = { 15, 0, 0 },
	RightShoulder = { 60, 0, 10 },
	LeftShoulder = { 60, 0, -10 },
	RightHip = { 35, 0, 0 },
	LeftHip = { 35, 0, 0 },
	RightKnee = { -50, 0, 0 },
	LeftKnee = { -50, 0, 0 },
}

-- Mesmo agachamento, um pouco mais forçado: alternar os dois dá o tremor.
local STRAIN = {
	Waist = { -36, 0, 4 },
	Neck = { 25, 0, 0 },
	RightShoulder = { 70, 0, 14 },
	LeftShoulder = { 70, 0, -14 },
	RightHip = { 38, 0, 0 },
	LeftHip = { 38, 0, 0 },
	RightKnee = { -55, 0, 0 },
	LeftKnee = { -55, 0, 0 },
}

local GET_DOWN = 0.25 -- tempo para agachar e para voltar
local SHAKE = 0.12 -- intervalo do tremor

local StruggleLift = {}

function StruggleLift.Build(seconds: number)
	local frames = { { time = 0, joints = {} } }
	local time = math.min(GET_DOWN, seconds / 3)
	table.insert(frames, { time = time, joints = CROUCH })
	local finish = seconds - math.min(GET_DOWN, seconds / 3)
	local strain = true
	while time + SHAKE < finish do
		time += SHAKE
		table.insert(frames, { time = time, joints = if strain then STRAIN else CROUCH })
		strain = not strain
	end
	table.insert(frames, { time = seconds, joints = {} })
	return frames
end

return StruggleLift
