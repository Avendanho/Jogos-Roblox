-- Minigame de equilíbrio, estilo pesca do Stardew Valley. Roda aqui para responder na hora;
-- o servidor (StackService) abre a sessão, reserva o item e confere o resultado.
-- A comida balança sozinha pela barra; segurar o botão empurra a zona verde, soltar a traz de volta.
-- O progresso enche com a comida dentro da zona e cai com ela fora.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage.shared
local Config = require(shared.Config.Balance)
local Net = require(shared.Net)
local TextStyle = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("TextStyle"))

local BalanceController = {}

local player = Players.LocalPlayer

type Ui = {
	gui: ScreenGui,
	title: TextLabel,
	zone: Frame,
	target: Frame,
	fill: Frame,
	touchButton: TextButton,
}

type Game = {
	id: number,
	captureSeconds: number,
	elapsed: number,
	progress: number,
	zonePosition: number,
	zoneVelocity: number,
	targetPosition: number,
	targetVelocity: number,
	targetDestination: number,
	nextDestinationIn: number,
	connection: RBXScriptConnection?,
}

local ui: Ui
local context: InputContext
local holdAction: InputAction
local current: Game? = nil

local function corner(parent: Instance, radius: number)
	local object = Instance.new("UICorner")
	object.CornerRadius = UDim.new(0, radius)
	object.Parent = parent
end

local function frame(name: string, color: Color3, parent: Instance): Frame
	local object = Instance.new("Frame")
	object.Name = name
	object.BackgroundColor3 = color
	object.BorderSizePixel = 0
	object.Parent = parent
	return object
end

local function buildUi(): Ui
	local gui = Instance.new("ScreenGui")
	gui.Name = "BalanceMinigame"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.Enabled = false

	local panel = frame("Panel", Color3.fromRGB(25, 25, 30), gui)
	panel.BackgroundTransparency = 0.25
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -110)
	panel.Size = UDim2.fromOffset(420, 120)
	panel.Active = false
	corner(panel, 10)

	local title = TextStyle.Label("Title", "", 20)
	title.Position = UDim2.fromOffset(0, 4)
	title.Size = UDim2.new(1, 0, 0, 24)
	title.Parent = panel

	local track = frame("Track", Color3.fromRGB(70, 70, 80), panel)
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 0, 32)
	track.Size = UDim2.fromOffset(380, 34)
	track.ClipsDescendants = true
	corner(track, 6)

	local zone = frame("Zone", Color3.fromRGB(90, 220, 90), track)
	zone.BackgroundTransparency = 0.25
	zone.Size = UDim2.fromScale(Config.zone.size, 1)
	corner(zone, 6)

	local target = frame("Target", Color3.fromRGB(255, 170, 60), track)
	target.AnchorPoint = Vector2.new(0.5, 0.5)
	target.Size = UDim2.new(Config.target.size, 0, 0.8, 0)
	target.ZIndex = 2
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 2
	stroke.Parent = target
	corner(target, 4)

	local bar = frame("Progress", Color3.fromRGB(45, 45, 50), panel)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 74)
	bar.Size = UDim2.fromOffset(380, 12)
	corner(bar, 6)
	local fill = frame("Fill", Color3.fromRGB(255, 220, 70), bar)
	fill.Size = UDim2.fromScale(0, 1)
	corner(fill, 6)

	local hint = TextStyle.Label("Hint", Config.hint, 14)
	hint.Position = UDim2.fromOffset(0, 92)
	hint.Size = UDim2.new(1, 0, 0, 20)
	hint.Parent = panel

	-- Botão para segurar no celular; no PC fica escondido.
	local touchButton = Instance.new("TextButton")
	touchButton.Name = "HoldButton"
	touchButton.Text = Config.touchButtonText
	touchButton.AnchorPoint = Vector2.new(1, 1)
	touchButton.Position = UDim2.new(1, -40, 1, -180)
	touchButton.Size = UDim2.fromOffset(130, 130)
	touchButton.BackgroundColor3 = Color3.fromRGB(90, 220, 90)
	touchButton.Visible = false
	TextStyle.Apply(touchButton, 20)
	corner(touchButton, 65)
	touchButton.Parent = gui

	gui.Parent = player:WaitForChild("PlayerGui")
	return { gui = gui, title = title, zone = zone, target = target, fill = fill, touchButton = touchButton }
end

-- Ação "segurar": botão esquerdo, gatilho do controle ou o botão na tela.
-- O contexto só fica ligado durante o minigame e consome o clique (Sink), para não ativar o item da mão.
local function buildInput()
	context = Instance.new("InputContext")
	context.Name = "BalanceContext"
	context.Priority = 2000
	context.Sink = true
	context.Enabled = false

	holdAction = Instance.new("InputAction")
	holdAction.Name = "BalanceHold"
	holdAction.Type = Enum.InputActionType.Bool
	holdAction.Parent = context

	local mouse = Instance.new("InputBinding")
	mouse.Name = "MouseBinding"
	mouse.KeyCode = Enum.KeyCode.MouseLeftButton
	mouse.Parent = holdAction

	local gamepad = Instance.new("InputBinding")
	gamepad.Name = "GamepadBinding"
	gamepad.KeyCode = Enum.KeyCode.ButtonR2
	gamepad.Parent = holdAction

	local touch = Instance.new("InputBinding")
	touch.Name = "TouchBinding"
	touch.UIButton = ui.touchButton
	touch.Parent = holdAction

	context.Parent = script
