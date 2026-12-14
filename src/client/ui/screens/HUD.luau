--!strict
-- HUD: Flagship Stylized Popular-Roblox-Game HUD (Pet Simulator 99 / Adopt Me! / Steal a Brainrot!)
--   * 100% PT-BR, IgnoreGuiInset = false (cleanly respects Roblox Topbar & Menu!)
--   * Responsive UIScale (crisp on phones, tablets, 720p, 1080p, 4K!)
--   * Top-Left: Glossy Protruding Coin Medal + Chunky Cash Pill + Emerald $/s & Royal Rebirth badges
--   * Top-Center: Auto-sizing Live World / Weather / Timer Pill (flashes red in Final 10% Public Bonus!)
--   * Mid-Left: Compact 2-Column 3D-Bevel Glossy Cartoon Toy Button Grid (uploaded crisp PNG icons, ZERO jitter!)
--   * Bottom-Center: Glossy Carry Stack Bar + Circular Balance Ring (bound to StackUpdate + PlayerDataLoaded!)
--   * Bottom-Right: Glossy 3D-Bevel "BASE" Teleport Button + Instant Audio Mute/Unmute Toggle (clear of PlayerList!)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WorldCatalog = require(ReplicatedStorage.shared.Config.WorldCatalog)
local UIIconAssets = require(ReplicatedStorage.shared.Config.UIIconAssets)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)
local UIComponents = require(script.Parent.Parent.UIComponents)
local SoundManager = require(script.Parent.Parent.Parent.SoundManager)

local HUD = {}
HUD.__index = HUD

local OUTLINE_DARK = Color3.fromRGB(24, 18, 42)
local CARD_DARK = Color3.fromRGB(34, 26, 56)

local function formatMoney(n: number): string
	local v = math.floor(n or 0)
	if v >= 1e9 then return string.format("$%.2fB", v / 1e9) end
	if v >= 1e6 then return string.format("$%.2fM", v / 1e6) end
	if v >= 1e4 then return string.format("$%.1fK", v / 1e3) end
	return "$" .. tostring(v)
end

local function formatTimer(secs: number): string
	local s = math.max(0, math.floor(secs))
	return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

