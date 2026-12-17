-- Pilha: o que cada jogador carrega, o limite dela, a captura (minigame) e a comida no chão.
-- Qualquer sistema registra um "item capturável" com AddCapturable (hoje os blocos de teste,
-- depois as comidas) e escuta Captured, Dropped e Expired. O minigame roda no cliente
-- (BalanceController); aqui o servidor reserva o item e confere o resultado.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Stack)
local BalanceConfig = require(shared.Config.Balance)
local Net = require(shared.Net)
local DebugService = require(script.Parent.DebugService)
local SlapService = require(script.Parent.SlapService)

export type CaptureOptions = {
	name: string?, -- texto do prompt (ex.: nome da comida)
	captureSeconds: number?, -- duração do minigame; nil = padrão de Config/Balance
	-- Chamado antes do minigame: false nega a captura (ex.: falta de força). A mensagem é opcional.
	canCapture: ((player: Player, item: PVInstance) -> (boolean, string?))?,
	droppedLifetime: number?, -- segundos no chão até sumir; nil = padrão de Config/Stack
	-- Chamado quando o prazo no chão acaba (ex.: fumaça). Deve destruir o item; se não, o serviço destrói.
	onExpire: ((item: PVInstance) -> ())?,
}

type PartState = { CanCollide: boolean, CanQuery: boolean, CanTouch: boolean, Massless: boolean }

type Entry = {
	item: PVInstance,
	root: BasePart,
	parts: { [BasePart]: PartState },
	height: number,
	prompt: ProximityPrompt,
	options: CaptureOptions,
	state: "free" | "reserved" | "stacked",
	holder: Player?,
	weld: Weld?,
	dropped: boolean, -- já caiu de uma pilha (some depois de um tempo)
	expiresAt: number, -- os.clock() em que some, se estiver no chão
	expireToken: number, -- muda a cada captura, para invalidar o sumiço agendado
	connections: { RBXScriptConnection },
}

type Session = {
	id: number,
	entry: Entry,
	character: Model,
	startedAt: number,
	captureSeconds: number,
}

local StackService = {}

local capturedEvent = Instance.new("BindableEvent")
-- (player, item): o item entrou na pilha.
StackService.Captured = capturedEvent.Event
local droppedEvent = Instance.new("BindableEvent")
-- (player, { item }): itens que saíram do jogador e caíram no chão (pilha ou item do minigame perdido).
StackService.Dropped = droppedEvent.Event
local expiredEvent = Instance.new("BindableEvent")
-- (item): ninguém pegou a tempo; o item é destruído logo depois.
StackService.Expired = expiredEvent.Event

local entries: { [Instance]: Entry } = {}
local stacks: { [Player]: { Entry } } = {}
local sessions: { [Player]: Session } = {}
local limitBonus: { [Player]: { [string]: number } } = {}
local nextSessionId = 0

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function notify(player: Player, text: string)
	if player.Parent == Players then
		Net.Event("StackNotice"):FireClient(player, text)
	end
end

local function getRoot(character: Model?): BasePart?
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function isAlive(character: Model?): boolean
	if not character or not character.Parent then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and getRoot(character) ~= nil
end

local function getStack(player: Player): { Entry }
	local stack = stacks[player]
	if not stack then
		stack = {}
		stacks[player] = stack
	end
	return stack
end

local function getFolder(parent: Instance, name: string): Folder
	local folder = parent:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
	end
	return folder :: Folder
end

-- Limite --------------------------------------------------------------------

local function rawBonus(player: Player): number
	local total = 0
	for _, value in limitBonus[player] or {} do
		total += value
	end
	return total
end

function StackService.GetLimit(player: Player): number
	return math.clamp(Config.limit.base + rawBonus(player), Config.limit.minimum, Config.limit.maximum)
end

function StackService.GetCount(player: Player): number
	return #(stacks[player] or {})
end

