-- Toca uma animação feita de poses (ver SlapSwing) girando as juntas do personagem por cima
-- do Animator. Não depende de animação publicada no Roblox. Não replica: cada cliente toca.

local RunService = game:GetService("RunService")

type Frame = { time: number, joints: { [string]: { number } } }

local PoseAnimator = {}

local playing: { [Model]: RBXScriptConnection } = {}
local ZERO = { 0, 0, 0 }

local function findJoints(character: Model, frames: { Frame })
	local names = {}
	for _, frame in frames do
		for name in frame.joints do
			names[name] = true
		end
	end
	local joints = {}
	for _, instance in character:GetDescendants() do
		if names[instance.Name] and (instance:IsA("AnimationConstraint") or instance:IsA("Motor6D")) then
			joints[instance.Name] = instance
		end
	end
	return joints
end

local function sample(frames: { Frame }, name: string, elapsed: number): CFrame
	for index = 2, #frames do
		local to = frames[index]
		if elapsed <= to.time then
			local from = frames[index - 1]
			local alpha = (elapsed - from.time) / (to.time - from.time)
			alpha = alpha * alpha * (3 - 2 * alpha)
			local a, b = from.joints[name] or ZERO, to.joints[name] or ZERO
			return CFrame.fromOrientation(
				math.rad(a[1] + (b[1] - a[1]) * alpha),
				math.rad(a[2] + (b[2] - a[2]) * alpha),
				math.rad(a[3] + (b[3] - a[3]) * alpha)
			)
		end
	end
	return CFrame.identity
end

function PoseAnimator.Play(character: Model, frames: { Frame })
	if playing[character] then
		playing[character]:Disconnect()
	end
	local joints = findJoints(character, frames)
	local animator = character:FindFirstChildWhichIsA("Animator", true)
	local elapsed = 0
	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function(dt)
		elapsed += dt
		if elapsed >= frames[#frames].time or not character.Parent or character:GetAttribute("Ragdolled") then
			connection:Disconnect()
			playing[character] = nil
			return
		end
		if animator and animator.EvaluationThrottled then
			return
		end
		for name, joint in joints do
			(joint :: any).Transform = sample(frames, name, elapsed) * (joint :: any).Transform
		end
	end)
	playing[character] = connection
end

return PoseAnimator
