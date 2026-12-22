-- Comidas soltas no mapa: sorteio, nascimento, movimento e conferência de força no E.
-- Cada comida é registrada no StackService como item capturável. Quando alguém começa a pegá-la,
-- ela deixa de ser deste serviço: para de andar e o spawner repõe a vaga.
-- O movimento é feito aqui, no servidor: o bloco fica ancorado e anda sobre o chão (raycast).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Foods)
local StackConfig = require(shared.Config.Stack)
local PlaceholderConfig = require(shared.Config.Placeholders)
local Registry = require(shared.Registry)
local FoodRoll = require(script.Parent.Parent.FoodRoll)
local DebugService = require(script.Parent.DebugService)
local StackService = require(script.Parent.StackService)
local StatService = require(script.Parent.StatService)

type Behavior = { Step: (mob: any, memory: { [any]: any }, dt: number, world: any) -> Vector3? }

type Mob = {
	model: Model,
	root: BasePart,
	result: FoodRoll.Result,
	position: Vector3, -- ponto no chão, embaixo do bloco
	halfHeight: number,
	margin: number, -- metade da largura: o bloco não passa da borda da área
	speed: number,
	blocked: boolean, -- o último passo foi barrado (borda, degrau ou sem chão)
	behaviors: { { module: Behavior, memory: { [any]: any } } },
	destroying: RBXScriptConnection,
}

local FoodService = {}

local LABEL_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)

local mobs: { [Model]: Mob } = {}
local aliveCount = 0
local folder: Folder
local rng = Random.new()
local roller
local behaviorModules: { [string]: Behavior } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- Área ------------------------------------------------------------------------

local function clampToArea(position: Vector3, margin: number): Vector3
	local center, size = Config.area.center, Config.area.size
	local halfX = math.max(size.X / 2 - margin, 0)
	local halfZ = math.max(size.Y / 2 - margin, 0)
	return Vector3.new(
		math.clamp(position.X, center.X - halfX, center.X + halfX),
		position.Y,
		math.clamp(position.Z, center.Z - halfZ, center.Z + halfZ)
	)
end

local function randomPoint(): Vector3
	local center, size = Config.area.center, Config.area.size
	return center + Vector3.new(rng:NextNumber(-size.X / 2, size.X / 2), 0, rng:NextNumber(-size.Y / 2, size.Y / 2))
end

-- Ignora comidas, jogadores e itens soltos: o chão é o resto.
local function refreshRayFilter()
	local ignore: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	for _, name in { StackConfig.droppedFolder, PlaceholderConfig.folder } do
		local other = workspace:FindFirstChild(name)
		if other then
			table.insert(ignore, other)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
end

-- Altura do chão em (x, z), procurando de `above` até `below` studs em torno de referenceY.
local function groundAt(position: Vector3, referenceY: number, above: number, below: number): number?
	local origin = Vector3.new(position.X, referenceY + above, position.Z)
	local hit = workspace:Raycast(origin, Vector3.yAxis * -(above + below), rayParams)
	return if hit then hit.Position.Y else nil
end

local function findSpawnPoint(): Vector3?
	for _ = 1, Config.spawnAttempts do
		local point = randomPoint()
		local y = groundAt(point, Config.area.center.Y, Config.groundSearch, Config.groundSearch)
		if y then
			return Vector3.new(point.X, y, point.Z)
		end
	end
	return nil
end

local function nearestPlayer(position: Vector3, radius: number): Vector3?
	local best, bestDistance = nil, radius
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 then
			local distance = flat(root.Position - position).Magnitude
			if distance <= bestDistance then
				best, bestDistance = root.Position, distance
			end
		end
	end
	return best
end

local world = {
	now = 0,
	rng = rng,
	config = Config,
	RandomPoint = randomPoint,
	NearestPlayer = nearestPlayer,
}

-- Modelo provisório -------------------------------------------------------------

local function describe(result: FoodRoll.Result): string
	return `{result.food.name} {result.tier.name} ({result.size.name})`
end

