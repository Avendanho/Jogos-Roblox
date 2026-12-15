--!strict
-- PortalTransformFX (Client):
--   1. Continuously animates the 4-layer Swirling Portal Vortex (counter-rotating spirals + gentle pulse!)
--   2. Preloads all stylized portal textures via ContentProvider so cross-fades NEVER flicker blank
--   3. Plays a smooth volumetric transformation spectacle on PortalTransforming:
--      * Feathered volumetric Beam column (ZERO solid cylinder caps or ceiling clipping!)
--      * True HOLLOW glowing expanding Shockwave Ring built from twin 180-deg curved Beams!
--      * Star burst + subtle nearby camera shake + SFX + bold non-blocking top banner!

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)
local StylizedTextures = require(ReplicatedStorage.shared.Config.StylizedTextures)
local SoundManager = require(script.Parent.SoundManager)

local PortalTransformFX = {}

local initialized = false
local activeBannerToken = 0
local swirlAngle = 0
local ringAngle = 0

local function ensureBannerGui(): ScreenGui
	local player = Players.LocalPlayer
	local pgui = player:WaitForChild("PlayerGui")
	local existing = pgui:FindFirstChild("DDTF_PortalBanner")
	if existing and existing:IsA("ScreenGui") then
		return existing
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "DDTF_PortalBanner"
	gui.IgnoreGuiInset = false
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Parent = pgui
	return gui
end

local function showTransformBanner(worldIcon: string, worldName: string, accentColor: Color3)
	activeBannerToken += 1
	local myToken = activeBannerToken
	local gui = ensureBannerGui()
	gui:ClearAllChildren()

	local pill = Instance.new("Frame")
	pill.Name = "TransformBanner"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Size = UDim2.new(0, 420, 0, 68)
	pill.Position = UDim2.new(0.5, 0, 0, -90)
	pill.BackgroundColor3 = Color3.fromRGB(28, 22, 42)
	pill.BackgroundTransparency = 0.06
	pill.BorderSizePixel = 0
	pill.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 20)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Color = accentColor
	stroke.Thickness = 4
	stroke.Parent = pill

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -24, 0, 20)
	sub.Position = UDim2.new(0, 12, 0, 6)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.FredokaOne
	sub.Text = "✨ PORTAL TRANSFORMADO! ✨"
	sub.TextColor3 = accentColor
	sub.TextScaled = true
	sub.Parent = pill

	local main = Instance.new("TextLabel")
	main.Size = UDim2.new(1, -24, 0, 34)
	main.Position = UDim2.new(0, 12, 0, 27)
	main.BackgroundTransparency = 1
	main.Font = Enum.Font.FredokaOne
	main.Text = string.format("%s %s", worldIcon, string.upper(worldName))
	main.TextColor3 = Color3.new(1, 1, 1)
	main.TextStrokeColor3 = Color3.fromRGB(14, 10, 24)
	main.TextStrokeTransparency = 0.15
	main.TextScaled = true
	main.Parent = pill

	TweenService:Create(pill, TweenInfo.new(0.52, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 114),
	}):Play()

	task.delay(3.2, function()
		if myToken ~= activeBannerToken or not pill.Parent then return end
		local out = TweenService:Create(pill, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -90),
		})
		out:Play()
		out.Completed:Connect(function()
			if pill.Parent then pill:Destroy() end
		end)
	end)
end

