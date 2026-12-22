-- Comidas: sorteio, nascimento, movimento, conferência de força no E e fuga.
-- Cada comida é registrada no StackService como item capturável. Enquanto está solta no mundo
-- (livre no StackService), este serviço a move: selvagem (nasceu do sorteio e ocupa vaga do spawner)
-- ou fujona (caiu da pilha ou alguém tentou levantar sem força; corre até o prazo e escapa).
-- Quando alguém começa a pegá-la, ela para de andar. O movimento é feito aqui, no servidor:
-- o bloco fica ancorado e anda sobre o chão (raycast).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Foods)
local StackConfig = require(shared.Config.Stack)
local PlaceholderConfig = require(shared.Config.Placeholders)
local Registry = require(shared.Registry)
local Net = require(shared.Net)
local FoodRoll = require(script.Parent.Parent.FoodRoll)
local FoodSmoke = require(script.Parent.Parent.FoodSmoke)
local DebugService = require(script.Parent.DebugService)
local SlapService = require(script.Parent.SlapService)
local StackService = require(script.Parent.StackService)
local StatService = require(script.Parent.StatService)

type Behavior = { Step: (mob: any, memory: { [any]: any }, dt: number, world: any) -> Vector3? }

type Bounds = { center: Vector3, halfX: number, halfZ: number }

type Leg = { weld: Weld, hip: CFrame, side: number }

-- Estado de movimento de uma comida solta.
type Mob = {
	position: Vector3, -- ponto no chão, embaixo do bloco
	halfHeight: number, -- do chão ao centro do bloco
	margin: number, -- metade da largura: o bloco não passa da borda
	speed: number,
	blocked: boolean, -- o último passo foi barrado (borda, degrau ou sem chão)
	behaviors: { { module: Behavior, memory: { [any]: any } } },
	bounds: Bounds, -- onde ela pode andar
	fleeDistance: number?, -- fujona: foge de mais longe
	wanderSpeedFactor: number?, -- fujona: corre à toa mais rápido
	frozen: boolean, -- parada (alguém tentando levantar)
	chaseTime: number, -- segundos somados sendo perseguida
	lastChasedAt: number,
	legs: { Leg }?,
	legPhase: number,
}

type Food = {
	model: Model,
	root: BasePart,
	result: FoodRoll.Result,
	required: number, -- força exigida
	wild: boolean, -- ocupa uma vaga do spawner
	culprit: Player?, -- quem a deixou cair ou tentou levantar (fujonas)
	mob: Mob?,
	destroying: RBXScriptConnection,
}

local FoodService = {}

local escapedEvent = Instance.new("BindableEvent")
-- (food, culprit, posição): uma fujona não foi pega no prazo e escapou com fumaça.
-- culprit é quem a deixou cair (pode já ter saído do jogo).
FoodService.Escaped = escapedEvent.Event
local despawnedEvent = Instance.new("BindableEvent")
-- (food, posição): uma comida selvagem foi perseguida demais e sumiu com fumaça. Não é culpa de ninguém.
FoodService.Despawned = despawnedEvent.Event

local LABEL_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)

local foods: { [Instance]: Food } = {}
local aliveCount = 0 -- comidas selvagens (vagas ocupadas)
local folder: Folder
local rng = Random.new()
local roller
local behaviorModules: { [string]: Behavior } = {}
local struggles: { [Player]: { food: Food, character: Model } } = {}
local protectedFoods: { [Instance]: Player } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local AREA: Bounds = {
	center = Config.area.center,
	halfX = Config.area.size.X / 2,
	halfZ = Config.area.size.Y / 2,
}

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- Área ------------------------------------------------------------------------

local function clampTo(bounds: Bounds, position: Vector3, margin: number): Vector3
	local center = bounds.center
	local halfX = math.max(bounds.halfX - margin, 0)
	local halfZ = math.max(bounds.halfZ - margin, 0)
	return Vector3.new(
		math.clamp(position.X, center.X - halfX, center.X + halfX),
		position.Y,
		math.clamp(position.Z, center.Z - halfZ, center.Z + halfZ)
	)