-- Helper: Glossy 3D-Bevel Popular-Roblox Toy Button (ZERO layout jitter — uses UIScale + child face shift!)
local function createToyButton(props: {
	name: string,
	label: string,
	iconId: string?,
	fallbackGlyph: string?,
	size: UDim2,
	topColor: Color3,
	bottomColor: Color3,
	shadowColor: Color3,
	horizontal: boolean?,
	onClick: () -> (),
	parent: Instance,
}): (Frame, ImageLabel?, TextLabel, Frame, Frame)
	local slot = Instance.new("Frame")
	slot.Name = props.name .. "_Slot"
	slot.Size = props.size
	slot.BackgroundTransparency = 1
	slot.Parent = props.parent

	local root = Instance.new("TextButton")
	root.Name = props.name
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Text = ""
	root.AutoButtonColor = false
	root.Parent = slot

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 1
	uiScale.Parent = root

	-- Extruded 3D bottom lip (shadow bevel)
	local shadow = Instance.new("Frame")
	shadow.Name = "BevelBase"
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.BackgroundColor3 = props.shadowColor
	shadow.BorderSizePixel = 0
	shadow.ZIndex = 1
	shadow.Parent = root
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 16)
	sc.Parent = shadow
	local ss = Instance.new("UIStroke")
	ss.Color = OUTLINE_DARK
	ss.Thickness = 3
	ss.Parent = shadow

	-- Glossy raised top face (physically depresses down 4px on click!)
	local face = Instance.new("Frame")
	face.Name = "TopFace"
	face.Size = UDim2.new(1, 0, 1, -5)
	face.Position = UDim2.new(0, 0, 0, 0)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.BorderSizePixel = 0
	face.ZIndex = 2
	face.Parent = root
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 14)
	fc.Parent = face
	local fs = Instance.new("UIStroke")
	fs.Color = OUTLINE_DARK
	fs.Thickness = 2.5
	fs.Parent = face

	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(props.topColor, props.bottomColor)
	grad.Parent = face

	-- Candy glossy specular highlight pill along top edge
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.Size = UDim2.new(1, -14, 0, 9)
	gloss.Position = UDim2.new(0, 7, 0, 4)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.68
	gloss.BorderSizePixel = 0
	gloss.ZIndex = 3
	gloss.Parent = face
	local gc = Instance.new("UICorner")
	gc.CornerRadius = UDim.new(1, 0)
	gc.Parent = gloss

	local iconImg: ImageLabel? = nil
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Label"
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = props.label
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeColor3 = OUTLINE_DARK
	lbl.TextStrokeTransparency = 0.08
	lbl.ZIndex = 5

	if props.horizontal then
		-- Horizontal pill action button (e.g. BASE)
		if props.iconId and #props.iconId > 0 then
			local img = Instance.new("ImageLabel")
			img.Name = "Icon"
			img.Image = props.iconId
			img.ScaleType = Enum.ScaleType.Fit
			img.BackgroundTransparency = 1
			img.Size = UDim2.new(0, 28, 0, 28)
			img.Position = UDim2.new(0, 12, 0.5, -14)
			img.ZIndex = 4
			img.Parent = face
			iconImg = img
		end
		lbl.Size = UDim2.new(1, -46, 1, 0)
		lbl.Position = UDim2.new(0, 42, 0, 0)
		lbl.TextSize = 18
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = face
	else
		-- Square Pet Sim 99 style cartoon tile!
		if props.iconId and #props.iconId > 0 then
			local img = Instance.new("ImageLabel")
			img.Name = "Icon"
			img.Image = props.iconId
			img.ScaleType = Enum.ScaleType.Fit
			img.BackgroundTransparency = 1
			img.AnchorPoint = Vector2.new(0.5, 0)
			img.Size = if #props.label > 0 then UDim2.new(0, 34, 0, 34) else UDim2.new(0, 30, 0, 30)
			img.Position = if #props.label > 0 then UDim2.new(0.5, 0, 0, 5) else UDim2.new(0.5, 0, 0.5, -15)
			img.ZIndex = 4
			img.Parent = face
			iconImg = img
		elseif props.fallbackGlyph then
			local g = Instance.new("TextLabel")
			g.BackgroundTransparency = 1
			g.Font = Enum.Font.FredokaOne
			g.Text = props.fallbackGlyph
			g.TextSize = 24
			g.TextColor3 = Color3.new(1, 1, 1)
			g.Size = UDim2.new(1, 0, 0, 34)
			g.Position = UDim2.new(0, 0, 0, 4)
			g.ZIndex = 4
			g.Parent = face
		end
		lbl.Size = UDim2.new(1, -4, 0, 17)
		lbl.Position = UDim2.new(0, 2, 1, -18)
		lbl.TextSize = 11
		lbl.TextScaled = true
		lbl.Parent = face
	end

	-- Bouncy toy hover & tactile press!
	root.MouseEnter:Connect(function()
		TweenService:Create(uiScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.08 }):Play()
	end)
	root.MouseLeave:Connect(function()
		TweenService:Create(uiScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Scale = 1.0 }):Play()
		TweenService:Create(face, TweenInfo.new(0.10), { Position = UDim2.new(0, 0, 0, 0) }):Play()
	end)
	root.MouseButton1Down:Connect(function()
		TweenService:Create(uiScale, TweenInfo.new(0.06), { Scale = 0.94 }):Play()
		TweenService:Create(face, TweenInfo.new(0.06), { Position = UDim2.new(0, 0, 0, 4) }):Play()
	end)
	root.MouseButton1Up:Connect(function()
		TweenService:Create(uiScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.05 }):Play()
		TweenService:Create(face, TweenInfo.new(0.10), { Position = UDim2.new(0, 0, 0, 0) }):Play()
	end)
	root.MouseButton1Click:Connect(function()
		SoundManager.PlaySFX("ButtonClick")
		props.onClick()
	end)

	return slot, iconImg, lbl, face, shadow
end

function HUD.new()
	local self = setmetatable({}, HUD)
	self.screenGui = nil :: ScreenGui?
	self.isVisible = false
	self.onNavigate = nil :: ((target: string) -> ())?
	self.money = 100
	self.incomePerSec = 2
	self.rebirths = 0
	self.stackCount = 0
	self.maxStack = WorldCatalog.Extraction.BaseCarrySlots
	self.balance = 100
	self.moneyLabel = nil :: TextLabel?
	self.moneyScale = nil :: UIScale?
	self.incomeLabel = nil :: TextLabel?
	self.rebirthLabel = nil :: TextLabel?
	self.portalWorldLabel = nil :: TextLabel?
	self.portalWeatherChip = nil :: TextLabel?
	self.portalTimerLabel = nil :: TextLabel?
	self.portalPillStroke = nil :: UIStroke?
	self.bonusBanner = nil :: TextLabel?
	self.stackCountLabel = nil :: TextLabel?
	self.stackFillBar = nil :: Frame?
	self.balanceLabel = nil :: TextLabel?
	self.balanceRingStroke = nil :: UIStroke?
	return self
end

function HUD:Initialize()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local old = playerGui:FindFirstChild("HUD")
	if old then old:Destroy() end

	local sg = Instance.new("ScreenGui")
	sg.Name = "HUD"
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.DisplayOrder = 10
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = false -- Cleanly respects Roblox Topbar & Menu!
	sg.Enabled = false
	sg.Parent = playerGui
	self.screenGui = sg

	-- Responsive root container with viewport-aware UIScale!
	local root = Instance.new("Frame")
	root.Name = "HUDRoot"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = sg

	local rootScale = Instance.new("UIScale")
	rootScale.Parent = root
	local function updateScale()
		local cam = workspace.CurrentCamera
		local vh = if cam then cam.ViewportSize.Y else 900
		local s = math.clamp(vh / 860, 0.68, 1.08)
		rootScale.Scale = s
		-- Inverse-scale root frame so s * (1/s) == 100% exact viewport bounds (bottom & right clusters NEVER clip!)
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	updateScale()
	local function bindCam(cam: Camera?)
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale) end
	end
	bindCam(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		updateScale()
		bindCam(workspace.CurrentCamera)
	end)

	self:BuildCurrencyCluster(root)
	self:BuildPortalStatusPill(root)
	self:BuildNavGrid(root)
	self:BuildBottomCarryBar(root)
	self:BuildQuickActions(root)
	self:BindEvents()

	return self
