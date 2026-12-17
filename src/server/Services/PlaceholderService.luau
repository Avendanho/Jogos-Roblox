-- Blocos provisórios que podem ser pegos, para testar a pilha antes das comidas de verdade.
-- Cada ponto de Config/Placeholders tem um bloco; quando alguém o pega, outro aparece depois de um tempo.
-- Só usa a API pública do StackService, como o FoodService fará.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.shared.Config.Placeholders)
local StackConfig = require(ReplicatedStorage.shared.Config.Stack)
local DebugService = require(script.Parent.DebugService)
local StackService = require(script.Parent.StackService)

local PlaceholderService = {}

type Slot = { position: Vector3, item: BasePart?, respawnToken: number }

local slots: { Slot } = {}
local folder: Folder

-- Procura o chão abaixo do ponto, para o bloco não flutuar nem afundar.
local function groundPosition(position: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local dropped = workspace:FindFirstChild(StackConfig.droppedFolder)
	if dropped then
		table.insert(ignore, dropped)
	end
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	local origin = position + Vector3.yAxis * Config.groundSearch
	local hit = workspace:Raycast(origin, Vector3.yAxis * -Config.groundSearch * 2, params)
	if hit then
		return hit.Position + Vector3.yAxis * (Config.size.Y / 2)
	end
	return position
end

local function spawnBlock(slot: Slot)
	if slot.item then
		return
	end
	slot.respawnToken += 1
	local part = Instance.new("Part")
	part.Name = Config.name
	part.Size = Config.size
	part.Color = Config.color
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = CFrame.new(groundPosition(slot.position))
	part.Parent = folder
	slot.item = part
	StackService.AddCapturable(part, {
		name = Config.name,
		captureSeconds = Config.captureSeconds,
	})
end

local function findSlot(item: Instance): Slot?
	for _, slot in slots do
		if slot.item == item then
			return slot
		end
	end
	return nil
end

-- O bloco saiu do lugar (foi pego ou destruído): agenda outro.
local function free(slot: Slot)
	slot.item = nil
	slot.respawnToken += 1
	local token = slot.respawnToken
	task.delay(Config.respawnSeconds, function()
		if slot.respawnToken == token then
			spawnBlock(slot)
		end
	end)
end

function PlaceholderService.Refill()
	for _, slot in slots do
		if not slot.item or not slot.item.Parent then
			slot.item = nil
			spawnBlock(slot)
		end
	end
end

function PlaceholderService.Init()
	DebugService.RegisterAction("placeholders.refill", function()
		PlaceholderService.Refill()
	end)
end

function PlaceholderService.Start()
	if not Config.enabled then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = Config.folder
	folder.Parent = workspace

	-- O bloco sai do ponto ao ser capturado ou ao cair da mão de quem perdeu o minigame.
	-- Depois disso o ponto não o conhece mais, então ele nunca é contado duas vezes.
	StackService.Captured:Connect(function(_player, item)
		local slot = findSlot(item)
		if slot then
			free(slot)
		end
	end)
	StackService.Dropped:Connect(function(_player, items)
		for _, item in items do
			local slot = findSlot(item)
			if slot then
				free(slot)
			end
		end
	end)
	for _, position in Config.positions do
		local slot = { position = position, item = nil, respawnToken = 0 }
		table.insert(slots, slot)
		spawnBlock(slot)
	end
end

return PlaceholderService