end

local function clampToArea(position: Vector3, margin: number): Vector3
	return clampTo(AREA, position, margin)
end

local function isInside(bounds: Bounds, position: Vector3): boolean
	local offset = position - bounds.center
	return math.abs(offset.X) <= bounds.halfX and math.abs(offset.Z) <= bounds.halfZ
end

-- Ponto aleatório onde a comida pode andar (a área, ou o quadrado de uma fujona).
local function randomPoint(mob: Mob?): Vector3
	local bounds = if mob then mob.bounds else AREA
	return bounds.center
		+ Vector3.new(rng:NextNumber(-bounds.halfX, bounds.halfX), 0, rng:NextNumber(-bounds.halfZ, bounds.halfZ))
end

-- Ignora comidas, jogadores e itens soltos: o chão é o resto.
local function refreshRayFilter()
	local ignore: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	for _, name in { StackConfig.droppedFolder, PlaceholderConfig.folder, Config.smoke.folder } do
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
	-- Onde a comida pararia se tentasse ir até `position` (respeita a área dela).
	Clamp = function(mob: Mob, position: Vector3): Vector3
		return clampTo(mob.bounds, position, mob.margin)
	end,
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

-- Perninhas provisórias das fujonas: duas peças soldadas embaixo do bloco que balançam.
local function addLegs(food: Food, mob: Mob)
	local body = food.root
	local size = Config.runaway.legSize
	local legs = {}
	for _, side in { -1, 1 } do
		local leg = Instance.new("Part")
		leg.Name = "Leg"
		leg.Size = size
		leg.Color = Config.runaway.legColor
		leg.CanCollide = false
		leg.CanQuery = false
		leg.CanTouch = false
		leg.Massless = true
		leg.TopSurface = Enum.SurfaceType.Smooth
		leg.BottomSurface = Enum.SurfaceType.Smooth
		local hip = CFrame.new(side * body.Size.X / 4, -body.Size.Y / 2, 0)
		local weld = Instance.new("Weld")
		weld.Part0 = body
		weld.Part1 = leg
		weld.C0 = hip
		weld.C1 = CFrame.new(0, size.Y / 2, 0) -- gira pelo topo da perna
		leg.CFrame = body.CFrame * hip * weld.C1:Inverse()
		weld.Parent = leg
		leg.Parent = food.model
		table.insert(legs, { weld = weld, hip = hip, side = side })
	end
	mob.legs = legs
	mob.halfHeight = body.Size.Y / 2 + size.Y
end

local function removeLegs(mob: Mob)
	if mob.legs then
		for _, leg in mob.legs do
			if leg.weld.Part1 then
				leg.weld.Part1:Destroy()
			end
		end
		mob.legs = nil
	end
end

local function animateLegs(mob: Mob, dt: number, moving: boolean)
	local legs = mob.legs
	if not legs then
		return
	end
	mob.legPhase = if moving then mob.legPhase + dt * Config.runaway.legSwingSpeed else 0
	local angle = math.sin(mob.legPhase) * math.rad(Config.runaway.legSwing)
	for _, leg in legs do
		leg.weld.C0 = leg.hip * CFrame.Angles(angle * leg.side, 0, 0)
	end
end

-- Vida das comidas --------------------------------------------------------------

-- A comida deixou de ocupar vaga do spawner (pega, fujona ou destruída). Conta uma vez só.
local function leaveWild(food: Food)
	if food.wild then
		food.wild = false
		aliveCount -= 1
	end
end

local function stopMob(food: Food)
	local mob = food.mob
	if mob then
		removeLegs(mob)
		food.mob = nil
	end
end

local function forget(food: Food)
	if foods[food.model] ~= food then
		return
	end
	foods[food.model] = nil
	leaveWild(food)
	stopMob(food)
	protectedFoods[food.model] = nil
	food.destroying:Disconnect()