end

-- 1) TOP-LEFT: Glossy Protruding Coin Medal + Currency Pill + Income & Rebirth Badges!
function HUD:BuildCurrencyCluster(parent: Frame)
	local cluster = Instance.new("Frame")
	cluster.Name = "CurrencyCluster"
	cluster.Position = UDim2.new(0, 18, 0, 8)
	cluster.Size = UDim2.new(0, 236, 0, 86)
	cluster.BackgroundTransparency = 1
	cluster.Parent = parent

	-- Main Cash Pill
	local pill = Instance.new("Frame")
	pill.Name = "CashPill"
	pill.Position = UDim2.new(0, 14, 0, 4)
	pill.Size = UDim2.new(0, 212, 0, 48)
	pill.BackgroundColor3 = CARD_DARK
	pill.BackgroundTransparency = 0.04
	pill.BorderSizePixel = 0
	pill.ZIndex = 2
	pill.Parent = cluster
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(1, 0)
	pc.Parent = pill
	local ps = Instance.new("UIStroke")
	ps.Color = Color3.fromRGB(255, 212, 68)
	ps.Thickness = 3
	ps.Parent = pill

	-- Subtle inner top sheen
	local sheen = Instance.new("Frame")
	sheen.Size = UDim2.new(1, -36, 0, 10)
	sheen.Position = UDim2.new(0, 26, 0, 4)
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BackgroundTransparency = 0.88
	sheen.BorderSizePixel = 0
	sheen.ZIndex = 2
	sheen.Parent = pill
	local shc = Instance.new("UICorner")
	shc.CornerRadius = UDim.new(1, 0)
	shc.Parent = sheen

	-- Protruding Golden Coin Medal overlapping left edge!
	local medal = Instance.new("Frame")
	medal.Name = "CoinMedal"
	medal.Size = UDim2.new(0, 54, 0, 54)
	medal.Position = UDim2.new(0, 0, 0, 1)
	medal.BackgroundColor3 = Color3.new(1, 1, 1)
	medal.BorderSizePixel = 0
	medal.ZIndex = 5
	medal.Parent = cluster
	local mc = Instance.new("UICorner")
	mc.CornerRadius = UDim.new(1, 0)
	mc.Parent = medal
	local ms = Instance.new("UIStroke")
	ms.Color = OUTLINE_DARK
	ms.Thickness = 3.2
	ms.Parent = medal
	local mg = Instance.new("UIGradient")
	mg.Rotation = 90
	mg.Color = ColorSequence.new(Color3.fromRGB(255, 238, 102), Color3.fromRGB(245, 158, 11))
	mg.Parent = medal

	local coinImg = Instance.new("ImageLabel")
	coinImg.Name = "CoinIcon"
	coinImg.Image = UIIconAssets.Cash
	coinImg.ScaleType = Enum.ScaleType.Fit
	coinImg.BackgroundTransparency = 1
	coinImg.Size = UDim2.new(0, 38, 0, 38)
	coinImg.Position = UDim2.new(0.5, -19, 0.5, -19)
	coinImg.ZIndex = 6
	coinImg.Parent = medal

	local moneyLbl = Instance.new("TextLabel")
	moneyLbl.Name = "MoneyLabel"
	moneyLbl.Size = UDim2.new(1, -56, 1, 0)
	moneyLbl.Position = UDim2.new(0, 48, 0, 0)
	moneyLbl.BackgroundTransparency = 1
	moneyLbl.Font = Enum.Font.FredokaOne
	moneyLbl.Text = formatMoney(self.money)
	moneyLbl.TextSize = 27
	moneyLbl.TextColor3 = Color3.fromRGB(255, 230, 86)
	moneyLbl.TextStrokeColor3 = OUTLINE_DARK
	moneyLbl.TextStrokeTransparency = 0.08
	moneyLbl.TextXAlignment = Enum.TextXAlignment.Left
	moneyLbl.ZIndex = 4
	moneyLbl.Parent = pill
	self.moneyLabel = moneyLbl

	local mScale = Instance.new("UIScale")
	mScale.Parent = moneyLbl
	self.moneyScale = mScale

	-- Sub-badges row: +$X/s (emerald) & ⭐ R0 (royal purple)!
	local subRow = Instance.new("Frame")
	subRow.Position = UDim2.new(0, 22, 0, 56)
	subRow.Size = UDim2.new(0, 210, 0, 26)
	subRow.BackgroundTransparency = 1
	subRow.Parent = cluster
	local subLay = Instance.new("UIListLayout")
	subLay.FillDirection = Enum.FillDirection.Horizontal
	subLay.Padding = UDim.new(0, 8)
	subLay.Parent = subRow

	local incPill = Instance.new("TextLabel")
	incPill.Name = "IncomeBadge"
	incPill.Size = UDim2.new(0, 0, 0, 26)
	incPill.AutomaticSize = Enum.AutomaticSize.X
	incPill.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
	incPill.BorderSizePixel = 0
	incPill.Font = Enum.Font.FredokaOne
	incPill.Text = "+$2/s"
	incPill.TextSize = 15
	incPill.TextColor3 = Color3.new(1, 1, 1)
	incPill.TextStrokeColor3 = OUTLINE_DARK
	incPill.TextStrokeTransparency = 0.15
	incPill.Parent = subRow
	local icc = Instance.new("UICorner")
	icc.CornerRadius = UDim.new(1, 0)
	icc.Parent = incPill
	local ics = Instance.new("UIStroke")
	ics.Color = OUTLINE_DARK
	ics.Thickness = 2.4
	ics.Parent = incPill
	local icp = Instance.new("UIPadding")
	icp.PaddingLeft = UDim.new(0, 10)
	icp.PaddingRight = UDim.new(0, 10)
	icp.Parent = incPill
	self.incomeLabel = incPill

	local rebPill = Instance.new("TextButton")
	rebPill.Name = "RebirthBadge"
	rebPill.Size = UDim2.new(0, 0, 0, 26)
	rebPill.AutomaticSize = Enum.AutomaticSize.X
	rebPill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
	rebPill.BorderSizePixel = 0
	rebPill.Font = Enum.Font.FredokaOne
	rebPill.Text = "⭐ R0"
	rebPill.TextSize = 15
	rebPill.TextColor3 = Color3.new(1, 1, 1)
	rebPill.TextStrokeColor3 = OUTLINE_DARK
	rebPill.TextStrokeTransparency = 0.15
	rebPill.AutoButtonColor = false
	rebPill.Parent = subRow
	local rbc = Instance.new("UICorner")
	rbc.CornerRadius = UDim.new(1, 0)
	rbc.Parent = rebPill
	local rbs = Instance.new("UIStroke")
	rbs.Color = OUTLINE_DARK
	rbs.Thickness = 2.4
	rbs.Parent = rebPill
	local rbp = Instance.new("UIPadding")
	rbp.PaddingLeft = UDim.new(0, 10)
	rbp.PaddingRight = UDim.new(0, 10)
	rbp.Parent = rebPill
	rebPill.MouseButton1Click:Connect(function()
		SoundManager.PlaySFX("ButtonClick")
		if self.onNavigate then self.onNavigate("restaurantUI") end
	end)
	self.rebirthLabel = rebPill
