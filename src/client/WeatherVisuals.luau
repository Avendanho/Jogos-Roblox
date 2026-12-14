--!strict
-- WeatherVisuals: Real dynamic rotating 3D weather effects inside & outside the Giant Kitchen!
-- Features:
--   * Real crisp 6-pointed spinning Snowflakes, Rain Streaks, Heat Embers, Swirling Leaves, Toxic Bubbles
--   * ZERO z-fighting floor frost (directly fades CountertopFloor.BlizzardFrostTex + 36 3D Snow Drifts + 14 Icicles!)
--   * Soft Volumetric Beam Sunbeams + real Lighting.SunRaysEffect + Terrain.Clouds (ZERO blocky Neon cubes!)
--   * Crystalline Screen Freeze Vignette Overlay ONLY during `blizzard` (clear center, breathing gusts!)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)
local StylizedTextures = require(ReplicatedStorage.shared.Config.StylizedTextures)

local WeatherVisuals = {}

type WeatherTheme = {
	clockTime: number,
	brightness: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	atmoColor: Color3,
	atmoDecay: Color3,
	atmoDensity: number,
	sunRaysIntensity: number,
	cloudCover: number,
	cloudColor: Color3,
	particleTex: string,
	particleColor: ColorSequence,
	particleRate: number,
	particleSpeed: NumberRange,
	particleSize: NumberSequence,
	particleAccel: Vector3,
	particleLifetime: NumberRange,
	particleLightEmission: number,
	particleRotSpeed: NumberRange,
	particleOrientation: Enum.ParticleOrientation,
	particleSquash: NumberSequence?,
	groundFolder: string?,
	screenFrostActive: boolean,
	screenTintTransparency: number,
}

local RAINBOW_COLOR_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 92, 118)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 224, 78)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(96, 242, 162)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(84, 206, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(218, 124, 255)),
})