end

local function makeBehaviors(names: { string }): { { module: Behavior, memory: { [any]: any } } }
	local list = {}
	for _, name in names do
		table.insert(list, { module = behaviorModules[name], memory = {} })
	end
	return list
end

local function newMob(food: Food, ground: Vector3, bounds: Bounds, behaviorNames: { string }): Mob
	local body = food.root
	return {
		position = ground,
		halfHeight = body.Size.Y / 2,
		margin = math.max(body.Size.X, body.Size.Z) / 2,
		speed = food.result.food.speed,
		blocked = false,
		behaviors = makeBehaviors(behaviorNames),
		bounds = bounds,
		fleeDistance = nil,
		wanderSpeedFactor = nil,
		frozen = false,
		chaseTime = 0,
		lastChasedAt = 0,
		legs = nil,
		legPhase = 0,
	}
end

-- Põe o bloco de pé sobre o ponto do chão, virado para `direction` (ou mantendo o giro atual).
local function place(food: Food, mob: Mob, direction: Vector3?)
	local center = mob.position + Vector3.yAxis * mob.halfHeight
	if direction and direction.Magnitude > 1e-3 then
		food.model:PivotTo(CFrame.lookAt(center, center + direction))
	else
		local look = flat(food.model:GetPivot().LookVector)
		if look.Magnitude < 1e-3 then
			look = Vector3.new(0, 0, -1)
		end
		food.model:PivotTo(CFrame.lookAt(center, center + look))
	end
end

-- Some com fumaça. Devolve a posição, para os sinais.
local function vanish(food: Food): Vector3
	local position = food.root.Position
	FoodSmoke.Puff(position)
	forget(food)
	food.model:Destroy()
	return position
end

-- O prazo no chão acabou e ninguém pegou: escapa (chamado pelo StackService).
local function onExpire(item: PVInstance)
	local food = foods[item]
	if not food then
		item:Destroy()
		return
	end
	local culprit = food.culprit
	local position = vanish(food)
	escapedEvent:Fire(item, culprit, position)
end

-- Vira fujona: corre (fugindo de quem chegar perto) até o prazo do StackService acabar.
local function makeRunaway(food: Food, culprit: Player?)
	if foods[food.model] ~= food or StackService.GetItemState(food.model) ~= "free" then
		return
	end
	food.culprit = culprit
	leaveWild(food)

	local mob = food.mob
	if not mob then
		-- Veio da física (caiu da pilha): pousa no chão embaixo de onde está.
		local position = food.root.Position
		refreshRayFilter()
		local y = groundAt(position, position.Y, Config.groundSearch, Config.groundSearch)
		if not y then
			-- Caiu do mapa: conta como escape.
			local where = vanish(food)
			escapedEvent:Fire(food.model, culprit, where)
			return
		end
		for _, part in food.model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
			end
		end
		local ground = Vector3.new(position.X, y, position.Z)
		local radius = Config.runaway.roamRadius
		local bounds = if isInside(AREA, ground) then AREA else { center = ground, halfX = radius, halfZ = radius }
		mob = newMob(food, ground, bounds, Config.runaway.behaviors)
		food.mob = mob
		food.model.Parent = folder
	end

	local current = mob :: Mob
	current.behaviors = makeBehaviors(Config.runaway.behaviors)
	current.fleeDistance = Config.runaway.fleeDistance
	current.wanderSpeedFactor = Config.runaway.wanderSpeedFactor
	current.frozen = false
	if not current.legs then
		addLegs(food, current)
	end
	place(food, current, nil)
end