end

-- 2) TOP-CENTER: Auto-Sizing World + Weather Chip + Timer Pill!
function HUD:BuildPortalStatusPill(parent: Frame)
	local pill = Instance.new("Frame")
	pill.Name = "PortalStatusPill"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 8)
	pill.Size = UDim2.new(0, 0, 0, 44)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.BackgroundColor3 = CARD_DARK
	pill.BackgroundTransparency = 0.06
	pill.BorderSizePixel = 0
	pill.Parent = parent

	local sc = Instance.new("UISizeConstraint")
	sc.MinSize = Vector2.new(250, 44)
	sc.MaxSize = Vector2.new(500, 44)
	sc.Parent = pill

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(96, 232, 255)
	stroke.Thickness = 3
	stroke.Parent = pill
	self.portalPillStroke = stroke

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = pill

	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.VerticalAlignment = Enum.VerticalAlignment.Center
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Padding = UDim.new(0, 10)
	lay.Parent = pill

	local worldLbl = Instance.new("TextLabel")
	worldLbl.Name = "WorldLabel"
	worldLbl.LayoutOrder = 1
	worldLbl.Size = UDim2.new(0, 0, 0, 30)
	worldLbl.AutomaticSize = Enum.AutomaticSize.X
	worldLbl.BackgroundTransparency = 1
	worldLbl.Font = Enum.Font.FredokaOne
	worldLbl.Text = "🌀 Carregando..."
	worldLbl.TextSize = 17
	worldLbl.TextColor3 = Color3.new(1, 1, 1)
	worldLbl.TextStrokeColor3 = OUTLINE_DARK
	worldLbl.TextStrokeTransparency = 0.15
	worldLbl.Parent = pill
	self.portalWorldLabel = worldLbl

	local weatherChip = Instance.new("TextLabel")
	weatherChip.Name = "WeatherChip"
	weatherChip.LayoutOrder = 2
	weatherChip.Size = UDim2.new(0, 0, 0, 26)
	weatherChip.AutomaticSize = Enum.AutomaticSize.X
	weatherChip.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
	weatherChip.BorderSizePixel = 0
	weatherChip.Font = Enum.Font.FredokaOne
	weatherChip.Text = "❄️ Clima"
	weatherChip.TextSize = 14
	weatherChip.TextColor3 = Color3.new(1, 1, 1)
	weatherChip.TextStrokeColor3 = OUTLINE_DARK
	weatherChip.TextStrokeTransparency = 0.2
	weatherChip.Parent = pill
	local wc = Instance.new("UICorner")
	wc.CornerRadius = UDim.new(1, 0)
	wc.Parent = weatherChip
	local wp = Instance.new("UIPadding")
	wp.PaddingLeft = UDim.new(0, 9)
	wp.PaddingRight = UDim.new(0, 9)
	wp.Parent = weatherChip
	self.portalWeatherChip = weatherChip

	local timerLbl = Instance.new("TextLabel")
	timerLbl.Name = "TimerChip"
	timerLbl.LayoutOrder = 3
	timerLbl.Size = UDim2.new(0, 62, 0, 26)
	timerLbl.BackgroundColor3 = Color3.fromRGB(20, 15, 36)
	timerLbl.BorderSizePixel = 0
	timerLbl.Font = Enum.Font.FredokaOne
	timerLbl.Text = "07:00"
	timerLbl.TextSize = 15
	timerLbl.TextColor3 = Color3.fromRGB(255, 224, 96)
	timerLbl.Parent = pill
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = timerLbl
	self.portalTimerLabel = timerLbl

	-- Public-Server Final Bonus chip right underneath
	local bonus = Instance.new("TextLabel")
	bonus.Name = "FinalBonusBanner"
	bonus.AnchorPoint = Vector2.new(0.5, 0)
	bonus.Position = UDim2.new(0.5, 0, 0, 56)
	bonus.Size = UDim2.new(0, 0, 0, 24)
	bonus.AutomaticSize = Enum.AutomaticSize.X
	bonus.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
	bonus.BorderSizePixel = 0
	bonus.Font = Enum.Font.FredokaOne
	bonus.Text = "🔥 RETA FINAL PÚBLICA! +35%"
	bonus.TextSize = 14
	bonus.TextColor3 = Color3.new(1, 1, 1)
	bonus.Visible = false
	bonus.Parent = parent
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(1, 0)
	bc.Parent = bonus
	local bp = Instance.new("UIPadding")
	bp.PaddingLeft = UDim.new(0, 12)
	bp.PaddingRight = UDim.new(0, 12)
	bp.Parent = bonus
	self.bonusBanner = bonus