-- Creates a TRUE HOLLOW glowing horizontal ring using two 180-deg curved Beams (ZERO solid filled disc!)
local function spawnHollowBeamRing(parent: Instance, yStart: number, yEnd: number, rStart: number, rEnd: number, width: number, color: Color3, duration: number)
	local anchor = Instance.new("Part")
	anchor.Name = "HollowRingAnchor"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Position = Vector3.new(0, yStart, 0)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Parent = parent

	local aL = Instance.new("Attachment")
	aL.Position = Vector3.new(-rStart, 0, 0)
	aL.Orientation = Vector3.new(0, 0, 90)
	aL.Parent = anchor

	local aR = Instance.new("Attachment")
	aR.Position = Vector3.new(rStart, 0, 0)
	aR.Orientation = Vector3.new(0, 0, 90)
	aR.Parent = anchor

	local beams: { Beam } = {}
	for _, sign in ipairs({ -1, 1 }) do
		local b = Instance.new("Beam")
		b.Attachment0 = aL
		b.Attachment1 = aR
		b.Color = ColorSequence.new(color)
		b.LightEmission = 1
		b.LightInfluence = 0
		b.FaceCamera = true
		b.Width0 = width
		b.Width1 = width
		b.Segments = 24
		b.CurveSize0 = sign * rStart * 1.333
		b.CurveSize1 = sign * rStart * 1.333
		b.Transparency = NumberSequence.new(0.1)
		b.Parent = anchor
		table.insert(beams, b)
	end

	local t0 = os.clock()
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local alpha = math.clamp((os.clock() - t0) / duration, 0, 1)
		if not anchor.Parent then
			if conn then conn:Disconnect() end
			return
		end
		local eased = 1 - ((1 - alpha) ^ 3)
		local r = rStart + (rEnd - rStart) * eased
		local y = yStart + (yEnd - yStart) * eased
		anchor.Position = Vector3.new(0, y, 0)
		aL.Position = Vector3.new(-r, 0, 0)
		aR.Position = Vector3.new(r, 0, 0)
		local tr = 0.10 + 0.90 * (alpha ^ 1.5)
		local w = math.max(0.2, width * (1 - alpha * 0.65))
		for idx, b in ipairs(beams) do
			local sign = if idx == 1 then -1 else 1
			b.CurveSize0 = sign * r * 1.333
			b.CurveSize1 = sign * r * 1.333
			b.Width0 = w
			b.Width1 = w
			b.Transparency = NumberSequence.new(tr)
		end
		if alpha >= 1 then
			if conn then conn:Disconnect() end
			anchor:Destroy()
		end
	end)
end

local function triggerSubtleCameraShake(duration: number, magnitude: number)
	local player = Players.LocalPlayer
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hrp:IsA("BasePart") or not hum then return end
	local dist = (hrp.Position - Vector3.new(0, 4, 0)).Magnitude
	if dist > 125 then return end

	local falloff = math.clamp(1 - (dist / 125), 0.15, 1)
	local t0 = os.clock()
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - t0
		if elapsed >= duration or not hum.Parent then
			if hum.Parent then hum.CameraOffset = Vector3.zero end
			if conn then conn:Disconnect() end
			return
		end
		local amp = magnitude * falloff * (1 - elapsed / duration)
		hum.CameraOffset = Vector3.new(
			(math.random() * 2 - 1) * amp,
			(math.random() * 2 - 1) * amp,
			0
		)
	end)
end