local WEATHER_THEMES: { [string]: WeatherTheme } = {
	sunny = {
		clockTime = 13.8,
		brightness = 2.25,
		ambient = Color3.fromRGB(180, 168, 152),
		outdoorAmbient = Color3.fromRGB(190, 178, 162),
		atmoColor = Color3.fromRGB(175, 228, 255),
		atmoDecay = Color3.fromRGB(128, 200, 255),
		atmoDensity = 0.14,
		sunRaysIntensity = 0.06,
		cloudCover = 0.50,
		cloudColor = Color3.fromRGB(255, 252, 248),
		particleTex = StylizedTextures.EmberSpark,
		particleColor = ColorSequence.new(Color3.fromRGB(255, 246, 198)),
		particleRate = 14,
		particleSpeed = NumberRange.new(1, 3),
		particleSize = NumberSequence.new(0.52),
		particleAccel = Vector3.new(0.4, 0.5, 0),
		particleLifetime = NumberRange.new(4, 7),
		particleLightEmission = 0.7,
		particleRotSpeed = NumberRange.new(-40, 40),
		particleOrientation = Enum.ParticleOrientation.FacingCamera,
		groundFolder = nil,
		screenFrostActive = false,
		screenTintTransparency = 1,
	},
	heatwave = {
		clockTime = 16.2,
		brightness = 2.55,
		ambient = Color3.fromRGB(196, 156, 122),
		outdoorAmbient = Color3.fromRGB(218, 166, 114),
		atmoColor = Color3.fromRGB(255, 192, 128),
		atmoDecay = Color3.fromRGB(245, 138, 78),
		atmoDensity = 0.20,
		sunRaysIntensity = 0.22,
		cloudCover = 0.25,
		cloudColor = Color3.fromRGB(255, 232, 194),
		particleTex = StylizedTextures.EmberSpark,
		particleColor = ColorSequence.new(Color3.fromRGB(255, 224, 96), Color3.fromRGB(255, 106, 36)),
		particleRate = 58,
		particleSpeed = NumberRange.new(4, 10),
		particleSize = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.15) }),
		particleAccel = Vector3.new(1.5, 4.8, 0),
		particleLifetime = NumberRange.new(2.5, 4.5),
		particleLightEmission = 1.0,
		particleRotSpeed = NumberRange.new(-110, 110),
		particleOrientation = Enum.ParticleOrientation.FacingCamera,
		groundFolder = "HeatSunbeams",
		screenFrostActive = false,
		screenTintTransparency = 1,
	},
	blizzard = {
		clockTime = 11.4,
		brightness = 2.02,
		ambient = Color3.fromRGB(152, 184, 218),
		outdoorAmbient = Color3.fromRGB(174, 212, 242),
		atmoColor = Color3.fromRGB(216, 244, 255),
		atmoDecay = Color3.fromRGB(172, 222, 252),
		atmoDensity = 0.28,
		sunRaysIntensity = 0.0,
		cloudCover = 0.85,
		cloudColor = Color3.fromRGB(224, 242, 255),
		particleTex = StylizedTextures.Snowflake,
		particleColor = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(214, 244, 255)),
		particleRate = 115,
		particleSpeed = NumberRange.new(5, 11),
		particleSize = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.15), NumberSequenceKeypoint.new(0.5, 1.45), NumberSequenceKeypoint.new(1, 0.75) }),
		particleAccel = Vector3.new(7, -7.5, 2.5),
		particleLifetime = NumberRange.new(4.5, 7.5),
		particleLightEmission = 0.45,
		particleRotSpeed = NumberRange.new(-105, 105),
		particleOrientation = Enum.ParticleOrientation.FacingCamera,
		groundFolder = "SnowLayer",
		screenFrostActive = true,
		screenTintTransparency = 0.56,
	},
	storm = {
		clockTime = 15.2,
		brightness = 1.62,
		ambient = Color3.fromRGB(122, 138, 164),
		outdoorAmbient = Color3.fromRGB(132, 152, 182),
		atmoColor = Color3.fromRGB(124, 158, 194),
		atmoDecay = Color3.fromRGB(82, 114, 152),
		atmoDensity = 0.32,
		sunRaysIntensity = 0.0,
		cloudCover = 0.92,
		cloudColor = Color3.fromRGB(108, 126, 152),
		particleTex = StylizedTextures.RainStreak,
		particleColor = ColorSequence.new(Color3.fromRGB(194, 234, 255)),
		particleRate = 175,
		particleSpeed = NumberRange.new(34, 48),
		particleSize = NumberSequence.new(1.2),
		particleAccel = Vector3.new(5, -65, 0),
		particleLifetime = NumberRange.new(1.5, 2.6),
		particleLightEmission = 0.3,
		particleRotSpeed = NumberRange.new(0, 0),
		particleOrientation = Enum.ParticleOrientation.VelocityParallel,
		particleSquash = NumberSequence.new(0.85),
		groundFolder = "StormPuddles",
		screenFrostActive = false,
		screenTintTransparency = 1,
	},
	rainbow = {
		clockTime = 13.4,
		brightness = 2.45,
		ambient = Color3.fromRGB(194, 174, 210),
		outdoorAmbient = Color3.fromRGB(208, 188, 226),
		atmoColor = Color3.fromRGB(255, 210, 248),
		atmoDecay = Color3.fromRGB(185, 214, 255),
		atmoDensity = 0.16,
		sunRaysIntensity = 0.14,
		cloudCover = 0.42,
		cloudColor = Color3.fromRGB(255, 240, 255),
		particleTex = StylizedTextures.EmberSpark,
		particleColor = RAINBOW_COLOR_SEQ,
		particleRate = 85,
		particleSpeed = NumberRange.new(3, 7),
		particleSize = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.05), NumberSequenceKeypoint.new(1, 0.2) }),
		particleAccel = Vector3.new(2, 2.5, 0),
		particleLifetime = NumberRange.new(3.5, 6.0),
		particleLightEmission = 1.0,
		particleRotSpeed = NumberRange.new(-120, 120),
		particleOrientation = Enum.ParticleOrientation.FacingCamera,
		groundFolder = "RainbowArc",
		screenFrostActive = false,
		screenTintTransparency = 1,
	},
	windstorm = {
		clockTime = 14.5,
		brightness = 2.08,
		ambient = Color3.fromRGB(152, 178, 174),
		outdoorAmbient = Color3.fromRGB(164, 194, 190),
		atmoColor = Color3.fromRGB(178, 238, 228),
		atmoDecay = Color3.fromRGB(122, 206, 200),
		atmoDensity = 0.22,
		sunRaysIntensity = 0.04,
		cloudCover = 0.68,
		cloudColor = Color3.fromRGB(228, 246, 244),
		particleTex = StylizedTextures.WindLeaf,
		particleColor = ColorSequence.new(Color3.fromRGB(142, 246, 122), Color3.fromRGB(246, 224, 118)),
		particleRate = 95,
		particleSpeed = NumberRange.new(24, 38),
		particleSize = NumberSequence.new(1.15),
		particleAccel = Vector3.new(44, -2.5, 8),
		particleLifetime = NumberRange.new(2.4, 4.2),
		particleLightEmission = 0.2,
		particleRotSpeed = NumberRange.new(-260, 260),
		particleOrientation = Enum.ParticleOrientation.FacingCamera,
		groundFolder = nil,
		screenFrostActive = false,
		screenTintTransparency = 1,
	},
	toxic_fog = {
		clockTime = 17.4,
		brightness = 1.75,
		ambient = Color3.fromRGB(128, 170, 122),
		outdoorAmbient = Color3.fromRGB(142, 194, 126),
		atmoColor = Color3.fromRGB(146, 238, 132),
		atmoDecay = Color3.fromRGB(92, 176, 94),
		atmoDensity = 0.34,
		sunRaysIntensity = 0.0,
		cloudCover = 0.80,
		cloudColor = Color3.fromRGB(172, 226, 162),
		particleTex = StylizedTextures.ToxicBubble,
		particleColor = ColorSequence.new(Color3.fromRGB(164, 255, 112), Color3.fromRGB(96, 226, 84)),
		particleRate = 75,
		particleSpeed = NumberRange.new(2.5, 6.5),
		particleSize = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(0.8, 1.6), NumberSequenceKeypoint.new(1, 0) }),
		particleAccel = Vector3.new(1.5, 4.5, 1),
		particleLifetime = NumberRange.new(3.2, 5.5),
		particleLightEmission = 0.85,
		particleRotSpeed = NumberRange.new(-45, 45),
		particleOrientation = Enum.ParticleOrientation.FacingCamera,
		groundFolder = "ToxicMist",
		screenFrostActive = false,
		screenTintTransparency = 1,
	},
}

