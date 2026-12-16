-- Coloca um boneco no mapa para testar o tapa sozinho. Só roda no Studio.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.shared.Config.TestDummy)
local SlapConfig = require(ReplicatedStorage.shared.Config.Slap)

local TestDummyService = {}

function TestDummyService.Start()
	if not Config.enabled or not RunService:IsStudio() then
		return
	end
	local dummy = Players:CreateHumanoidModelFromDescriptionAsync(
		Instance.new("HumanoidDescription"),
		Enum.HumanoidRigType.R15
	)
	dummy.Name = "BonecoDeTeste"
	dummy.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	dummy:PivotTo(CFrame.new(Config.position))
	dummy.Parent = workspace
	local root = dummy:FindFirstChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil)
	CollectionService:AddTag(dummy, SlapConfig.targetTag)
end

return TestDummyService