end

local function isHolding(): boolean
	return holdAction:GetState() == true or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local function updateTouchButton()
	ui.touchButton.Visible = current ~= nil and UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Durante o minigame: sem tapa (guarda e esconde os itens) e sem outros prompts de E.
local function setPlaying(playing: boolean)
	context.Enabled = playing
	ProximityPromptService.Enabled = not playing
	if playing then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:UnequipTools()
		end
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not playing)
	end)
end

local function close()
	local game_ = current
	if not game_ then
		return
	end
	current = nil
	if game_.connection then
		game_.connection:Disconnect()
	end
	ui.gui.Enabled = false
	updateTouchButton()
	setPlaying(false)
end

local function finish(won: boolean)
	local game_ = current
	if game_ then
		Net.Event("CaptureResult"):FireServer(game_.id, won)
		close()
	end
end

local function render(game_: Game)
	ui.zone.Position = UDim2.fromScale(game_.zonePosition, 0)
	ui.target.Position = UDim2.fromScale(game_.targetPosition, 0.5)
	ui.fill.Size = UDim2.fromScale(game_.progress, 1)
	local inside = game_.targetPosition >= game_.zonePosition
		and game_.targetPosition <= game_.zonePosition + Config.zone.size
	ui.zone.BackgroundColor3 = if inside then Color3.fromRGB(90, 220, 90) else Color3.fromRGB(60, 150, 60)
end

local function step(game_: Game, dt: number)
	game_.elapsed += dt
	local zone = Config.zone

	-- Zona verde: acelera segurando, volta soltando, quica nas pontas.
	local acceleration = if isHolding() then zone.holdAcceleration else -zone.gravity
	game_.zoneVelocity = math.clamp(game_.zoneVelocity + acceleration * dt, -zone.maxSpeed, zone.maxSpeed)
	game_.zonePosition += game_.zoneVelocity * dt
	local maxPosition = 1 - zone.size
	if game_.zonePosition < 0 then
		game_.zonePosition = 0
		game_.zoneVelocity = -game_.zoneVelocity * zone.edgeBounce
	elseif game_.zonePosition > maxPosition then
		game_.zonePosition = maxPosition
		game_.zoneVelocity = -game_.zoneVelocity * zone.edgeBounce
	end

	-- Comida: vai até um destino sorteado e troca de destino de tempos em tempos.
	local target = Config.target
	game_.nextDestinationIn -= dt
	if game_.nextDestinationIn <= 0 then
		game_.targetDestination = math.random()
		game_.nextDestinationIn = target.changeEvery[1] + math.random() * (target.changeEvery[2] - target.changeEvery[1])
	end
	local desired = math.clamp(
		(game_.targetDestination - game_.targetPosition) * target.responsiveness,
		-target.maxSpeed,
		target.maxSpeed
	)
	game_.targetVelocity += (desired - game_.targetVelocity) * math.min(1, target.responsiveness * dt)
	local half = target.size / 2
	game_.targetPosition = math.clamp(game_.targetPosition + game_.targetVelocity * dt, half, 1 - half)

	-- Progresso
	local inside = game_.targetPosition >= game_.zonePosition and game_.targetPosition <= game_.zonePosition + zone.size
	if inside then
		game_.progress += (1 - Config.startProgress) / game_.captureSeconds * dt
	elseif game_.elapsed >= Config.graceSeconds then
		game_.progress -= Config.drainPerSecond * dt
	end
	game_.progress = math.clamp(game_.progress, 0, 1)

	render(game_)
	if game_.progress >= 1 then
		finish(true)
	elseif game_.progress <= 0 or game_.elapsed >= Config.maxSeconds then
		finish(false)
	end
end

local function onStart(sessionId: number, settings: { captureSeconds: number, itemName: string })
	close()
	local captureSeconds = if type(settings) == "table" then settings.captureSeconds else nil
	if type(sessionId) ~= "number" or type(captureSeconds) ~= "number" or captureSeconds <= 0 then
		return
	end
	local game_: Game = {
		id = sessionId,
		captureSeconds = captureSeconds,
		elapsed = 0,
		progress = Config.startProgress,
		zonePosition = (1 - Config.zone.size) / 2,
		zoneVelocity = 0,
		targetPosition = 0.5,
		targetVelocity = 0,
		targetDestination = 0.5,
		nextDestinationIn = 0,
		connection = nil,
	}
	current = game_
	ui.title.Text = tostring(settings.itemName or "")
	render(game_)
	ui.gui.Enabled = true
	updateTouchButton()
	setPlaying(true)
	game_.connection = RunService.PreRender:Connect(function(dt)
		if current == game_ then
			step(game_, dt)
		end
	end)
end

local function onEnd(sessionId: number)
	-- O servidor encerrou (tapa, morte, item sumiu...). Se já fechamos, não faz nada.
	if current and current.id == sessionId then
		close()
	end
end

function BalanceController.IsPlaying(): boolean
	return current ~= nil
end

function BalanceController.Init()
	ui = buildUi()
	buildInput()
end

function BalanceController.Start()
	Net.Event("CaptureStart").OnClientEvent:Connect(onStart)
	Net.Event("CaptureEnd").OnClientEvent:Connect(onEnd)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateTouchButton)
	player.CharacterRemoving:Connect(close)
end

return BalanceController