local ALL_GROUND_FOLDERS = { "SnowLayer", "StormPuddles", "HeatSunbeams", "RainbowArc", "ToxicMist" }

local currentWeather = ""
local weatherEmitters: { ParticleEmitter } = {}
local followPart: Part? = nil
local frostOverlay: ImageLabel? = nil
local beamFadeValue: NumberValue? = nil
local weatherAnimToken = 0
local initialized = false

local function ensureScreenOverlay(): ImageLabel
	if frostOverlay and frostOverlay.Parent then
		return frostOverlay
	end
	local player = Players.LocalPlayer
	local pgui = player:WaitForChild("PlayerGui")
	local gui = pgui:FindFirstChild("DDTF_WeatherOverlay")
	if not gui or not gui:IsA("ScreenGui") then
		local created = Instance.new("ScreenGui")
		created.Name = "DDTF_WeatherOverlay"
		created.IgnoreGuiInset = true
		created.ResetOnSpawn = false
		created.DisplayOrder = 2
		created.Parent = pgui
		gui = created
	end

	local img = gui:FindFirstChild("FrostVignette")
	if img and img:IsA("ImageLabel") then
		frostOverlay = img
		return img
	end

	local label = Instance.new("ImageLabel")
	label.Name = "FrostVignette"
	label.Size = UDim2.fromScale(1, 1)
	label.Position = UDim2.fromScale(0, 0)
	label.BackgroundTransparency = 1
	label.Image = StylizedTextures.FrostScreen
	label.ImageColor3 = Color3.new(1, 1, 1)
	label.ImageTransparency = 1
	label.ScaleType = Enum.ScaleType.Stretch
	label.Active = false
	label.Selectable = false
	label.Parent = gui

	frostOverlay = label
	return label