end

-- 3) MID-LEFT: Compact 2-Column 3D-Bevel Toy Button Grid (Pet Sim 99 style — NEVER clips!)
function HUD:BuildNavGrid(parent: Frame)
	local gridFrame = Instance.new("Frame")
	gridFrame.Name = "NavGrid"
	gridFrame.Position = UDim2.new(0, 16, 0.5, -104)
	gridFrame.Size = UDim2.new(0, 144, 0, 218)
	gridFrame.BackgroundTransparency = 1
	gridFrame.Parent = parent

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0, 66, 0, 66)
	grid.CellPadding = UDim2.new(0, 10, 0, 10)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = 2
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = gridFrame

	local buttons = {
		{ name = "Nav_Inventory", label = "MOCHILA", icon = UIIconAssets.Backpack, target = "inventory", top = Color3.fromRGB(92, 208, 255), bot = Color3.fromRGB(26, 146, 232), sh = Color3.fromRGB(14, 96, 168) },
		{ name = "Nav_Shop", label = "LOJA", icon = UIIconAssets.Shop, target = "shop", top = Color3.fromRGB(84, 232, 152), bot = Color3.fromRGB(22, 178, 96), sh = Color3.fromRGB(14, 118, 64) },
		{ name = "Nav_Pets", label = "PETS", icon = UIIconAssets.Pets, target = "petUI", top = Color3.fromRGB(204, 142, 255), bot = Color3.fromRGB(142, 68, 236), sh = Color3.fromRGB(92, 38, 168) },
		{ name = "Nav_Rebirth", label = "REBIRTH", icon = UIIconAssets.Rebirth, target = "restaurantUI", top = Color3.fromRGB(255, 206, 86), bot = Color3.fromRGB(242, 134, 24), sh = Color3.fromRGB(178, 84, 12) },
		{ name = "Nav_Ranking", label = "RANKING", icon = UIIconAssets.Ranking, target = "leaderboards", top = Color3.fromRGB(255, 132, 162), bot = Color3.fromRGB(232, 58, 96), sh = Color3.fromRGB(164, 28, 62) },
		{ name = "Nav_Settings", label = "CONFIG", icon = UIIconAssets.Settings, target = "settings", top = Color3.fromRGB(162, 184, 208), bot = Color3.fromRGB(96, 116, 142), sh = Color3.fromRGB(58, 72, 92) },
	}

	for idx, spec in ipairs(buttons) do
		local slot = createToyButton({
			name = spec.name,
			label = spec.label,
			iconId = spec.icon,
			size = UDim2.new(0, 66, 0, 66),
			topColor = spec.top,
			bottomColor = spec.bot,
			shadowColor = spec.sh,
			onClick = function()
				if self.onNavigate then
					self.onNavigate(spec.target)
				end
			end,
			parent = gridFrame,
		})
		slot.LayoutOrder = idx
	end