-- Põe a comida no mundo, de pé sobre `ground` (ponto no chão). Nasce selvagem.
local function spawnFood(result: FoodRoll.Result, ground: Vector3): Model
	local model = createModel(result)
	local body = model.PrimaryPart :: BasePart
	model:PivotTo(CFrame.new(ground + Vector3.yAxis * body.Size.Y / 2) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	model.Parent = folder

	local food: Food
	food = {
		model = model,
		root = body,
		result = result,
		required = FoodRoll.RequiredStrength(result),
		wild = true,
		culprit = nil,
		mob = nil,
		destroying = model.Destroying:Connect(function()
			forget(food)
		end),
	}
	food.mob = newMob(food, ground, AREA, result.food.behaviors)
	foods[model] = food
	aliveCount += 1

	StackService.AddCapturable(model, {
		name = describe(result),
		captureSeconds = result.rarity.captureSeconds,
		canCapture = function(player: Player)
			-- Quem está tentando levantar não começa outra captura; a comida dele fica protegida.
			if struggles[player] or protectedFoods[model] then
				return false
			end
			-- Só força é conferida; velocidade é física (quem não alcança, não pega).
			if StatService.Get(player, "strength") >= food.required then
				return true
			end
			FoodService.StartStruggle(player, food)
			return false, Config.messages.noStrength
		end,
		onExpire = onExpire,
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

-- Sem força para levantar --------------------------------------------------------

local function endStruggle(player: Player, struggle: { food: Food, character: Model })
	if struggles[player] ~= struggle then
		return
	end
	struggles[player] = nil
	local food = struggle.food
	if protectedFoods[food.model] == player then
		protectedFoods[food.model] = nil
	end
	if struggle.character.Parent then
		struggle.character:SetAttribute(Config.struggle.attribute, nil)
	end
	if foods[food.model] == food and StackService.GetItemState(food.model) == "free" then
		-- Depois da tentativa ela sai correndo e passa a ter prazo para escapar.
		StackService.MarkDropped(food.model)
		makeRunaway(food, player)
	elseif food.mob then
		food.mob.frozen = false
	end
end

-- Toca a tentativa de levantar; durante ela ninguém bate nele nem pega a comida (se protect).
function FoodService.StartStruggle(player: Player, food: Food)
	local character = player.Character
	if not character or struggles[player] then
		return
	end
	local struggle = { food = food, character = character }
	struggles[player] = struggle
	if Config.struggle.protect then
		protectedFoods[food.model] = player
	end
	if food.mob then
		food.mob.frozen = true
	end
	character:SetAttribute(Config.struggle.attribute, true)
	Net.Event("FoodStruggle"):FireAllClients(character, Config.struggle.seconds)
	task.delay(Config.struggle.seconds, endStruggle, player, struggle)
end

local function isStruggling(player: Player): boolean
	return struggles[player] ~= nil
end

-- Morte, respawn ou saída no meio da tentativa: encerra na hora.
local function finishStruggleOf(player: Player)
	local struggle = struggles[player]
	if struggle then
		endStruggle(player, struggle)
	end
end

-- Movimento ---------------------------------------------------------------------

local function isFree(food: Food): boolean
	return food.model.Parent == folder and StackService.GetItemState(food.model) == "free"
end

-- Devolve se andou.
local function step(food: Food, mob: Mob, dt: number): boolean
	local velocity: Vector3? = nil
	for _, behavior in mob.behaviors do
		velocity = behavior.module.Step(mob, behavior.memory, dt, world)
		if velocity then
			break
		end
	end
	mob.blocked = false
	if not velocity or velocity.Magnitude < 1e-3 then
		return false
	end

	local wanted = mob.position + flat(velocity) * dt
	local target = clampTo(mob.bounds, wanted, mob.margin)
	if (target - wanted).Magnitude > 1e-4 then
		mob.blocked = true
	end
	-- Só sobe ou desce degraus baixos; sem chão (buraco, borda do mapa) não anda.
	local y = groundAt(target, mob.position.Y, Config.maxStepHeight, Config.maxStepHeight)
	if not y then
		mob.blocked = true
		return false
	end
	local ground = Vector3.new(target.X, y, target.Z)
	local direction = flat(ground - mob.position)
	if direction.Magnitude < 1e-4 then
		return false
	end
	mob.position = ground
	place(food, mob, direction)
	return true
end

-- Selvagem perseguida por tempo demais some, para não lotar o mapa.
local function updateChase(food: Food, mob: Mob, dt: number): boolean
	local chase = Config.chase
	if nearestPlayer(mob.position, chase.radius) then
		mob.chaseTime += dt
		mob.lastChasedAt = world.now
	elseif world.now - mob.lastChasedAt >= chase.resetSeconds then
		mob.chaseTime = 0
	end
	if mob.chaseTime >= chase.despawnSeconds then
		local model = food.model
		local position = vanish(food)
		despawnedEvent:Fire(model, position)
		return true
	end
	return false
end

local function onHeartbeat(dt: number)
	if next(foods) == nil then
		return
	end
	world.now = os.clock()
	refreshRayFilter()
	for _, food in foods do
		local mob = food.mob
		if not mob then
			continue
		end
		if not isFree(food) then
			-- Alguém começou a pegar: para de andar e a vaga do spawner é reposta.
			stopMob(food)
			leaveWild(food)
		elseif not mob.frozen then
			if food.wild and updateChase(food, mob, dt) then
				continue
			end
			local moved = step(food, mob, dt)
			animateLegs(mob, dt, moved)
		end
	end
end

-- Comida que caiu da pilha (tapa, falha, morte, saída): voa um instante e sai correndo.
local function onDropped(player: Player, items: { Instance })
	for _, item in items do
		local food = foods[item]
		if food then
			stopMob(food)
			leaveWild(food)
			food.culprit = player
			task.delay(Config.runaway.landDelay, function()
				-- Se alguém está tentando levantá-la agora, a tentativa decide quando ela corre.
				if foods[item] == food and not food.mob and not protectedFoods[item] then
					makeRunaway(food, food.culprit)
				end
			end)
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

-- Apaga todas as comidas que ninguém está segurando (selvagens, fujonas e caídas).
function FoodService.ClearAll()
	for model, food in foods do
		if StackService.GetItemState(model) == "free" then
			forget(food)
			model:Destroy()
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
	-- Derruba a pilha do próprio jogador: as comidas caem e saem correndo.
	DebugService.RegisterAction("foods.dropStack", function(player)
		StackService.DropStack(player)
	end)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			humanoid.Died:Connect(function()
				finishStruggleOf(player)
			end)
		end
	end)
	player.CharacterRemoving:Connect(function()
		finishStruggleOf(player)
	end)
end

function FoodService.Init()
	-- Cada comportamento citado por uma comida (ou pelas fujonas) precisa existir e seguir o contrato.
	local behaviorFolder = script.Parent.Parent:WaitForChild("FoodBehaviors")
	local function load(owner: string, name: string)
		if not behaviorModules[name] then
			local module = behaviorFolder:FindFirstChild(name)
			assert(module and module:IsA("ModuleScript"), `{owner}: comportamento "{name}" não existe`)
			local behavior = (require :: any)(module)
			assert(type(behavior.Step) == "function", `Comportamento "{name}" sem função Step`)
			behaviorModules[name] = behavior
		end
	end
	for foodId, food in Registry.GetAll("Foods") do
		assert(#food.behaviors > 0, `Foods/{foodId}: sem comportamento`)
		for _, name in food.behaviors do
			load(`Foods/{foodId}`, name)
		end
	end
	for _, name in Config.runaway.behaviors do
		load("Config.Foods.runaway", name)
	end

	-- Quem tenta levantar sem força não dá tapa e, com a proteção ligada, também não leva.
	SlapService.AddBlocker(isStruggling)
	SlapService.AddTargetGuard(function(target: Model)
		local player = Players:GetPlayerFromCharacter(target)
		return Config.struggle.protect and player ~= nil and struggles[player] ~= nil
	end)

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
	StackService.Dropped:Connect(onDropped)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(finishStruggleOf)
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