end

local function ensureWeatherEmitters()
	for i = #weatherEmitters, 1, -1 do
		if not weatherEmitters[i] or not weatherEmitters[i].Parent then
			table.remove(weatherEmitters, i)
		end
	end
	if #weatherEmitters > 0 then return end

	local container = workspace:FindFirstChild("DDTF_WeatherFX")
	if not container then
		container = Instance.new("Folder")
		container.Name = "DDTF_WeatherFX"
		container.Parent = workspace
	end

	local zones = {
		{ name = "WindowOutdoorFX", pos = Vector3.new(0, 76, -148), size = Vector3.new(190, 4, 28), rateScale = 1.0, sizeScale = 1.25 },
		{ name = "KitchenIndoorFX", pos = Vector3.new(0, 82, 0), size = Vector3.new(235, 4, 215), rateScale = 0.55, sizeScale = 1.0 },
		{ name = "PlayerLocalFX", pos = Vector3.new(0, 32, 30), size = Vector3.new(58, 3, 58), rateScale = 0.48, sizeScale = 0.85, followPlayer = true },
	}

	for _, z in ipairs(zones) do
		local p = container:FindFirstChild(z.name)
		if not p then
			local part = Instance.new("Part")
			part.Name = z.name
			part.Size = z.size
			part.Position = z.pos
			part.Anchored = true
			part.CanCollide = false
			part.Transparency = 1
			part.CastShadow = false
			part.Parent = container
			p = part
		end
		if z.followPlayer and p:IsA("Part") then
			followPart = p
		end

		local em = p:FindFirstChildOfClass("ParticleEmitter")
		if not em then
			em = Instance.new("ParticleEmitter")
			em.Name = "WeatherParticles"
			em.EmissionDirection = Enum.NormalId.Bottom
			em.SpreadAngle = Vector2.new(28, 28)
			em.Rotation = NumberRange.new(0, 360)
			em.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.85),
				NumberSequenceKeypoint.new(0.15, 0.05),
				NumberSequenceKeypoint.new(0.85, 0.10),
				NumberSequenceKeypoint.new(1, 1),
			})
			em:SetAttribute("RateScale", z.rateScale)
			em:SetAttribute("SizeScale", z.sizeScale)
			em.Parent = p
		end
		table.insert(weatherEmitters, em)
	end
end

-- Smoothly fade volumetric HeatSunbeams Beams using a NumberValue (ZERO blocky cubes!)
local function setVolumetricSunbeams(active: boolean)
	local hub = workspace:FindFirstChild("DDTF_Hub")
	local heatFolder = hub and hub:FindFirstChild("WeatherGroundFX") and hub.WeatherGroundFX:FindFirstChild("HeatSunbeams")
	if not heatFolder then return end

	if not beamFadeValue then
		local nv = Instance.new("NumberValue")
		nv.Value = 0
		nv.Changed:Connect(function(v: number)
			local h = workspace:FindFirstChild("DDTF_Hub")
			local hf = h and h:FindFirstChild("WeatherGroundFX") and h.WeatherGroundFX:FindFirstChild("HeatSunbeams")
			if not hf then return end
			for _, d in ipairs(hf:GetDescendants()) do
				if d:IsA("Beam") then
					d.Enabled = v > 0.01
					local peakT = 1 - v * 0.42 -- silky translucent golden god-rays (never solid!)
					d.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.22, peakT),
						NumberSequenceKeypoint.new(0.68, math.min(1, peakT + 0.14)),
						NumberSequenceKeypoint.new(1, 1),
					})
				end
			end
		end)
		beamFadeValue = nv
	end

	TweenService:Create(beamFadeValue :: NumberValue, TweenInfo.new(2.0, Enum.EasingStyle.Sine), {
		Value = if active then 1 else 0,
	}):Play()