local function makeLabel(body: BasePart, result: FoodRoll.Result)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Adornee = body
	gui.Size = UDim2.fromOffset(220, 48)
	gui.StudsOffsetWorldSpace = Vector3.new(0, body.Size.Y / 2 + Config.labelHeight, 0)
	gui.MaxDistance = Config.labelMaxDistance
	gui.LightInfluence = 0

	local function line(name: string, text: string, color: Color3, y: number, size: number)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.Text = text
		label.BackgroundTransparency = 1
		label.FontFace = LABEL_FONT
		label.TextSize = size
		label.TextColor3 = color
		label.Position = UDim2.fromScale(0, y)
		label.Size = UDim2.fromScale(1, 0.5)
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Thickness = 2
		stroke.Parent = label
		label.Parent = gui
	end
	line("Name", result.food.name, Color3.new(1, 1, 1), 0, 20)
	line("Details", `{result.tier.name} · {result.size.name}`, result.tier.color or Color3.new(1, 1, 1), 0.5, 14)
	gui.Parent = body
end

local function createModel(result: FoodRoll.Result): Model
	local model = Instance.new("Model")
	model.Name = result.food.name

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Config.bodySize * result.size.scale
	body.Color = result.tier.color or result.food.color
	body.Anchored = true
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
	body.Parent = model
	model.PrimaryPart = body
	makeLabel(body, result)

	local names = Config.attributes
	model:SetAttribute(names.food, result.food.id)
	model:SetAttribute(names.rarity, result.rarity.id)
	model:SetAttribute(names.tier, result.tier.id)
	model:SetAttribute(names.size, result.size.id)
	model:SetAttribute(names.value, FoodRoll.Value(result))
	model:SetAttribute(names.strength, FoodRoll.RequiredStrength(result))
	return model
end

-- Vida das comidas --------------------------------------------------------------

-- A comida deixou de ser nossa (foi pega, sumiu ou foi limpa): libera a vaga uma única vez.
local function release(mob: Mob)
	if mobs[mob.model] ~= mob then
		return
	end
	mobs[mob.model] = nil
	aliveCount -= 1
	mob.destroying:Disconnect()
end