end

-- 4) BOTTOM-CENTER: Glossy Carry Stack Bar + Circular Balance Ring!
function HUD:BuildBottomCarryBar(parent: Frame)
	local wrap = Instance.new("Frame")
	wrap.Name = "CarryBarCluster"
	wrap.AnchorPoint = Vector2.new(0.5, 1)
	wrap.Position = UDim2.new(0.5, 0, 1, -14)
	wrap.Size = UDim2.new(0, 316, 0, 66)
	wrap.BackgroundTransparency = 1
	wrap.Parent = parent

	-- Stack pill card
	local card = Instance.new("Frame")
	card.Name = "StackCard"
	card.Position = UDim2.new(0, 0, 0, 4)
	card.Size = UDim2.new(0, 238, 0, 58)
	card.BackgroundColor3 = CARD_DARK
	card.BackgroundTransparency = 0.05
	card.BorderSizePixel = 0
	card.Parent = wrap
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 18)
	cc.Parent = card
	local cs = Instance.new("UIStroke")
	cs.Color = OUTLINE_DARK
	cs.Thickness = 3
	cs.Parent = card

	local hdr = Instance.new("TextLabel")
	hdr.Position = UDim2.new(0, 14, 0, 6)
	hdr.Size = UDim2.new(0, 140, 0, 20)
	hdr.BackgroundTransparency = 1
	hdr.Font = Enum.Font.FredokaOne
	hdr.Text = "🍔 PILHA CARREGADA"
	hdr.TextSize = 13
	hdr.TextColor3 = Color3.fromRGB(224, 218, 242)
	hdr.TextXAlignment = Enum.TextXAlignment.Left
	hdr.Parent = card

	local cnt = Instance.new("TextLabel")
	cnt.Position = UDim2.new(1, -68, 0, 5)
	cnt.Size = UDim2.new(0, 54, 0, 22)
	cnt.BackgroundTransparency = 1
	cnt.Font = Enum.Font.FredokaOne
	cnt.Text = string.format("0/%d", self.maxStack)
	cnt.TextSize = 17
	cnt.TextColor3 = Color3.fromRGB(255, 214, 72)
	cnt.TextXAlignment = Enum.TextXAlignment.Right
	cnt.Parent = card
	self.stackCountLabel = cnt

	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 14, 0, 32)
	track.Size = UDim2.new(1, -28, 0, 16)
	track.BackgroundColor3 = Color3.fromRGB(20, 16, 36)
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = card
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = track

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = track
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(1, 0)
	fc.Parent = fill
	local fg = Instance.new("UIGradient")
	fg.Color = ColorSequence.new(Color3.fromRGB(52, 224, 134), Color3.fromRGB(255, 206, 68))
	fg.Parent = fill
	self.stackFillBar = fill

	-- Circular Balance Ring right beside Stack Card
	local ring = Instance.new("Frame")
	ring.Name = "BalanceRing"
	ring.Position = UDim2.new(0, 248, 0, 0)
	ring.Size = UDim2.new(0, 66, 0, 66)
	ring.BackgroundColor3 = CARD_DARK
	ring.BackgroundTransparency = 0.04
	ring.BorderSizePixel = 0
	ring.Parent = wrap
	local rc = Instance.new("UICorner")
	rc.CornerRadius = UDim.new(1, 0)
	rc.Parent = ring
	local rs = Instance.new("UIStroke")
	rs.Color = Color3.fromRGB(34, 212, 118)
	rs.Thickness = 4.5
	rs.Parent = ring
	self.balanceRingStroke = rs

	local bVal = Instance.new("TextLabel")
	bVal.Position = UDim2.new(0, 0, 0, 12)
	bVal.Size = UDim2.new(1, 0, 0, 24)
	bVal.BackgroundTransparency = 1
	bVal.Font = Enum.Font.FredokaOne
	bVal.Text = "100%"
	bVal.TextSize = 18
	bVal.TextColor3 = Color3.fromRGB(110, 246, 162)
	bVal.Parent = ring
	self.balanceLabel = bVal

	local bSub = Instance.new("TextLabel")
	bSub.Position = UDim2.new(0, 0, 0, 37)
	bSub.Size = UDim2.new(1, 0, 0, 16)
	bSub.BackgroundTransparency = 1
	bSub.Font = Enum.Font.FredokaOne
	bSub.Text = "EQUIL."
	bSub.TextSize = 11
	bSub.TextColor3 = Color3.fromRGB(194, 190, 218)
	bSub.Parent = ring
end