function PortalTransformFX.PlayTransform(payload: { [string]: any })
	local accentColor = if typeof(payload.portalColor) == "Color3" then payload.portalColor else Color3.fromRGB(96, 232, 255)
	local worldName = tostring(payload.worldName or "Novo Mundo")
	local worldIcon = tostring(payload.worldIcon or "🌀")

	local fxFolder = Instance.new("Folder")
	fxFolder.Name = "DDTF_PortalTransformFX"
	fxFolder.Parent = workspace

	-- 1) Feathered Volumetric Vertical Beam (STRICTLY below ceiling 112 -> ZERO hard cylinder cap!)
	local beamHolder = Instance.new("Part")
	beamHolder.Size = Vector3.new(2, 2, 2)
	beamHolder.Position = Vector3.new(0, 56, 0)
	beamHolder.Anchored = true
	beamHolder.CanCollide = false
	beamHolder.Transparency = 1
	beamHolder.Parent = fxFolder

	local aBot = Instance.new("Attachment")
	aBot.WorldPosition = Vector3.new(0, 1.8, 0)
	aBot.Parent = beamHolder
	local aTop = Instance.new("Attachment")
	aTop.WorldPosition = Vector3.new(0, 110.5, 0)
	aTop.Parent = beamHolder

	local outerBeam = Instance.new("Beam")
	outerBeam.Attachment0 = aBot
	outerBeam.Attachment1 = aTop
	outerBeam.Texture = StylizedTextures.SunbeamSoftShaft
	outerBeam.TextureMode = Enum.TextureMode.Stretch
	outerBeam.FaceCamera = true
	outerBeam.LightEmission = 1
	outerBeam.LightInfluence = 0
	outerBeam.Color = ColorSequence.new(accentColor, Color3.new(1, 1, 1))
	outerBeam.Width0 = 8
	outerBeam.Width1 = 10
	outerBeam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.75),
		NumberSequenceKeypoint.new(0.2, 0.18),
		NumberSequenceKeypoint.new(0.8, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	outerBeam.Parent = beamHolder

	local beamLight = Instance.new("PointLight")
	beamLight.Color = accentColor
	beamLight.Brightness = 3.8
	beamLight.Range = 88
	beamLight.Parent = beamHolder

	-- Smooth width swell during Phase 1
	TweenService:Create(outerBeam, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Width0 = 28,
		Width1 = 22,
	}):Play()

	-- 3 True Hollow Rising Energy Rings wrapping the portal column!
	for i = 1, 3 do
		task.delay((i - 1) * 0.10, function()
			if fxFolder.Parent then
				spawnHollowBeamRing(fxFolder, 2.5 + i * 3, 44 + i * 10, 12, 22, 1.8, if i % 2 == 1 then accentColor else Color3.new(1, 1, 1), 0.75)
			end
		end)
	end

	SoundManager.PlaySFX("PortalExtract", 0.85)
	triggerSubtleCameraShake(0.55, 0.45)

	-- 2) Peak Flash at t = 0.48s: True Hollow Expanding Shockwave sweeps outward over the 45-stud PortalThemeCircle!
	task.delay(0.48, function()
		if not fxFolder.Parent then return end
		spawnHollowBeamRing(fxFolder, 2.2, 2.4, 8, 47, 3.2, accentColor, 0.78)
		spawnHollowBeamRing(fxFolder, 2.6, 2.8, 5, 42, 1.6, Color3.new(1, 1, 1), 0.68)

		local burstAnchor = Instance.new("Part")
		burstAnchor.Size = Vector3.new(6, 6, 6)
		burstAnchor.Position = Vector3.new(0, 10, 0)
		burstAnchor.Anchored = true
		burstAnchor.CanCollide = false
		burstAnchor.Transparency = 1
		burstAnchor.Parent = fxFolder

		local stars = Instance.new("ParticleEmitter")
		stars.Texture = StylizedTextures.EmberSpark
		stars.Rate = 0
		stars.Speed = NumberRange.new(26, 52)
		stars.Lifetime = NumberRange.new(0.9, 1.6)
		stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3.2), NumberSequenceKeypoint.new(1, 0) })
		stars.RotSpeed = NumberRange.new(-180, 180)
		stars.SpreadAngle = Vector2.new(180, 180)
		stars.Color = ColorSequence.new(Color3.new(1, 1, 1), accentColor)
		stars.LightEmission = 1
		stars.Parent = burstAnchor
		stars:Emit(72)

		TweenService:Create(outerBeam, TweenInfo.new(0.68, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Width0 = 0,
			Width1 = 0,
		}):Play()
		TweenService:Create(beamLight, TweenInfo.new(0.68), { Brightness = 0 }):Play()

		SoundManager.PlaySFX("PortalExtract", 1.25)
		showTransformBanner(worldIcon, worldName, accentColor)
	end)

	task.delay(2.4, function()
		if fxFolder.Parent then
			fxFolder:Destroy()
		end
	end)
end

function PortalTransformFX.Initialize()
	if initialized then return end
	initialized = true

	-- Preload all portal textures & vortex sprites asynchronously so smooth transitions NEVER flash blank!
	task.spawn(function()
		local toPreload: { string } = {}
		for _, id in pairs(StylizedTextures) do
			if type(id) == "string" then
				table.insert(toPreload, id)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(toPreload)
		end)
	end)

	-- Continuous 60 FPS Swirling Portal Vortex animation (counter-rotating spirals + gentle core pulse!)
	RunService.RenderStepped:Connect(function(dt: number)
		local hub = workspace:FindFirstChild("DDTF_Hub")
		local portal = hub and hub:FindFirstChild("CentralPortal")
		local rig = portal and portal:FindFirstChild("VortexRig")
		if not rig then return end

		swirlAngle = (swirlAngle + dt * 1.25) % (math.pi * 2)
		ringAngle = (ringAngle - dt * 1.85) % (math.pi * 2)

		local swirl = rig:FindFirstChild("VortexSwirlLayer")
		if swirl and swirl:IsA("BasePart") then
			swirl.CFrame = CFrame.new(0, 12.4, 0) * CFrame.Angles(0, 0, swirlAngle)
		end
		local rings = rig:FindFirstChild("VortexRingsLayer")
		if rings and rings:IsA("BasePart") then
			rings.CFrame = CFrame.new(0, 12.4, 0) * CFrame.Angles(0, 0, ringAngle)
		end
		local core = rig:FindFirstChild("VortexCoreDisc")
		if core and core:IsA("BasePart") then
			core.Transparency = 0.64 + math.sin(os.clock() * 2.6) * 0.08
		end
	end)

	RemoteGateway.OnClientEvent("PortalTransforming", function(payload: any)
		if typeof(payload) == "table" then
			PortalTransformFX.PlayTransform(payload)
		end
	end)

	print("[PortalTransformFX] Swirling Portal Vortex & Volumetric Transformation FX initialized")
end

return PortalTransformFX