-- Põe a comida no mundo, de pé sobre `ground` (ponto no chão).
local function spawnFood(result: FoodRoll.Result, ground: Vector3): Model
	local model = createModel(result)
	local body = model.PrimaryPart :: BasePart
	local margin = math.max(body.Size.X, body.Size.Z) / 2
	local halfHeight = body.Size.Y / 2
	model:PivotTo(CFrame.new(ground + Vector3.yAxis * halfHeight) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	model.Parent = folder

	local behaviors = {}
	for _, name in result.food.behaviors do
		table.insert(behaviors, { module = behaviorModules[name], memory = {} })
	end
	local mob: Mob
	mob = {
		model = model,
		root = body,
		result = result,
		position = ground,
		halfHeight = halfHeight,
		margin = margin,
		speed = result.food.speed,
		blocked = false,
		behaviors = behaviors,
		destroying = model.Destroying:Connect(function()
			release(mob)
		end),
	}
	mobs[model] = mob
	aliveCount += 1

	local required = FoodRoll.RequiredStrength(result)
	StackService.AddCapturable(model, {
		name = describe(result),
		captureSeconds = result.rarity.captureSeconds,
		-- Só força é conferida; velocidade é física (quem não alcança, não pega).
		canCapture = function(player: Player)
			if StatService.Get(player, "strength") >= required then
				return true
			end
			return false, Config.messages.noStrength
		end,
	})
	return model
end

local function spawnRolled(): Model?
	local ground = findSpawnPoint()
	if not ground then
		return nil
	end
	return spawnFood(roller:Roll(rng, os.clock()), ground)
end

-- Movimento ---------------------------------------------------------------------

local function isFree(mob: Mob): boolean
	return mob.model.Parent == folder and StackService.GetItemState(mob.model) == "free"
end

local function step(mob: Mob, dt: number)
	local velocity: Vector3? = nil
	for _, behavior in mob.behaviors do
		velocity = behavior.module.Step(mob, behavior.memory, dt, world)
		if velocity then
			break
		end
	end
	mob.blocked = false
	if not velocity or velocity.Magnitude < 1e-3 then
		return
	end

	local wanted = mob.position + flat(velocity) * dt
	local target = clampToArea(wanted, mob.margin)
	if (target - wanted).Magnitude > 1e-4 then
		mob.blocked = true
	end
	-- Só sobe ou desce degraus baixos; sem chão (buraco, borda do mapa) não anda.
	local y = groundAt(target, mob.position.Y, Config.maxStepHeight, Config.maxStepHeight)
	if not y then
		mob.blocked = true
		return
	end
	local ground = Vector3.new(target.X, y, target.Z)
	local direction = flat(ground - mob.position)
	mob.position = ground
	local center = ground + Vector3.yAxis * mob.halfHeight
	if direction.Magnitude > 1e-3 then
		mob.model:PivotTo(CFrame.lookAt(center, center + direction))
	else
		mob.model:PivotTo(mob.model:GetPivot().Rotation + center)
	end
end

local function onHeartbeat(dt: number)
	if next(mobs) == nil then
		return
	end
	world.now = os.clock()
	refreshRayFilter()
	for _, mob in mobs do
		if isFree(mob) then
			step(mob, dt)
		else
			release(mob) -- alguém começou a pegar: para de andar e a vaga é reposta
		end
	end
end

-- API -----------------------------------------------------------------------------

-- Valor (dinheiro) de uma comida, para a base. Lê o que foi calculado ao nascer.
function FoodService.GetValue(item: Instance): number?
	local value = item:GetAttribute(Config.attributes.value)
	return if type(value) == "number" then value else nil
end

function FoodService.GetRequiredStrength(item: Instance): number?
	local value = item:GetAttribute(Config.attributes.strength)
	return if type(value) == "number" then value else nil
end

-- Calcula valor e força de uma combinação de ids, sem criar nada.
function FoodService.Compute(foodId: string, tierId: string, sizeId: string): (number, number)
	local food = Registry.Get("Foods", foodId)
	local result = {
		food = food,
		rarity = Registry.Get("Rarities", food.rarity),
		tier = Registry.Get("Tiers", tierId),
		size = Registry.Get("Sizes", sizeId),
	}
	return FoodRoll.Value(result), FoodRoll.RequiredStrength(result)
end

function FoodService.ClearAll()
	for model in mobs do
		model:Destroy()
	end
	-- Comidas caídas no chão (ninguém segurando) também saem.
	local dropped = workspace:FindFirstChild(StackConfig.droppedFolder)
	if dropped then
		for _, item in dropped:GetChildren() do
			if item:GetAttribute(Config.attributes.food) and StackService.GetItemState(item) == "free" then
				item:Destroy()
			end
		end
	end
end

-- Debug -----------------------------------------------------------------------------

local function isId(category: string, value: any): boolean
	return type(value) == "string" and #value <= 64 and Registry.GetAll(category)[value] ~= nil
end

local function debugSpawn(player: Player, foodId: any, tierId: any, sizeId: any)
	if not (isId("Foods", foodId) and isId("Tiers", tierId) and isId("Sizes", sizeId)) then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local food = Registry.Get("Foods", foodId)
	local result = {
		food = food,
		rarity = Registry.Get("Rarities", food.rarity),
		tier = Registry.Get("Tiers", tierId),
		size = Registry.Get("Sizes", sizeId),
	}
	-- À frente do jogador, mas sempre dentro da área.
	local margin = math.max(Config.bodySize.X, Config.bodySize.Z) * result.size.scale / 2
	local point = clampToArea(root.Position + flat(root.CFrame.LookVector) * Config.debugSpawnDistance, margin)
	refreshRayFilter()
	local y = groundAt(point, root.Position.Y, Config.groundSearch, Config.groundSearch)
	if y then
		spawnFood(result, Vector3.new(point.X, y, point.Z))
	end
end

local function percentLine(title: string, counts: { [any]: number }, definitions: { any }, total: number): string
	local parts = {}
	for _, definition in definitions do
		table.insert(parts, `{definition.name} {string.format("%.2f", (counts[definition] or 0) / total * 100)}%`)
	end
	return `{title}: {table.concat(parts, " | ")}`
end

local function sorted(category: string): { any }
	local list = {}
	for _, definition in Registry.GetAll(category) do
		table.insert(list, definition)
	end
	table.sort(list, function(a, b)
		if (a.order or 0) ~= (b.order or 0) then
			return (a.order or 0) < (b.order or 0)
		end
		return a.id < b.id
	end)
	return list
end

-- Roda o sorteio puro (sem proteção contra azar) e imprime a distribuição no Output do servidor.
local function simulate()
	local simulation = FoodRoll.new(FoodService.Definitions())
	local simRng = Random.new()
	local total = Config.simulateRolls
	local counts = { rarity = {}, food = {}, tier = {}, size = {} }
	for _ = 1, total do
		local result = simulation:Roll(simRng)
		for key, bucket in counts do
			local definition = (result :: any)[key]
			bucket[definition] = (bucket[definition] or 0) + 1
		end
	end
	local foods = sorted("Foods")
	table.sort(foods, function(a, b)
		local ra, rb = Registry.Get("Rarities", a.rarity).order, Registry.Get("Rarities", b.rarity).order
		if ra ~= rb then
			return ra < rb
		end
		return a.id < b.id
	end)
	print(`[Comidas] Simulação de {total} sorteios`)
	print(percentLine("Raridade", counts.rarity, sorted("Rarities"), total))
	print(percentLine("Comida", counts.food, foods, total))
	print(percentLine("Tier", counts.tier, sorted("Tiers"), total))
	print(percentLine("Tamanho", counts.size, sorted("Sizes"), total))
end

function FoodService.Definitions(): { [string]: { [string]: any } }
	return {
		Rarities = Registry.GetAll("Rarities"),
		Foods = Registry.GetAll("Foods"),
		Tiers = Registry.GetAll("Tiers"),
		Sizes = Registry.GetAll("Sizes"),
	}
end

local function registerDebugActions()
	DebugService.RegisterAction("foods.spawn", debugSpawn)
	DebugService.RegisterAction("foods.clear", function()
		FoodService.ClearAll()
	end)
	DebugService.RegisterAction("foods.simulate", function()
		simulate()
	end)
end

function FoodService.Init()
	-- Cada comportamento citado por uma comida precisa existir e seguir o contrato.
	local behaviorFolder = script.Parent.Parent:WaitForChild("FoodBehaviors")
	for foodId, food in Registry.GetAll("Foods") do
		assert(#food.behaviors > 0, `Foods/{foodId}: sem comportamento`)
		for _, name in food.behaviors do
			if not behaviorModules[name] then
				local module = behaviorFolder:FindFirstChild(name)
				assert(module and module:IsA("ModuleScript"), `Foods/{foodId}: comportamento "{name}" não existe`)
				local behavior = (require :: any)(module)
				assert(type(behavior.Step) == "function", `Comportamento "{name}" sem função Step`)
				behaviorModules[name] = behavior
			end
		end
	end

	local pity = nil
	if Config.pity.enabled then
		pity = { seconds = Config.pity.seconds, minRarityOrder = Registry.Get("Rarities", Config.pity.minRarity).order }
	end
	roller = FoodRoll.new(FoodService.Definitions(), pity)
	registerDebugActions()
end

function FoodService.Start()
	folder = Instance.new("Folder")
	folder.Name = Config.folder
	folder.Parent = workspace
	refreshRayFilter()
	RunService.Heartbeat:Connect(onHeartbeat)
	if not Config.enabled then
		return -- sem nascimento automático; o debug ainda pode criar comidas
	end

	-- Enche a área e depois repõe uma por vez, no intervalo.
	for _ = 1, Config.maxAlive do
		spawnRolled()
	end
	while true do
		task.wait(Config.spawnInterval)
		if aliveCount < Config.maxAlive then
			refreshRayFilter()
			spawnRolled()
		end
	end
end

return FoodService