-- 5) BOTTOM-RIGHT (100% CLEAR OF PLAYERLIST!): Glossy 3D-Bevel "BASE" + Audio Mute Toggle!
function HUD:BuildQuickActions(parent: Frame)
	local bar = Instance.new("Frame")
	bar.Name = "QuickActions"
	bar.AnchorPoint = Vector2.new(1, 1)
	bar.Position = UDim2.new(1, -18, 1, -16)
	bar.Size = UDim2.new(0, 196, 0, 56)
	bar.BackgroundTransparency = 1
	bar.Parent = parent

	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Right
	lay.VerticalAlignment = Enum.VerticalAlignment.Center
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Padding = UDim.new(0, 10)
	lay.Parent = bar

	-- Glossy Emerald "BASE" Teleport Button
	local baseSlot = createToyButton({
		name = "MyBaseButton",
		label = "BASE",
		iconId = UIIconAssets.Home,
		size = UDim2.new(0, 124, 0, 52),
		topColor = Color3.fromRGB(84, 232, 152),
		bottomColor = Color3.fromRGB(22, 178, 96),
		shadowColor = Color3.fromRGB(14, 118, 64),
		horizontal = true,
		onClick = function()
			RemoteGateway.FireServer("TeleportToBase")
		end,
		parent = bar,
	})
	baseSlot.LayoutOrder = 1

	-- Glossy 3D-Bevel Audio Mute/Unmute Button!
	local muteIconRef: ImageLabel? = nil
	local muteFaceRef: Frame? = nil
	local muteShadowRef: Frame? = nil

	local function refreshMuteVisual()
		local muted = SoundManager.IsMuted()
		if muteIconRef then
			muteIconRef.Image = if muted then UIIconAssets.SoundOff else UIIconAssets.SoundOn
		end
		if muteFaceRef then
			local g = muteFaceRef:FindFirstChildOfClass("UIGradient")
			if g then
				g.Color = if muted
					then ColorSequence.new(Color3.fromRGB(92, 74, 112), Color3.fromRGB(54, 42, 72))
					else ColorSequence.new(Color3.fromRGB(255, 226, 98), Color3.fromRGB(246, 166, 36))
			end
		end
		if muteShadowRef then
			muteShadowRef.BackgroundColor3 = if muted then Color3.fromRGB(32, 24, 46) else Color3.fromRGB(178, 102, 12)
		end
	end

	local muteSlot, mIcon, _, mFace, mShadow = createToyButton({
		name = "MuteButton",
		label = "",
		iconId = UIIconAssets.SoundOn,
		size = UDim2.new(0, 56, 0, 52),
		topColor = Color3.fromRGB(255, 226, 98),
		bottomColor = Color3.fromRGB(246, 166, 36),
		shadowColor = Color3.fromRGB(178, 102, 12),
		onClick = function()
			SoundManager.ToggleMute()
			refreshMuteVisual()
		end,
		parent = bar,
	})
	muteSlot.LayoutOrder = 2
	muteIconRef = mIcon
	muteFaceRef = mFace
	muteShadowRef = mShadow
	refreshMuteVisual()
end

-- =============================================================================
-- LIVE EVENT HYDRATION & UPDATES
-- =============================================================================

local WEATHER_CHIP_COLORS: { [string]: Color3 } = {
	blizzard = Color3.fromRGB(56, 189, 248),
	heatwave = Color3.fromRGB(249, 115, 22),
	storm = Color3.fromRGB(99, 102, 241),
	rainbow = Color3.fromRGB(217, 70, 239),
	windstorm = Color3.fromRGB(20, 184, 166),
	toxic_fog = Color3.fromRGB(101, 163, 13),
}

function HUD:UpdateMoney(amount: number)
	local gained = amount > self.money
	self.money = amount
	if self.moneyLabel then
		self.moneyLabel.Text = formatMoney(amount)
	end
	if gained and self.moneyScale then
		self.moneyScale.Scale = 1.15
		TweenService:Create(self.moneyScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
	end
end

function HUD:UpdateStack(count: number, maxSlots: number?)
	self.stackCount = count
	if maxSlots and maxSlots > 0 then self.maxStack = maxSlots end
	if self.stackCountLabel then
		self.stackCountLabel.Text = string.format("%d/%d", count, self.maxStack)
	end
	if self.stackFillBar then
		local ratio = math.clamp(count / math.max(1, self.maxStack), 0, 1)
		TweenService:Create(self.stackFillBar, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Size = UDim2.fromScale(ratio, 1),
		}):Play()
	end
end

function HUD:UpdateBalance(pct: number)
	self.balance = math.clamp(math.floor(pct), 0, 100)
	if self.balanceLabel then
		self.balanceLabel.Text = tostring(self.balance) .. "%"
	end
	if self.balanceRingStroke then
		local col = if self.balance > 60 then Color3.fromRGB(34, 212, 118) elseif self.balance > 30 then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(239, 68, 68)
		self.balanceRingStroke.Color = col
		if self.balanceLabel then self.balanceLabel.TextColor3 = col end
	end
end