end

local function transitionGroundFX(activeFolderName: string?)
	local hub = workspace:FindFirstChild("DDTF_Hub")
	local fxRoot = hub and hub:FindFirstChild("WeatherGroundFX")
	local tweenInfo = TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	-- Smoothly fade zero-z-fighting BlizzardFrostTex directly on CountertopFloor!
	local room = hub and hub:FindFirstChild("GiantKitchenRoom")
	local floor = room and room:FindFirstChild("CountertopFloor")
	if floor and floor:IsA("BasePart") then
		local frostTex = floor:FindFirstChild("BlizzardFrostTex")
		if frostTex and frostTex:IsA("Texture") then
			local targetT = if activeFolderName == "SnowLayer" then ((frostTex:GetAttribute("TargetTransparency") :: number?) or 0.36) else 1
			TweenService:Create(frostTex, tweenInfo, { Transparency = targetT }):Play()
		end
		TweenService:Create(floor, tweenInfo, {
			Color = if activeFolderName == "SnowLayer" then Color3.fromRGB(234, 248, 255) else Color3.fromRGB(255, 248, 236),
		}):Play()
	end

	setVolumetricSunbeams(activeFolderName == "HeatSunbeams")

	if not fxRoot then return end
	for _, folderName in ipairs(ALL_GROUND_FOLDERS) do
		local folder = fxRoot:FindFirstChild(folderName)
		if folder then
			local isOn = (folderName == activeFolderName)
			for _, desc in ipairs(folder:GetDescendants()) do
				if desc:IsA("BasePart") and desc:GetAttribute("TargetTransparency") ~= nil then
					local targetT = if isOn then (desc:GetAttribute("TargetTransparency") :: number) else 1
					TweenService:Create(desc, tweenInfo, { Transparency = targetT }):Play()
				elseif desc:IsA("Texture") and desc:GetAttribute("TargetTransparency") ~= nil then
					local targetT = if isOn then (desc:GetAttribute("TargetTransparency") :: number) else 1
					TweenService:Create(desc, tweenInfo, { Transparency = targetT }):Play()
				elseif desc:IsA("ParticleEmitter") and desc:GetAttribute("TargetRate") ~= nil then
					desc.Rate = if isOn then (desc:GetAttribute("TargetRate") :: number) else 0
				end
			end
		end
	end
end

local function scaleNumberSequence(seq: NumberSequence, mult: number): NumberSequence
	local kps: { NumberSequenceKeypoint } = {}
	for _, kp in ipairs(seq.Keypoints) do
		table.insert(kps, NumberSequenceKeypoint.new(kp.Time, kp.Value * mult, kp.Envelope * mult))
	end
	return NumberSequence.new(kps)
end