local function refreshAttributes(player: Player)
	if player.Parent == Players then
		player:SetAttribute(Config.limitAttribute, StackService.GetLimit(player))
		player:SetAttribute(Config.countAttribute, StackService.GetCount(player))
	end
end

-- Visual: itens presos à frente do personagem ------------------------------

local function setCarried(entry: Entry, carried: boolean)
	for part, original in entry.parts do
		if carried then
			part.Anchored = false
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
		else
			part.CanCollide = original.CanCollide
			part.CanQuery = original.CanQuery
			part.CanTouch = original.CanTouch
			part.Massless = original.Massless
		end
	end
end

local function slotOffset(stack: { Entry }, index: number, entry: Entry): CFrame
	local below = 0
	for i = 1, index - 1 do
		below += stack[i].height + Config.gap
	end
	return Config.holdOffset * CFrame.new(0, below + entry.height / 2, 0)
end

local function attach(entry: Entry, character: Model, offset: CFrame)
	local root = getRoot(character) :: BasePart
	if entry.weld then
		entry.weld:Destroy()
	end
	setCarried(entry, true)
	entry.item:PivotTo(root.CFrame * offset)
	entry.item.Parent = getFolder(character, "Stack")
	local weld = Instance.new("Weld")
	weld.Name = "StackWeld"
	weld.Part0 = root
	weld.Part1 = entry.root
	weld.C0 = offset
	weld.Parent = entry.root
	entry.weld = weld
end

local function detach(entry: Entry)
	if entry.weld then
		entry.weld:Destroy()
		entry.weld = nil
	end
	setCarried(entry, false)
end