function HUD:UpdatePortalStatus(state: { [string]: any })
	local world = WorldCatalog.GetWorld(tostring(state.activeWorldId or ""))
	local weather = WorldCatalog.GetWeather(tostring(state.activeWeatherId or ""))
	if world and self.portalWorldLabel then
		self.portalWorldLabel.Text = string.format("%s %s", world.icon, world.shortName)
		if self.portalPillStroke then
			self.portalPillStroke.Color = if state.isFinalWindow then Color3.fromRGB(239, 68, 68) else world.portalColor
		end
	end
	if weather and self.portalWeatherChip then
		self.portalWeatherChip.Text = string.format("%s %s", weather.icon, weather.name)
		self.portalWeatherChip.BackgroundColor3 = WEATHER_CHIP_COLORS[weather.id] or Color3.fromRGB(56, 189, 248)
	end
	if self.portalTimerLabel then
		self.portalTimerLabel.Text = formatTimer(tonumber(state.timeRemaining) or 0)
		self.portalTimerLabel.TextColor3 = if state.isFinalWindow then Color3.fromRGB(255, 108, 108) else Color3.fromRGB(255, 224, 96)
	end
	if self.bonusBanner then
		local showBonus = state.isFinalWindow == true and state.publicBonusActive == true
		self.bonusBanner.Visible = showBonus
		if showBonus then
			local pct = math.floor(((tonumber(state.publicBonusMultiplier) or 0) * 100) + 0.5)
			self.bonusBanner.Text = string.format("🔥 RETA FINAL PÚBLICA! +%d%%", pct)
		end
	end
end

function HUD:BindEvents()
	RemoteGateway.OnClientEvent("MoneyChanged", function(amount: number)
		self:UpdateMoney(amount)
	end)

	RemoteGateway.OnClientEvent("PlayerDataLoaded", function(data: any)
		if typeof(data) ~= "table" then return end
		if data.money ~= nil then self:UpdateMoney(tonumber(data.money) or 0) end
		if data.rebirths ~= nil and self.rebirthLabel then
			self.rebirths = tonumber(data.rebirths) or 0
			self.rebirthLabel.Text = "⭐ R" .. tostring(self.rebirths)
		end
		if typeof(data.currentStack) == "table" then
			self:UpdateStack(#data.currentStack)
		end
	end)

	RemoteGateway.OnClientEvent("BaseStatsUpdated", function(data: any)
		if typeof(data) ~= "table" then return end
		if data.incomePerSec ~= nil and self.incomeLabel then
			self.incomePerSec = tonumber(data.incomePerSec) or 0
			self.incomeLabel.Text = string.format("+%s/s", formatMoney(self.incomePerSec))
		end
		if data.rebirths ~= nil and self.rebirthLabel then
			self.rebirths = tonumber(data.rebirths) or 0
			self.rebirthLabel.Text = "⭐ R" .. tostring(self.rebirths)
		end
	end)

	-- Bind BOTH StackUpdate (real server event!) and FoodStackUpdated (legacy fallback)
	RemoteGateway.OnClientEvent("StackUpdate", function(stackData: any)
		if typeof(stackData) == "table" then
			self:UpdateStack(#stackData)
		elseif type(stackData) == "number" then
			self:UpdateStack(stackData)
		end
	end)
	RemoteGateway.OnClientEvent("FoodStackUpdated", function(count: any, maxSlots: any)
		if type(count) == "number" then
			self:UpdateStack(count, if type(maxSlots) == "number" then maxSlots else nil)
		end
	end)

	RemoteGateway.OnClientEvent("BalanceUpdated", function(pct: number)
		if type(pct) == "number" then
			self:UpdateBalance(pct)
		end
	end)

	RemoteGateway.OnClientEvent("PortalStateUpdated", function(state: any)
		if typeof(state) == "table" then
			self:UpdatePortalStatus(state)
		end
	end)

	RemoteGateway.OnClientEvent("ShowToast", function(payload: any)
		if typeof(payload) == "table" and payload.message then
			UIComponents.ShowToast({
				message = tostring(payload.message),
				type = payload.type or "info",
				duration = payload.duration or 3.0,
			})
		elseif type(payload) == "string" then
			UIComponents.ShowToast({ message = payload, type = "info", duration = 3.0 })
		end
	end)

	-- Immediately pull current portal/weather state on join so top pill is NEVER stuck on "Carregando..."
	task.spawn(function()
		local ok, state = pcall(function()
			return RemoteGateway.InvokeServer("GetPortalState")
		end)
		if ok and typeof(state) == "table" then
			self:UpdatePortalStatus(state)
		end
	end)
end

function HUD:Show()
	self.isVisible = true
	if self.screenGui then
		self.screenGui.Enabled = true
	end
end

function HUD:Hide()
	self.isVisible = false
	if self.screenGui then
		self.screenGui.Enabled = false
	end
end

function HUD:Destroy()
	if self.screenGui then
		self.screenGui:Destroy()
		self.screenGui = nil
	end
end

return HUD
