-- Derruba um personagem em ragdoll, arremessa e o levanta depois de um tempo.
-- A física do personagem de um jogador roda no cliente dele: o servidor decide e avisa o
-- RagdollController. Personagens sem jogador (bonecos) são simulados aqui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.shared.Net)

local RagdollService = {}

local function loosenJoints(character: Model): () -> ()
	local undo = {}
	for _, joint in character:GetDescendants() do
		if joint:IsA("AnimationConstraint") and joint.Name ~= "Root" then
			if joint.Enabled then
				joint.Enabled = false
				table.insert(undo, function()
					joint.Enabled = true
				end)
			end
		elseif joint:IsA("BallSocketConstraint") then
			if not joint.Enabled then
				joint.Enabled = true
				table.insert(undo, function()
					joint.Enabled = false
				end)
			end
		elseif joint:IsA("Motor6D") and joint.Name ~= "Root" and joint.Name ~= "RootJoint" then
			-- R6 e rigs antigos não trazem as juntas soltas prontas.
			local part0, part1 = joint.Part0, joint.Part1
			if joint.Enabled and part0 and part1 then
				local a0 = Instance.new("Attachment")
				a0.CFrame = joint.C0
				a0.Parent = part0
				local a1 = Instance.new("Attachment")
				a1.CFrame = joint.C1
				a1.Parent = part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.Parent = part0
				joint.Enabled = false
				table.insert(undo, function()
					socket:Destroy()
					a0:Destroy()
					a1:Destroy()
					joint.Enabled = true
				end)
			end
		end
	end
	return function()
		for _, step in undo do
			step()
		end
	end
end

function RagdollService.IsRagdolled(character: Model): boolean
	return character:GetAttribute("Ragdolled") == true
end

function RagdollService.Knock(character: Model, velocity: Vector3, spin: Vector3, seconds: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 or RagdollService.IsRagdolled(character) then
		return
	end

	humanoid:UnequipTools()
	humanoid.RequiresNeck = false
	character:SetAttribute("Ragdolled", true)
	local restore = loosenJoints(character)

	local player = Players:GetPlayerFromCharacter(character)
	if player then
		Net.Event("RagdollLaunch"):FireClient(player, velocity, spin)
	else
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = velocity
				part.AssemblyAngularVelocity = spin
			end
		end
	end

	task.delay(seconds, function()
		if not character.Parent or humanoid.Health <= 0 then
			return
		end
		restore()
		character:SetAttribute("Ragdolled", false)
		if not player then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

return RagdollService