-- Reposiciona a pilha (e o item do minigame, que fica no topo) depois de mudar.
local function restack(player: Player)
	local stack = getStack(player)
	local session = sessions[player]
	local character = player.Character
	if not getRoot(character) then
		return
	end
	for index, entry in stack do
		if entry.weld then
			entry.weld.C0 = slotOffset(stack, index, entry)
		end
	end
	if session and session.entry.weld then
		session.entry.weld.C0 = slotOffset(stack, #stack + 1, session.entry)
	end
end

-- Chão ----------------------------------------------------------------------

-- Agenda o sumiço para o prazo em entry.expiresAt (marcado quando caiu). Um minigame no meio
-- não renova o prazo: se ele já passou, o item some assim que a captura termina sem vitória.
local function scheduleExpiry(entry: Entry)
	entry.expireToken += 1
	local token = entry.expireToken
	task.delay(math.max(0, entry.expiresAt - os.clock()), function()
		if entries[entry.item] == entry and entry.expireToken == token and entry.state == "free" then
			expiredEvent:Fire(entry.item)
			local onExpire = entry.options.onExpire
			if onExpire then
				local ok, err = pcall(onExpire, entry.item)
				if not ok then
					warn(`onExpire falhou: {err}`)
				end
			end
			if entries[entry.item] == entry then
				entry.item:Destroy() -- o Destroying limpa o registro
			end
		end
	end)
end

-- Passa a tratar o item como comida derrubada (some no prazo), sem mexer nele.
-- Ex.: comida que alguém tentou levantar sem força. Se já estava derrubada, o prazo não renova.
function StackService.MarkDropped(item: Instance)
	local entry = entries[item]
	if not entry or entry.state ~= "free" or entry.dropped then
		return
	end
	entry.dropped = true
	entry.expiresAt = os.clock() + (entry.options.droppedLifetime or Config.droppedLifetime)
	scheduleExpiry(entry)
end

local function makeFree(entry: Entry)
	entry.state = "free"
	entry.holder = nil
	entry.prompt.Enabled = true
end

-- No primeiro instante o item não colide com quem o soltou, para não cair dentro dele.
local function ignoreCollisions(entry: Entry, character: Model?)
	if not character then
		return
	end
	local constraints = {}
	for _, characterPart in character:GetDescendants() do
		if characterPart:IsA("BasePart") then
			for part in entry.parts do
				local constraint = Instance.new("NoCollisionConstraint")
				constraint.Part0 = part
				constraint.Part1 = characterPart
				constraint.Parent = part
				table.insert(constraints, constraint)
			end
		end
	end
	task.delay(Config.dropNoCollideSeconds, function()
		for _, constraint in constraints do
			constraint:Destroy()
		end
	end)
end

-- Solta o item no chão com física, de onde ele estiver, disponível para qualquer um.
-- Se já era comida derrubada, mantém o prazo original de sumir.
local function dropToGround(entry: Entry, character: Model?, impulse: { up: number, side: number })
	detach(entry)
	entry.item.Parent = getFolder(workspace, Config.droppedFolder)
	for part in entry.parts do
		part.Anchored = false
	end
	ignoreCollisions(entry, character)
	pcall(function()
		entry.root:SetNetworkOwner(nil)
	end)
	local angle = math.random() * math.pi * 2
	local side = impulse.side * math.random()
	entry.root.AssemblyLinearVelocity = Vector3.new(math.cos(angle) * side, impulse.up, math.sin(angle) * side)
	if not entry.dropped then
		entry.dropped = true
		entry.expiresAt = os.clock() + (entry.options.droppedLifetime or Config.droppedLifetime)
	end
	makeFree(entry)
	scheduleExpiry(entry)
end

-- Pilha ---------------------------------------------------------------------

local function pushToStack(player: Player, entry: Entry)
	local stack = getStack(player)
	table.insert(stack, entry)
	entry.state = "stacked"
	entry.holder = player
	entry.dropped = false
	entry.expireToken += 1 -- cancela o sumiço
	entry.prompt.Enabled = false
	if not entry.weld and player.Character then
		attach(entry, player.Character, slotOffset(stack, #stack, entry))
	end
	restack(player)
	refreshAttributes(player)
	capturedEvent:Fire(player, entry.item)
end

local function removeFromStack(player: Player, entry: Entry)
	local stack = getStack(player)
	local index = table.find(stack, entry)
	if index then
		table.remove(stack, index)
		restack(player)
		refreshAttributes(player)
	end
end

-- Derruba a pilha inteira no chão. Não mexe no item do minigame (use CancelCapture).
function StackService.DropStack(player: Player)
	local stack = stacks[player]
	if not stack or #stack == 0 then
		return
	end
	stacks[player] = {}
	local items = {}
	for _, entry in stack do
		dropToGround(entry, player.Character, Config.stackImpulse)
		table.insert(items, entry.item)
	end
	restack(player)
	refreshAttributes(player)
	droppedEvent:Fire(player, items)
end

-- Se o limite caiu abaixo do que ele carrega, aplica a regra de Config.overLimit.
local function enforceLimit(player: Player)
	if Config.overLimit ~= "drop" then
		return
	end
	local stack = getStack(player)
	local limit = StackService.GetLimit(player)
	if #stack <= limit then
		return
	end
	local items = {}
	while #stack > limit do
		local entry = table.remove(stack) :: Entry
		dropToGround(entry, player.Character, Config.stackImpulse)
		table.insert(items, entry.item)
	end
	restack(player)
	refreshAttributes(player)
	droppedEvent:Fire(player, items)
end

function StackService.GetLimitBonus(player: Player, source: string): number
	assert(table.find(Config.limit.sources, source), `Origem de limite desconhecida: {source}`)
	return (limitBonus[player] or {})[source] or 0
end

-- Define a parte de uma origem (ex.: upgrades). Ajusta para o total ficar entre o mínimo e o máximo.
function StackService.SetLimitBonus(player: Player, source: string, value: number)
	assert(table.find(Config.limit.sources, source), `Origem de limite desconhecida: {source}`)
	assert(isFiniteNumber(value), `Valor de limite inválido: {value}`)
	local bonuses = limitBonus[player]
	if not bonuses then
		bonuses = {}
		limitBonus[player] = bonuses
	end
	local others = rawBonus(player) - (bonuses[source] or 0)
	value = math.clamp(math.floor(value), Config.limit.minimum - Config.limit.base - others, Config.limit.maximum - Config.limit.base - others)
	bonuses[source] = if value ~= 0 then value else nil
	refreshAttributes(player)
	enforceLimit(player)
end

function StackService.AddLimitBonus(player: Player, source: string, amount: number)
	StackService.SetLimitBonus(player, source, StackService.GetLimitBonus(player, source) + amount)
end

function StackService.GetStack(player: Player): { PVInstance }
	local items = {}
	for _, entry in stacks[player] or {} do
		table.insert(items, entry.item)
	end
	return items
end

-- Captura (minigame) ----------------------------------------------------------

function StackService.IsCapturing(player: Player): boolean
	return sessions[player] ~= nil
end

-- Fecha a sessão. "won" põe o item na pilha; o resto derruba o item ali mesmo, como comida derrubada.
local function endSession(player: Player, outcome: "won" | "failed" | "cancelled")
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	if session.character.Parent then
		session.character:SetAttribute(Config.capturingAttribute, nil)
	end

	local entry = session.entry
	if entries[entry.item] == entry then
		if outcome == "won" then
			pushToStack(player, entry)
		else
			dropToGround(entry, session.character, Config.lostImpulse)
			droppedEvent:Fire(player, { entry.item })
		end
	end

	if player.Parent == Players then
		Net.Event("CaptureEnd"):FireClient(player, session.id, outcome)
	end
end

function StackService.CancelCapture(player: Player)
	endSession(player, "cancelled")
end

local function startSession(player: Player, character: Model, entry: Entry)
	local captureSeconds = entry.options.captureSeconds or BalanceConfig.captureSeconds
	nextSessionId += 1
	local session: Session = {
		id = nextSessionId,
		entry = entry,
		character = character,
		startedAt = os.clock(),
		captureSeconds = captureSeconds,
	}
	sessions[player] = session
	entry.state = "reserved"
	entry.holder = player
	entry.prompt.Enabled = false
	entry.expireToken += 1 -- não some no meio do minigame

	-- Sem tapa durante o minigame: guarda o item da mão (o SlapService também bloqueia).
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid:UnequipTools()
	character:SetAttribute(Config.capturingAttribute, true)

	-- Durante o minigame ele segura o item no topo da pilha.
	local stack = getStack(player)
	attach(entry, character, slotOffset(stack, #stack + 1, entry))

	Net.Event("CaptureStart"):FireClient(player, session.id, {
		captureSeconds = captureSeconds,
		itemName = entry.options.name or entry.item.Name,
	})

	-- Se o cliente nunca responder, a reserva não fica presa.
	task.delay(BalanceConfig.maxSeconds + BalanceConfig.latencyTolerance, function()
		if sessions[player] == session then
			endSession(player, "cancelled")
		end
	end)
end

local function requiresMinigame(entry: Entry): boolean
	return if entry.dropped then Config.rules.minigameOnDropped else Config.rules.minigameOnCapture
end

local function onPromptTriggered(entry: Entry, player: Player)
	local character = player.Character
	if not isAlive(character) or sessions[player] or (character :: Model):GetAttribute("Ragdolled") then
		return
	end
	if entries[entry.item] ~= entry then
		return
	end
	if entry.state ~= "free" then
		notify(player, Config.messages.busy)
		return
	end
	local root = getRoot(character) :: BasePart
	if (root.Position - entry.root.Position).Magnitude > Config.prompt.maxDistance + Config.prompt.distanceTolerance then
		return
	end
	if StackService.GetCount(player) >= StackService.GetLimit(player) then
		notify(player, Config.messages.stackFull)
		return
	end

	local canCapture = entry.options.canCapture
	if canCapture then
		local ok, allowed, message = pcall(canCapture, player, entry.item)
		if not ok then
			warn(`canCapture falhou: {allowed}`)
			return
		end
		if not allowed then
			if type(message) == "string" then
				notify(player, message)
			end
			return
		end
		-- canCapture pode ter esperado: confere de novo o que pode ter mudado.
		if entries[entry.item] ~= entry or entry.state ~= "free" or sessions[player] or not isAlive(player.Character) then
			return
		end
	end

	if requiresMinigame(entry) then
		startSession(player, character :: Model, entry)
	else
		pushToStack(player, entry)
	end
end

local function onCaptureResult(player: Player, sessionId: any, won: any)
	if type(sessionId) ~= "number" or type(won) ~= "boolean" then
		return
	end
	local session = sessions[player]
	if not session or session.id ~= sessionId then
		return
	end
	if not won then
		endSession(player, "failed")
		notify(player, Config.messages.failed)
		if Config.rules.dropStackOnFail then
			StackService.DropStack(player)
		end
		return
	end

	-- Recusa resultados impossíveis.
	local entry = session.entry
	local elapsed = os.clock() - session.startedAt
	local character = session.character
	local valid = elapsed >= session.captureSeconds * BalanceConfig.minTimeFactor
		and elapsed <= BalanceConfig.maxSeconds + BalanceConfig.latencyTolerance
		and player.Character == character
		and isAlive(character)
		and not character:GetAttribute("Ragdolled")
		and entries[entry.item] == entry
		and entry.item:IsDescendantOf(workspace)
	if not valid then
		endSession(player, "cancelled")
		return
	end
	if StackService.GetCount(player) >= StackService.GetLimit(player) then
		endSession(player, "cancelled") -- o limite pode ter caído durante o minigame
		notify(player, Config.messages.stackFull)
		return
	end
	endSession(player, "won")
end

-- Registro dos itens --------------------------------------------------------

-- Para de tratar o item como capturável. destroying = o item já está sendo destruído.
local function unregister(entry: Entry, destroying: boolean)
	local item = entry.item
	if entries[item] ~= entry then
		return
	end
	local holder = entry.holder
	if holder then
		local session = sessions[holder]
		if session and session.entry == entry then
			if destroying then
				-- Sem item para devolver: só encerra a sessão.
				sessions[holder] = nil
				if session.character.Parent then
					session.character:SetAttribute(Config.capturingAttribute, nil)
				end
				if holder.Parent == Players then
					Net.Event("CaptureEnd"):FireClient(holder, session.id, "cancelled")
				end
			else
				endSession(holder, "cancelled")
			end
		elseif entry.state == "stacked" then
			removeFromStack(holder, entry)
			if not destroying then
				dropToGround(entry, holder.Character, Config.stackImpulse)
			end
		end
	end
	entries[item] = nil
	entry.expireToken += 1
	for _, connection in entry.connections do
		connection:Disconnect()
	end
	if not destroying then
		if entry.weld then
			entry.weld:Destroy()
		end
		entry.prompt:Destroy()
	end
end

-- Registra um item que pode ser pego com E. item: uma BasePart ou um Model com PrimaryPart.
-- Peças de um Model já precisam estar soldadas entre si.
function StackService.AddCapturable(item: PVInstance, options: CaptureOptions?)
	assert(not entries[item], `Item já registrado: {item:GetFullName()}`)
	local root: BasePart
	local parts: { [BasePart]: PartState } = {}
	local height: number
	if item:IsA("BasePart") then
		root = item
		height = item.Size.Y
	elseif item:IsA("Model") then
		assert(item.PrimaryPart, `Model sem PrimaryPart: {item:GetFullName()}`)
		root = item.PrimaryPart
		height = item:GetExtentsSize().Y
	else
		error(`Item capturável precisa ser BasePart ou Model: {item:GetFullName()}`)
	end
	local list = if item:IsA("BasePart") then { item } else item:GetDescendants()
	for _, part in list do
		if part:IsA("BasePart") then
			parts[part] = {
				CanCollide = part.CanCollide,
				CanQuery = part.CanQuery,
				CanTouch = part.CanTouch,
				Massless = part.Massless,
			}
		end
	end

	local resolved: CaptureOptions = options or {}
	if resolved.captureSeconds ~= nil then
		assert(isFiniteNumber(resolved.captureSeconds) and resolved.captureSeconds > 0, "captureSeconds inválido")
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CapturePrompt"
	prompt.ActionText = Config.prompt.actionText
	prompt.ObjectText = resolved.name or item.Name
	prompt.KeyboardKeyCode = Config.prompt.key
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.prompt.maxDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = root

	local entry: Entry = {
		item = item,
		root = root,
		parts = parts,
		height = height,
		prompt = prompt,
		options = resolved,
		state = "free",
		holder = nil,
		weld = nil,
		dropped = false,
		expiresAt = 0,
		expireToken = 0,
		connections = {},
	}
	entries[item] = entry
	table.insert(entry.connections, prompt.Triggered:Connect(function(player)
		onPromptTriggered(entry, player)
	end))
	table.insert(entry.connections, item.Destroying:Connect(function()
		unregister(entry, true)
	end))
end

-- Deixa de ser capturável. Se alguém o carregava, ele cai no chão (não é destruído).
function StackService.RemoveCapturable(item: PVInstance)
	local entry = entries[item]
	if entry then
		unregister(entry, false)
	end
end

function StackService.IsCapturable(item: Instance): boolean
	return entries[item] ~= nil
end

-- "free" (no mundo), "reserved" (no minigame), "stacked" (na pilha) ou nil (não registrado).
function StackService.GetItemState(item: Instance): string?
	local entry = entries[item]
	return if entry then entry.state else nil
end

-- Jogadores --------------------------------------------------------------------

-- Morte, respawn e saída: nada fica preso ao personagem nem reservado.
local function releaseAll(player: Player)
	endSession(player, "cancelled")
	StackService.DropStack(player)
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.Died:Connect(function()
			if player.Character == character then
				releaseAll(player)
			end
		end)
	end
end

local function onPlayerAdded(player: Player)
	refreshAttributes(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	player.CharacterRemoving:Connect(function()
		releaseAll(player)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

local function onSlapped(target: Model)
	local player = Players:GetPlayerFromCharacter(target)
	if not player then
		return
	end
	if Config.rules.cancelCaptureOnSlap then
		endSession(player, "cancelled")
	end
	if StackService.GetCount(player) > 0 then
		StackService.DropStack(player)
		notify(player, Config.messages.dropped)
	end
end

-- Ações do painel debug. Os argumentos vêm do cliente: tudo é conferido antes de usar.
local function registerDebugActions()
	DebugService.RegisterAction("stack.addLimit", function(player, amount)
		if isFiniteNumber(amount) and amount == math.floor(amount) and math.abs(amount) <= Config.debugMaxStep then
			StackService.AddLimitBonus(player, "debug", amount)
		end
	end)
	DebugService.RegisterAction("stack.resetLimit", function(player)
		StackService.SetLimitBonus(player, "debug", 0)
	end)
end

function StackService.Init()
	assert(Config.limit.minimum >= 1, "O limite mínimo da pilha precisa ser pelo menos 1")
	registerDebugActions()
	SlapService.AddBlocker(StackService.IsCapturing)
end

function StackService.Start()
	Net.Event("CaptureResult").OnServerEvent:Connect(onCaptureResult)
	SlapService.Slapped:Connect(onSlapped)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		releaseAll(player)
		stacks[player] = nil
		limitBonus[player] = nil
	end)
end

return StackService