function WeatherVisuals.ApplyWeather(weatherId: string)
	local theme = WEATHER_THEMES[weatherId] or WEATHER_THEMES.sunny
	if currentWeather == weatherId then return end
	currentWeather = weatherId
	weatherAnimToken += 1
	local myToken = weatherAnimToken

	ensureWeatherEmitters()
	local overlay = ensureScreenOverlay()

	local tweenInfo = TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(Lighting, tweenInfo, {
		ClockTime = theme.clockTime,
		Brightness = theme.brightness,
		Ambient = theme.ambient,
		OutdoorAmbient = theme.outdoorAmbient,
	}):Play()

	local atmo = Lighting:FindFirstChild("DDTF_Atmosphere") or Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo and atmo:IsA("Atmosphere") then
		TweenService:Create(atmo, tweenInfo, {
			Color = theme.atmoColor,
			Decay = theme.atmoDecay,
			Density = theme.atmoDensity,
		}):Play()
	end

	local sunRays = Lighting:FindFirstChild("DDTF_SunRays") or Lighting:FindFirstChildOfClass("SunRaysEffect")
	if sunRays and sunRays:IsA("SunRaysEffect") then
		TweenService:Create(sunRays, tweenInfo, { Intensity = theme.sunRaysIntensity }):Play()
	end

	local terrain = workspace:FindFirstChildOfClass("Terrain")
	local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		TweenService:Create(clouds, tweenInfo, {
			Cover = theme.cloudCover,
			Color = theme.cloudColor,
		}):Play()
	end

	transitionGroundFX(theme.groundFolder)

	for _, em in ipairs(weatherEmitters) do
		local rateScale = (em:GetAttribute("RateScale") :: number?) or 1
		local sizeScale = (em:GetAttribute("SizeScale") :: number?) or 1
		em.Texture = theme.particleTex
		em.Color = theme.particleColor
		em.Rate = math.max(4, math.floor(theme.particleRate * rateScale))
		em.Speed = theme.particleSpeed
		em.Size = scaleNumberSequence(theme.particleSize, sizeScale)
		em.Acceleration = theme.particleAccel
		em.Lifetime = theme.particleLifetime
		em.LightEmission = theme.particleLightEmission
		em.RotSpeed = theme.particleRotSpeed
		em.Orientation = theme.particleOrientation
		em.Squash = theme.particleSquash or NumberSequence.new(0)
	end

	-- Crystalline Frost Screen Vignette ONLY during Blizzard (never leaks into heatwave/other weathers!)
	if theme.screenFrostActive then
		overlay.ImageColor3 = Color3.new(1, 1, 1)
		TweenService:Create(overlay, TweenInfo.new(2.0, Enum.EasingStyle.Sine), {
			ImageTransparency = theme.screenTintTransparency,
		}):Play()

		task.spawn(function()
			task.wait(2.2)
			while myToken == weatherAnimToken and overlay.Parent do
				local chillTarget = if math.random() < 0.38 then 0.48 else 0.56
				TweenService:Create(overlay, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					ImageTransparency = chillTarget,
				}):Play()
				task.wait(3.2)
				if myToken ~= weatherAnimToken then break end
				TweenService:Create(overlay, TweenInfo.new(3.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					ImageTransparency = 0.68,
				}):Play()
				task.wait(3.6)
			end
		end)
	else
		TweenService:Create(overlay, TweenInfo.new(1.8, Enum.EasingStyle.Sine), {
			ImageTransparency = 1,
		}):Play()
	end

	-- Distant Lightning Flashes during `storm`
	if weatherId == "storm" then
		task.spawn(function()
			while myToken == weatherAnimToken do
				task.wait(math.random(6, 11))
				if myToken ~= weatherAnimToken then break end
				Lighting.Brightness = theme.brightness + 1.2
				task.wait(0.10)
				Lighting.Brightness = theme.brightness
				task.wait(0.08)
				Lighting.Brightness = theme.brightness + 0.75
				task.wait(0.11)
				Lighting.Brightness = theme.brightness
			end
		end)
	end
end

function WeatherVisuals.Initialize()
	if initialized then return end
	initialized = true

	ensureScreenOverlay()
	ensureWeatherEmitters()

	RunService.Heartbeat:Connect(function()
		if not followPart or not followPart.Parent then return end
		local player = Players.LocalPlayer
		local char = player and player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			followPart.Position = Vector3.new(hrp.Position.X, math.min(92, hrp.Position.Y + 28), hrp.Position.Z)
		end
	end)

	WeatherVisuals.ApplyWeather("sunny")

	RemoteGateway.OnClientEvent("PortalStateUpdated", function(data: any)
		if typeof(data) == "table" then
			local wId = data.activeWeatherId or data.weatherId
			if wId then
				WeatherVisuals.ApplyWeather(tostring(wId))
			end
		end
	end)

	task.spawn(function()
		local ok, state = pcall(function()
			return RemoteGateway.InvokeServer("GetPortalState")
		end)
		if ok and typeof(state) == "table" then
			local wId = state.activeWeatherId or state.weatherId
			if wId then
				WeatherVisuals.ApplyWeather(tostring(wId))
			end
		end
	end)

	print("[WeatherVisuals] V2 3D Weather (Real Snowflakes, Zero-Z-Fight Snow Floor, Volumetric Sunbeams & Frost Screen) initialized")
end

return WeatherVisuals
