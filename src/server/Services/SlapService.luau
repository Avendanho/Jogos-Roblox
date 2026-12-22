-- Tapa: ao usar um item com a tag SlapTool, derruba o alvo mais próximo à frente.
-- Tool.Activated chega ao servidor, então alcance, ângulo e recarga são conferidos aqui.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Slap)
local Registry = require(shared.Registry)
local Net = require(shared.Net)
local RagdollService = require(script.Parent.RagdollService)

local SlapService = {}

local slappedEvent = Instance.new("BindableEvent")
-- Dispara com (alvo, quemBateu) quando um tapa acerta. Ex.: a pilha escuta para cair.
SlapService.Slapped = slappedEvent.Event

local nextSlapAt: { [Player]: number } = {}
-- Outros sistemas podem impedir alguém de dar tapa (ex.: durante o minigame). true = bloqueia.
local blockers: { (player: Player) -> boolean } = {}

function SlapService.AddBlocker(blocker: (player: Player) -> boolean)
	table.insert(blockers, blocker)
end

-- Alvos protegidos não levam tapa (ex.: tentando levantar comida sem força). true = protegido.
local targetGuards: { (target: Model) -> boolean } = {}

function SlapService.AddTargetGuard(guard: (target: Model) -> boolean)
	table.insert(targetGuards, guard)
end

local function isProtected(target: Model): boolean
	for _, guard in targetGuards do
		if guard(target) then
			return true
		end
	end
	return false
end

local function isBlocked(player: Player): boolean
	for _, blocker in blockers do
		if blocker(player) then
			return true
		end
	end
	return false
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function findTarget(attacker: Model, root: BasePart): (Model?, Vector3?)
	local look = flat(root.CFrame.LookVector)
	if look.Magnitude < 1e-3 then
		return nil, nil
	end
	local minDot = math.cos(math.rad(Config.maxAngle))
	local best, bestDirection, bestDistance = nil, nil, Config.range

	for _, candidate in CollectionService:GetTagged(Config.targetTag) do
		if candidate == attacker or not candidate:IsDescendantOf(workspace) or isProtected(candidate) then
			continue
		end
		local humanoid = candidate:FindFirstChildOfClass("Humanoid")
		local targetRoot = candidate:FindFirstChild("HumanoidRootPart")
		if not humanoid or not targetRoot or humanoid.Health <= 0 or RagdollService.IsRagdolled(candidate) then
			continue
		end
		local offset = targetRoot.Position - root.Position
		local horizontal = flat(offset)
		local direction = if horizontal.Magnitude > 1e-3 then horizontal.Unit else look.Unit
		if offset.Magnitude <= bestDistance and direction:Dot(look.Unit) >= minDot then
			best, bestDirection, bestDistance = candidate, direction, offset.Magnitude
		end
	end
	return best, bestDirection
end

-- Velocidade que faz o alvo descrever uma parábola com a altura e a distância da configuração.
local function arcVelocity(direction: Vector3): Vector3
	local gravity = workspace.Gravity
	local up = math.sqrt(2 * gravity * Config.arcHeight)
	local forward = Config.arcDistance / (2 * up / gravity)
	return direction * forward + Vector3.yAxis * up
end

local function hit(character: Model)
	-- Entre o clique e o impacto quem bateu pode ter morrido ou caído.
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character.Parent or not humanoid or not root or humanoid.Health <= 0 or RagdollService.IsRagdolled(character) then
		return
	end
	local target, direction = findTarget(character, root)
	if target and direction then
		local spin = Vector3.yAxis:Cross(direction) * Config.spin
		RagdollService.Knock(target, arcVelocity(direction), spin, Config.ragdollSeconds)
		Net.Event("SlapHit"):FireAllClients(target:GetPivot().Position)
		slappedEvent:Fire(target, character)
	end
end

local function onActivated(tool: Tool)
	local character = tool.Parent
	local player = character and Players:GetPlayerFromCharacter(character)
	if not character or not player or RagdollService.IsRagdolled(character) or isBlocked(player) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()
	if now < (nextSlapAt[player] or 0) then
		return
	end
	nextSlapAt[player] = now + Config.cooldown

	Net.Event("SlapSwing"):FireAllClients(character)
	task.delay(Config.hitDelay, hit, character)
end

local function watchTool(tool: Instance)
	if tool:IsA("Tool") then
		tool.Activated:Connect(function()
			onActivated(tool)
		end)
	end
end

local function watchPlayer(player: Player)
	local function tag(character: Model)
		CollectionService:AddTag(character, Config.targetTag)
	end
	player.CharacterAdded:Connect(tag)
	if player.Character then
		tag(player.Character)
	end
end

function SlapService.Init()
	Registry.Get("Items", "slap") -- falha cedo se o item do tapa sumir
end

function SlapService.Start()
	CollectionService:GetInstanceAddedSignal("SlapTool"):Connect(watchTool)
	for _, tool in CollectionService:GetTagged("SlapTool") do
		watchTool(tool)
	end

	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		nextSlapAt[player] = nil
	end)
end

return SlapService
