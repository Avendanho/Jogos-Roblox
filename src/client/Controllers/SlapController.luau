-- Animação e som do tapa. Só apresentação: quem decide se acertou é o SlapService.
-- O golpe toca na hora para quem bate e, nos outros clientes, quando o servidor avisa.
-- O som toca em cada cliente, no lugar do acerto.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Slap)
local Net = require(shared.Net)
local Animation = script.Parent.Parent:WaitForChild("Animation")
local PoseAnimator = require(Animation:WaitForChild("PoseAnimator"))
local SlapSwing = require(Animation:WaitForChild("SlapSwing"))

local SlapController = {}

local player = Players.LocalPlayer
local nextSwingAt = 0
local hitPlayer: AudioPlayer

local function swing(tool: Tool)
	local character = player.Character
	if not character or tool.Parent ~= character or character:GetAttribute("Ragdolled") or character:GetAttribute("Capturing") or character:GetAttribute("Struggling") then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or os.clock() < nextSwingAt then
		return
	end
	nextSwingAt = os.clock() + Config.cooldown
	PoseAnimator.Play(character, SlapSwing)
end

local function onRemoteSwing(character: Model?)
	-- O próprio golpe já tocou no clique; aqui entram só os dos outros.
	-- O personagem chega nil se ainda não foi carregado neste cliente (streaming).
	if character and character ~= player.Character then
		PoseAnimator.Play(character, SlapSwing)
	end
end

local function watchTool(tool: Instance)
	if tool:IsA("Tool") then
		tool.Activated:Connect(function()
			swing(tool)
		end)
	end
end

local function playHitSound(position: Vector3)
	local point = Instance.new("Attachment")
	point.Name = "SlapHitSound"
	point.WorldPosition = position
	point.Parent = workspace.Terrain

	local emitter = Instance.new("AudioEmitter")
	emitter.Parent = point
	local wire = Instance.new("Wire")
	wire.SourceInstance = hitPlayer
	wire.TargetInstance = emitter
	wire.Parent = emitter

	hitPlayer.TimePosition = 0
	hitPlayer:Play()
	task.delay(2, function()
		point:Destroy()
	end)
end

function SlapController.Init()
	hitPlayer = Instance.new("AudioPlayer")
	hitPlayer.Name = "SlapHitPlayer"
	hitPlayer.Asset = Config.hitSound
	hitPlayer.Volume = Config.hitSoundVolume
	hitPlayer.Parent = script
end

function SlapController.Start()
	CollectionService:GetInstanceAddedSignal("SlapTool"):Connect(watchTool)
	for _, tool in CollectionService:GetTagged("SlapTool") do
		watchTool(tool)
	end
	Net.Event("SlapHit").OnClientEvent:Connect(playHitSound)
	Net.Event("SlapSwing").OnClientEvent:Connect(onRemoteSwing)
end

return SlapController
