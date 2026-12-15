--!strict
-- HubBuilder: "A Grande Bancada do Chef" — Enclosed Giant Kitchen Lobby (Micro-Chef Scale!).
-- Flagship Roblox Stylized Quality (Adopt Me! / Restaurant Tycoon 2 / Pet Simulator 99):
--   * V2 Hand-painted AO textures (Terrazzo Café Floor, Honey-Oak Planks w/ knots & pegs,
--     Painted Bakery Wainscoting, Patisserie Motif Wallpaper, Café Stone Checkerboard)
--   * ZERO Z-Fighting (100% disjoint floor runners, strict vertical elevation tiers, butt-jointed walls)
--   * Soft Volumetric Beam Sunbeams + real Sky/Clouds/SunRaysEffect (ZERO blocky Neon light cubes!)
--   * 9 Bespoke Sculpted Non-Boxy Portals + 4-Layer Counter-Rotating Swirling Vortex + World Particles
--   * Gradual 1.25s Choreographed World Transition (staggered radial prop wave + dual-texture floor crossfade!)
--   * Full-Height Anti-Jump Glass Patisserie Boutique Bases (sleek arched conservatory roof,
--     ZERO kiosk awning, owner-exempt LaserGate CollisionGroups, open Magical Free-Roaming Food Habitat!)

local InsertService = game:GetService("InsertService")
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local WorldCatalog = require(ReplicatedStorage.shared.Config.WorldCatalog)
local KitchenKitAssets = require(ReplicatedStorage.shared.Config.KitchenKitAssets)
local StylizedTextures = require(ReplicatedStorage.shared.Config.StylizedTextures)

local HubBuilder = {}

local WORLD_TO_PORTAL_KIT: { [string]: string } = {
	ice_cream_kingdom = "portal_ice_cream",
	pasta_village = "portal_pasta",
	bbq_volcano = "portal_bbq",
	bakery_town = "portal_bakery",
	fruit_orchard = "portal_fruit",
	fast_food_factory = "portal_fastfood",
	tokyo_night_market = "portal_nightmarket",
	cheese_citadel = "portal_cheese",
	cosmic_kitchen = "portal_cosmic",
}

type PortalCircleTheme = {
	floorTex: string,
	tileStuds: number,
	floorColor: Color3,
	bevelColor: Color3,
	neonColor: Color3,
	medallionColor: Color3,
	vortexPrimary: Color3,
	vortexSecondary: Color3,
	pourTex: string,
	pourColorA: Color3,
	pourColorB: Color3,
	pourRate: number,
	pourSize: number,
	propStyle: string,
}

local PORTAL_CIRCLE_THEMES: { [string]: PortalCircleTheme } = {
	ice_cream_kingdom = {
		floorTex = StylizedTextures.IceGlacierTile,
		tileStuds = 16,
		floorColor = Color3.fromRGB(168, 228, 252),
		bevelColor = Color3.fromRGB(96, 192, 245),
		neonColor = Color3.fromRGB(82, 224, 255),
		medallionColor = Color3.fromRGB(204, 242, 255),
		vortexPrimary = Color3.fromRGB(92, 234, 255),
		vortexSecondary = Color3.fromRGB(255, 132, 206),
		pourTex = StylizedTextures.Snowflake,
		pourColorA = Color3.fromRGB(255, 255, 255),
		pourColorB = Color3.fromRGB(186, 240, 255),
		pourRate = 28,
		pourSize = 1.2,
		propStyle = "ice_cream",
	},
	pasta_village = {
		floorTex = StylizedTextures.CheckeredItalian,
		tileStuds = 12,
		floorColor = Color3.fromRGB(255, 248, 240),
		bevelColor = Color3.fromRGB(64, 158, 76),
		neonColor = Color3.fromRGB(255, 212, 74),
		medallionColor = Color3.fromRGB(255, 242, 210),
		vortexPrimary = Color3.fromRGB(255, 210, 68),
		vortexSecondary = Color3.fromRGB(255, 86, 62),
		pourTex = StylizedTextures.EmberSpark,
		pourColorA = Color3.fromRGB(255, 238, 156),
		pourColorB = Color3.fromRGB(255, 128, 76),
		pourRate = 22,
		pourSize = 1.0,
		propStyle = "pasta",
	},
	bbq_volcano = {
		floorTex = StylizedTextures.BbqEmbersGrate,
		tileStuds = 12,
		floorColor = Color3.fromRGB(255, 224, 198),
		bevelColor = Color3.fromRGB(58, 52, 62),
		neonColor = Color3.fromRGB(255, 114, 34),
		medallionColor = Color3.fromRGB(78, 66, 74),
		vortexPrimary = Color3.fromRGB(255, 112, 28),
		vortexSecondary = Color3.fromRGB(255, 226, 72),
		pourTex = StylizedTextures.EmberSpark,
		pourColorA = Color3.fromRGB(255, 212, 78),
		pourColorB = Color3.fromRGB(255, 72, 24),
		pourRate = 36,
		pourSize = 1.15,
		propStyle = "bbq",
	},
	bakery_town = {
		floorTex = StylizedTextures.BakeryTerracotta,
		tileStuds = 14,
		floorColor = Color3.fromRGB(255, 236, 212),
		bevelColor = Color3.fromRGB(214, 142, 72),
		neonColor = Color3.fromRGB(255, 218, 108),
		medallionColor = Color3.fromRGB(248, 216, 168),
		vortexPrimary = Color3.fromRGB(255, 196, 86),
		vortexSecondary = Color3.fromRGB(255, 246, 206),
		pourTex = StylizedTextures.EmberSpark,
		pourColorA = Color3.fromRGB(255, 244, 212),
		pourColorB = Color3.fromRGB(248, 184, 92),
		pourRate = 20,
		pourSize = 0.95,
		propStyle = "bakery",
	},
	fruit_orchard = {
		floorTex = StylizedTextures.WoodHoneyPlanks,
		tileStuds = 14,
		floorColor = Color3.fromRGB(252, 238, 204),
		bevelColor = Color3.fromRGB(76, 188, 92),
		neonColor = Color3.fromRGB(142, 244, 96),
		medallionColor = Color3.fromRGB(242, 220, 166),
		vortexPrimary = Color3.fromRGB(92, 236, 116),
		vortexSecondary = Color3.fromRGB(255, 96, 128),
		pourTex = StylizedTextures.WindLeaf,
		pourColorA = Color3.fromRGB(122, 242, 114),
		pourColorB = Color3.fromRGB(255, 218, 86),
		pourRate = 22,
		pourSize = 1.05,
		propStyle = "fruit",
	},
	fast_food_factory = {
		floorTex = StylizedTextures.DinerCheckered,
		tileStuds = 12,
		floorColor = Color3.fromRGB(255, 255, 255),
		bevelColor = Color3.fromRGB(224, 52, 64),
		neonColor = Color3.fromRGB(255, 216, 48),
		medallionColor = Color3.fromRGB(238, 64, 74),
		vortexPrimary = Color3.fromRGB(255, 68, 82),
		vortexSecondary = Color3.fromRGB(255, 216, 56),
		pourTex = StylizedTextures.EmberSpark,
		pourColorA = Color3.fromRGB(255, 224, 74),
		pourColorB = Color3.fromRGB(255, 76, 86),
		pourRate = 26,
		pourSize = 1.05,
		propStyle = "fastfood",
	},
	tokyo_night_market = {
		floorTex = StylizedTextures.NightmarketNeon,
		tileStuds = 12,
		floorColor = Color3.fromRGB(232, 232, 255),
		bevelColor = Color3.fromRGB(36, 30, 60),
		neonColor = Color3.fromRGB(255, 76, 178),
		medallionColor = Color3.fromRGB(48, 40, 82),
		vortexPrimary = Color3.fromRGB(255, 72, 186),
		vortexSecondary = Color3.fromRGB(54, 238, 255),
		pourTex = StylizedTextures.EmberSpark,
		pourColorA = Color3.fromRGB(255, 94, 198),
		pourColorB = Color3.fromRGB(64, 240, 255),
		pourRate = 30,
		pourSize = 1.1,
		propStyle = "nightmarket",
	},
	cheese_citadel = {
		floorTex = StylizedTextures.CheeseSwiss,
		tileStuds = 14,
		floorColor = Color3.fromRGB(255, 246, 206),
		bevelColor = Color3.fromRGB(232, 152, 24),
		neonColor = Color3.fromRGB(255, 224, 68),
		medallionColor = Color3.fromRGB(255, 212, 72),
		vortexPrimary = Color3.fromRGB(255, 216, 62),
		vortexSecondary = Color3.fromRGB(255, 246, 174),
		pourTex = StylizedTextures.ToxicBubble,
		pourColorA = Color3.fromRGB(255, 228, 92),
		pourColorB = Color3.fromRGB(255, 182, 42),
		pourRate = 20,
		pourSize = 1.15,
		propStyle = "cheese",
	},
	cosmic_kitchen = {
		floorTex = StylizedTextures.CosmicGalaxy,
		tileStuds = 18,
		floorColor = Color3.fromRGB(236, 224, 255),
		bevelColor = Color3.fromRGB(42, 24, 92),
		neonColor = Color3.fromRGB(64, 236, 255),
		medallionColor = Color3.fromRGB(68, 34, 132),
		vortexPrimary = Color3.fromRGB(142, 76, 255),
		vortexSecondary = Color3.fromRGB(62, 240, 255),
		pourTex = StylizedTextures.EmberSpark,
		pourColorA = Color3.fromRGB(72, 242, 255),
		pourColorB = Color3.fromRGB(232, 108, 255),
		pourRate = 34,
		pourSize = 1.2,
		propStyle = "cosmic",
	},
}

local PLOT_ACCENT_COLORS = {
	Color3.fromRGB(232, 74, 95),
	Color3.fromRGB(246, 142, 54),
	Color3.fromRGB(242, 196, 56),
	Color3.fromRGB(72, 198, 134),
	Color3.fromRGB(64, 178, 242),
	Color3.fromRGB(156, 98, 245),
	Color3.fromRGB(245, 118, 178),
	Color3.fromRGB(235, 108, 76),
}

local transformToken = 0

-- =============================================================================
-- COLLISION GROUPS SETUP (OWNER PASSES FREELY THROUGH OWN LOCKED BASE!)
-- =============================================================================

local function ensureBaseCollisionGroups()
	for i = 1, WorldCatalog.Base.PlotCount do
		local ownerGrp = "BaseOwner_" .. tostring(i)
		local barrierGrp = "BaseBarrier_" .. tostring(i)
		pcall(function() PhysicsService:RegisterCollisionGroup(ownerGrp) end)
		pcall(function() PhysicsService:RegisterCollisionGroup(barrierGrp) end)
	end
	for i = 1, WorldCatalog.Base.PlotCount do
		local ownerGrp = "BaseOwner_" .. tostring(i)
		local barrierGrp = "BaseBarrier_" .. tostring(i)
		pcall(function()
			PhysicsService:CollisionGroupSetCollidable(barrierGrp, ownerGrp, false)
		end)
	end
end

-- =============================================================================
-- KITCHENKIT LOADER & CACHE (ServerStorage.DDTF_KitchenKit)
-- =============================================================================

local function getOrCreateKitFolder(): Folder
	local folder = ServerStorage:FindFirstChild("DDTF_KitchenKit")
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = "DDTF_KitchenKit"
	created.Parent = ServerStorage
	return created
end

local function normalizeLoadedTemplate(root: Instance, assetName: string): Model
	local model = Instance.new("Model")
	model.Name = assetName

	local parts: { BasePart } = {}
	for _, desc in ipairs(root:GetDescendants()) do
		if desc:IsA("BasePart") then
			table.insert(parts, desc)
		end
	end
	if root:IsA("BasePart") then
		table.insert(parts, root)
	end

	local isPortal = string.sub(assetName, 1, 7) == "portal_"

	for _, part in ipairs(parts) do
		part.Anchored = true
		part.CanCollide = not isPortal
		part.Material = Enum.Material.SmoothPlastic
		part.MaterialVariant = ""
		part.Reflectance = 0
		part.CastShadow = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
	end

	if #parts > 0 then
		model.PrimaryPart = parts[1]
	end
	return model
end

function HubBuilder.PreloadKitchenKit(forceReload: boolean?): number
	local folder = getOrCreateKitFolder()
	if forceReload then
		folder:ClearAllChildren()
	end

	local loaded = 0
	for name, entry in pairs(KitchenKitAssets) do
		local existing = folder:FindFirstChild(name)
		local existingId = existing and existing:GetAttribute("SourceAssetId")
		if existing and existingId == entry.assetId then
			loaded += 1
		else
			if existing then existing:Destroy() end
			local ok, container = pcall(function()
				return InsertService:LoadAsset(entry.assetId)
			end)
			if ok and container then
				local tmpl = normalizeLoadedTemplate(container, name)
				tmpl:SetAttribute("SourceAssetId", entry.assetId)
				tmpl.Parent = folder
				container:Destroy()
				loaded += 1
			else
				warn(string.format("[HubBuilder] Failed LoadAsset %s (%d): %s", name, entry.assetId, tostring(container)))
			end
			task.wait(0.06)
		end
	end
	print(string.format("[HubBuilder] KitchenKit ready in ServerStorage.DDTF_KitchenKit (%d assets)", loaded))
	return loaded
end

local function placeKit(assetName: string, targetCF: CFrame, parent: Instance, scale: number?, groundAtY: boolean?, solidOverride: boolean?): Model?
	local folder = ServerStorage:FindFirstChild("DDTF_KitchenKit")
	local tmpl = folder and folder:FindFirstChild(assetName)
	if not tmpl or not tmpl:IsA("Model") then
		warn("[HubBuilder] Missing KitchenKit asset:", assetName)
		return nil
	end

	local clone = tmpl:Clone()
	clone.Name = assetName
	if scale and math.abs(scale - 1) > 0.001 then
		clone:ScaleTo(scale)
	end

	if solidOverride ~= nil then
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CanCollide = solidOverride
			end
		end
	end

	local bboxCF, bboxSize = clone:GetBoundingBox()
	local currentPivot = clone:GetPivot()
	local pivotToCenter = currentPivot:ToObjectSpace(bboxCF)

	if groundAtY then
		local bottomOffset = Vector3.new(pivotToCenter.Position.X, pivotToCenter.Position.Y - bboxSize.Y * 0.5, pivotToCenter.Position.Z)
		clone:PivotTo(targetCF * CFrame.new(-bottomOffset))
	else
		clone:PivotTo(targetCF)
	end

	clone.Parent = parent
	return clone
end

-- =============================================================================
-- CLEAN PART, TEXTURE & SIGN HELPERS (ALL SOLID BY DEFAULT!)
-- =============================================================================

local function applyTileTexture(
	part: BasePart,
	textureId: string,
	faces: { Enum.NormalId },
	studsU: number,
	studsV: number,
	transparency: number?,
	colorTint: Color3?,
	namePrefix: string?
)
	for _, face in ipairs(faces) do
		local tex = Instance.new("Texture")
		tex.Name = (namePrefix or "Tex_") .. face.Name
		tex.Texture = textureId
		tex.Face = face
		tex.StudsPerTileU = studsU
		tex.StudsPerTileV = studsV
		tex.Transparency = transparency or 0.06
		if colorTint then
			tex.Color3 = colorTint
		end
		tex.Parent = part
	end
end

local function makePart(props: {
	name: string?,
	size: Vector3,
	cframe: CFrame?,
	position: Vector3?,
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?,
	canCollide: boolean?,
	castShadow: boolean?,
	reflectance: number?,
	collisionGroup: string?,
	parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.name or "Part"
	p.Size = props.size
	p.Anchored = true
	p.Color = props.color or Color3.fromRGB(246, 238, 224)
	p.Material = props.material or Enum.Material.SmoothPlastic
	p.MaterialVariant = ""
	p.Reflectance = props.reflectance or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.shape then p.Shape = props.shape end
	if props.transparency ~= nil then p.Transparency = props.transparency end
	p.CanCollide = if props.canCollide ~= nil then props.canCollide else true
	p.CastShadow = if props.castShadow ~= nil then props.castShadow else true
	if props.collisionGroup then
		pcall(function() p.CollisionGroup = props.collisionGroup end)
	end
	if props.cframe then
		p.CFrame = props.cframe
	elseif props.position then
		p.Position = props.position
	end
	p.Parent = props.parent
	return p
end

local function makeCylinder(props: {
	name: string?,
	radius: number,
	height: number,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?,
	castShadow: boolean?,
	reflectance: number?,
	parent: Instance,
}): Part
	return makePart({
		name = props.name or "Cylinder",
		size = Vector3.new(props.height, props.radius * 2, props.radius * 2),
		cframe = props.cframe * CFrame.Angles(0, 0, math.rad(90)),
		color = props.color,
		material = props.material,
		shape = Enum.PartType.Cylinder,
		transparency = props.transparency,
		canCollide = props.canCollide,
		castShadow = props.castShadow,
		reflectance = props.reflectance,
		parent = props.parent,
	})
end

local function makeFloatingSign(name: string, size: Vector3, cf: CFrame, titleText: string, subtitleText: string?, accentBorder: Color3?, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Transparency = 1
	p.Parent = parent

	local bb = Instance.new("BillboardGui")
	bb.Name = "Sign_Front"
	bb.Size = UDim2.fromScale(size.X, size.Y)
	bb.MaxDistance = 240
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.Adornee = p
	bb.Parent = p

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(34, 26, 46)
	bg.BackgroundTransparency = 0.04
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.24, 0)
	corner.Parent = bg

	local border = Instance.new("UIStroke")
	border.Color = accentBorder or Color3.fromRGB(255, 212, 72)
	border.Thickness = 4
	border.Parent = bg

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = if subtitleText then UDim2.fromScale(0.92, 0.54) else UDim2.fromScale(0.92, 0.84)
	title.Position = UDim2.fromScale(0.04, 0.06)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.Text = titleText
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeColor3 = Color3.fromRGB(16, 10, 24)
	title.TextStrokeTransparency = 0.12
	title.TextScaled = true
	title.Parent = bg

	if subtitleText then
		local s = Instance.new("TextLabel")
		s.Name = "Subtitle"
		s.Size = UDim2.fromScale(0.92, 0.30)
		s.Position = UDim2.fromScale(0.04, 0.64)
		s.BackgroundTransparency = 1
		s.Font = Enum.Font.FredokaOne
		s.Text = subtitleText
		s.TextColor3 = Color3.fromRGB(255, 228, 112)
		s.TextStrokeColor3 = Color3.fromRGB(16, 10, 24)
		s.TextStrokeTransparency = 0.25
		s.TextScaled = true
		s.Parent = bg
	end

	return p
end

-- =============================================================================
-- WARM BRIGHT COZY KITCHEN LIGHTING + REAL SKY/CLOUDS/SUNRAYS!
-- =============================================================================

function HubBuilder.ApplyStylizedLighting()
	for _, child in ipairs(MaterialService:GetChildren()) do
		if child:IsA("MaterialVariant") or child.Name == "AssistantMaterials" then
			child:Destroy()
		end
	end

	Lighting.ClockTime = 13.8
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 2.25
	Lighting.Ambient = Color3.fromRGB(182, 168, 152)
	Lighting.OutdoorAmbient = Color3.fromRGB(192, 178, 162)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 246, 224)
	Lighting.ColorShift_Bottom = Color3.fromRGB(242, 222, 196)
	Lighting.EnvironmentDiffuseScale = 0.65
	Lighting.EnvironmentSpecularScale = 0.22
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.4

	for _, name in ipairs({ "DDTF_Atmosphere", "DDTF_Bloom", "DDTF_ColorCorrection", "DDTF_SunRays", "Atmosphere", "Bloom", "DepthOfField", "SunRays" }) do
		local old = Lighting:FindFirstChild(name)
		if old then old:Destroy() end
	end

	local atmo = Instance.new("Atmosphere")
	atmo.Name = "DDTF_Atmosphere"
	atmo.Density = 0.14
	atmo.Offset = 0.25
	atmo.Color = Color3.fromRGB(175, 228, 255)
	atmo.Decay = Color3.fromRGB(128, 200, 255)
	atmo.Glare = 0.06
	atmo.Haze = 0.55
	atmo.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "DDTF_Bloom"
	bloom.Intensity = 0.10
	bloom.Size = 12
	bloom.Threshold = 2.0
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DDTF_ColorCorrection"
	cc.Brightness = 0.03
	cc.Contrast = 0.06
	cc.Saturation = 0.14
	cc.Parent = Lighting

	-- Real Roblox SunRaysEffect (controlled smoothly by WeatherVisuals!)
	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Name = "DDTF_SunRays"
	sunRays.Intensity = 0.06
	sunRays.Spread = 0.65
	sunRays.Parent = Lighting

	-- Soft puffy cartoon clouds visible through the Panoramic Kitchen Window!
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = terrain:FindFirstChildOfClass("Clouds")
		if not clouds then
			clouds = Instance.new("Clouds")
			clouds.Parent = terrain
		end
		clouds.Cover = 0.56
		clouds.Density = 0.65
		clouds.Color = Color3.fromRGB(255, 252, 248)
		clouds.Enabled = true
	end
end

-- =============================================================================
-- THEMED PORTAL CIRCLE PROPS (GROUPED INTO CLUSTERS FOR SMOOTH WAVE ANIMATION!)
-- =============================================================================

local function buildPortalThemeProps(propsFolder: Folder, style: string, startUnderground: boolean)
	propsFolder:ClearAllChildren()
	local anglesDeg = { -150, -115, -65, -30, 15, 42, 138, 165 }

	for idx, deg in ipairs(anglesDeg) do
		local cluster = Instance.new("Model")
		cluster.Name = "ThemePropCluster_" .. tostring(idx)
		cluster.Parent = propsFolder

		local rad = math.rad(deg)
		local r = 35.2
		local px = math.cos(rad) * r
		local pz = math.sin(rad) * r
		local lookIn = CFrame.lookAt(Vector3.new(px, 1.0, pz), Vector3.new(0, 1.0, 0))

		if style == "ice_cream" then
			makePart({ name = "IceSnowMound_" .. idx, size = Vector3.new(7.5, 2.8, 7.5), cframe = CFrame.new(px, 1.4, pz), color = Color3.fromRGB(244, 252, 255), shape = Enum.PartType.Ball, parent = cluster })
			makePart({ name = "IceCrystal_" .. idx, size = Vector3.new(2.2, 6.2 + (idx % 3) * 1.4, 2.2), cframe = lookIn * CFrame.new(0, 3.2, 0) * CFrame.Angles(math.rad(10), math.rad(idx * 25), math.rad(-12)), color = Color3.fromRGB(132, 228, 255), material = Enum.Material.Glass, transparency = 0.22, parent = cluster })
			local scoopColors = { Color3.fromRGB(255, 148, 188), Color3.fromRGB(152, 242, 206), Color3.fromRGB(255, 232, 138) }
			makePart({ name = "IceScoop_" .. idx, size = Vector3.new(3.2, 3.2, 3.2), cframe = lookIn * CFrame.new(2.6, 2.2, 0.8), color = scoopColors[((idx - 1) % 3) + 1], shape = Enum.PartType.Ball, parent = cluster })
		elseif style == "pasta" then
			makeCylinder({ name = "PastaColumn_" .. idx, radius = 2.6, height = 3.4, cframe = CFrame.new(px, 2.7, pz), color = Color3.fromRGB(246, 234, 210), parent = cluster })
			makeCylinder({ name = "ParmesanWheel_" .. idx, radius = 2.4, height = 1.6, cframe = CFrame.new(px, 5.2, pz), color = Color3.fromRGB(255, 214, 86), parent = cluster })
			makePart({ name = "Tomato_" .. idx, size = Vector3.new(2.6, 2.3, 2.6), cframe = lookIn * CFrame.new(2.8, 2.0, 0), color = Color3.fromRGB(232, 56, 52), shape = Enum.PartType.Ball, parent = cluster })
			makePart({ name = "BasilLeaf_" .. idx, size = Vector3.new(1.6, 0.5, 1.0), cframe = lookIn * CFrame.new(2.8, 3.3, 0) * CFrame.Angles(0, math.rad(30), 0), color = Color3.fromRGB(64, 188, 72), parent = cluster })
		elseif style == "bbq" then
			makePart({ name = "CharcoalRock_" .. idx, size = Vector3.new(5.6, 3.4, 5.2), cframe = lookIn * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, math.rad(idx * 35), 0), color = Color3.fromRGB(52, 46, 56), parent = cluster })
			local flame = makePart({ name = "EmberFlame_" .. idx, size = Vector3.new(3.2, 4.4, 3.2), cframe = lookIn * CFrame.new(0, 4.6, 0) * CFrame.Angles(0, math.rad(45), 0), color = if idx % 2 == 0 then Color3.fromRGB(255, 118, 28) else Color3.fromRGB(255, 186, 46), material = Enum.Material.Neon, shape = Enum.PartType.Ball, canCollide = false, parent = cluster })
			local em = Instance.new("ParticleEmitter")
			em.Texture = StylizedTextures.EmberSpark
			em.Rate = 8
			em.Speed = NumberRange.new(4, 9)
			em.Lifetime = NumberRange.new(0.8, 1.5)
			em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
			em.Color = ColorSequence.new(Color3.fromRGB(255, 168, 48), Color3.fromRGB(255, 76, 24))
			em.LightEmission = 1
			em.Parent = flame
		elseif style == "bakery" then
			makePart({ name = "FlourSack_" .. idx, size = Vector3.new(4.4, 5.0, 4.4), cframe = CFrame.new(px, 3.1, pz), color = Color3.fromRGB(248, 238, 214), shape = Enum.PartType.Ball, parent = cluster })
			makePart({ name = "BreadLoaf_" .. idx, size = Vector3.new(4.8, 2.4, 2.6), cframe = lookIn * CFrame.new(3.0, 2.0, 0.5) * CFrame.Angles(0, math.rad(20), 0), color = Color3.fromRGB(224, 152, 72), parent = cluster })
		elseif style == "fruit" then
			local crate = makePart({ name = "OrchardCrate_" .. idx, size = Vector3.new(4.8, 3.8, 4.8), cframe = lookIn * CFrame.new(0, 2.9, 0), color = Color3.fromRGB(204, 144, 80), parent = cluster })
			applyTileTexture(crate, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }, 5, 5, 0.10)
			local fruitCols = { Color3.fromRGB(255, 92, 92), Color3.fromRGB(255, 174, 38), Color3.fromRGB(98, 216, 86), Color3.fromRGB(168, 92, 245) }
			makePart({ name = "GiantFruit_" .. idx, size = Vector3.new(3.6, 3.6, 3.6), cframe = CFrame.new(px, 6.2, pz), color = fruitCols[((idx - 1) % 4) + 1], shape = Enum.PartType.Ball, parent = cluster })
		elseif style == "fastfood" then
			makeCylinder({ name = "DinerPost_" .. idx, radius = 1.6, height = 6.0, cframe = CFrame.new(px, 4.0, pz), color = if idx % 2 == 0 then Color3.fromRGB(232, 54, 66) else Color3.fromRGB(255, 212, 52), parent = cluster })
			makePart({ name = "DinerOrb_" .. idx, size = Vector3.new(3.2, 3.2, 3.2), cframe = CFrame.new(px, 7.8, pz), color = Color3.fromRGB(255, 226, 84), material = Enum.Material.Neon, shape = Enum.PartType.Ball, parent = cluster })
		elseif style == "nightmarket" then
			makePart({ name = "LanternPole_" .. idx, size = Vector3.new(1.2, 9.5, 1.2), cframe = CFrame.new(px, 5.7, pz), color = Color3.fromRGB(46, 34, 58), parent = cluster })
			makePart({ name = "LanternArm_" .. idx, size = Vector3.new(1.0, 1.0, 3.6), cframe = lookIn * CFrame.new(0, 9.6, -1.4), color = Color3.fromRGB(218, 52, 72), parent = cluster })
			makePart({ name = "PaperLantern_" .. idx, size = Vector3.new(3.2, 4.2, 3.2), cframe = lookIn * CFrame.new(0, 7.2, -2.6), color = if idx % 2 == 0 then Color3.fromRGB(255, 86, 172) else Color3.fromRGB(72, 236, 255), material = Enum.Material.Neon, shape = Enum.PartType.Ball, parent = cluster })
		elseif style == "cheese" then
			local block = makePart({ name = "CheeseBlock_" .. idx, size = Vector3.new(5.4, 4.4 + (idx % 2) * 1.8, 4.6), cframe = lookIn * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, math.rad(idx * 22), 0), color = Color3.fromRGB(255, 212, 62), parent = cluster })
			applyTileTexture(block, StylizedTextures.CheeseSwiss, { Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }, 6, 6, 0.05)
		else
			makePart({ name = "CosmicCrystal_" .. idx, size = Vector3.new(2.4, 8.2, 2.4), cframe = lookIn * CFrame.new(0, 5.6, 0) * CFrame.Angles(math.rad(14), math.rad(idx * 30), math.rad(-10)), color = if idx % 2 == 0 then Color3.fromRGB(78, 238, 255) else Color3.fromRGB(224, 98, 255), material = Enum.Material.Neon, parent = cluster })
			makeCylinder({ name = "CosmicBase_" .. idx, radius = 2.8, height = 1.6, cframe = CFrame.new(px, 1.8, pz), color = Color3.fromRGB(48, 26, 98), parent = cluster })
		end

		-- Store target FinalCFrame on every part & optionally start underground for smooth radial rise!
		for _, p in ipairs(cluster:GetChildren()) do
			if p:IsA("BasePart") then
				p:SetAttribute("FinalCFrame", p.CFrame)
				if startUnderground then
					p.CFrame = p.CFrame * CFrame.new(0, -10.5, 0)
				end
			end
		end
	end
end

-- Cross-fade dual texture slot cleanly on CircleStageMain & CircleInnerMedallion (ZERO instant blink!)
local function crossFadeDualTexture(part: BasePart, prefix: string, newTex: string, studs: number, targetT: number, smooth: boolean)
	local activeSlot = (part:GetAttribute("ActiveTexSlot") :: string?) or "A"
	local nextSlot = if activeSlot == "A" then "B" else "A"
	local oldT = part:FindFirstChild(prefix .. "_" .. activeSlot)
	local newT = part:FindFirstChild(prefix .. "_" .. nextSlot)
	if not (oldT and oldT:IsA("Texture") and newT and newT:IsA("Texture")) then return end

	newT.Texture = newTex
	newT.StudsPerTileU = studs
	newT.StudsPerTileV = studs
	part:SetAttribute("ActiveTexSlot", nextSlot)

	if smooth and RunService:IsRunning() then
		local ti = TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(newT, ti, { Transparency = targetT }):Play()
		TweenService:Create(oldT, ti, { Transparency = 1 }):Play()
	else
		newT.Transparency = targetT
		oldT.Transparency = 1
	end
end

local function updateVortexRigColors(portal: Instance, theme: PortalCircleTheme, smooth: boolean)
	local rig = portal:FindFirstChild("VortexRig")
	if not rig then return end
	local ti = TweenInfo.new(0.65, Enum.EasingStyle.Sine)

	local core = rig:FindFirstChild("VortexCoreDisc")
	if core and core:IsA("BasePart") then
		if smooth and RunService:IsRunning() then
			TweenService:Create(core, ti, { Color = theme.vortexPrimary }):Play()
		else
			core.Color = theme.vortexPrimary
		end
	end
	local swirl = rig:FindFirstChild("VortexSwirlLayer")
	if swirl then
		for _, d in ipairs(swirl:GetChildren()) do
			if d:IsA("Decal") then
				if smooth and RunService:IsRunning() then
					TweenService:Create(d, ti, { Color3 = theme.vortexPrimary }):Play()
				else
					d.Color3 = theme.vortexPrimary
				end
			end
		end
	end
	local rings = rig:FindFirstChild("VortexRingsLayer")
	if rings then
		for _, d in ipairs(rings:GetChildren()) do
			if d:IsA("Decal") then
				if smooth and RunService:IsRunning() then
					TweenService:Create(d, ti, { Color3 = theme.vortexSecondary }):Play()
				else
					d.Color3 = theme.vortexSecondary
				end
			end
		end
	end
	for _, emName in ipairs({ "PortalPourFront", "PortalPourBack" }) do
		local em = rig:FindFirstChild(emName, true)
		if em and em:IsA("ParticleEmitter") then
			em.Texture = theme.pourTex
			em.Color = ColorSequence.new(theme.pourColorA, theme.pourColorB)
			em.Rate = theme.pourRate
			em.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, theme.pourSize * 0.5),
				NumberSequenceKeypoint.new(0.3, theme.pourSize),
				NumberSequenceKeypoint.new(1, 0),
			})
		end
	end
end

local function applyPortalCircleTheme(portal: Instance, worldId: string, smooth: boolean)
	local theme = PORTAL_CIRCLE_THEMES[worldId] or PORTAL_CIRCLE_THEMES.ice_cream_kingdom
	local circleModel = portal:FindFirstChild("PortalThemeCircle")
	if not circleModel then return end

	local ti = TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	local stageMain = circleModel:FindFirstChild("CircleStageMain")
	if stageMain and stageMain:IsA("BasePart") then
		if smooth and RunService:IsRunning() then
			TweenService:Create(stageMain, ti, { Color = theme.floorColor }):Play()
		else
			stageMain.Color = theme.floorColor
		end
		crossFadeDualTexture(stageMain, "CircleFloorTex", theme.floorTex, theme.tileStuds, 0.04, smooth)
	end

	local bevel = circleModel:FindFirstChild("CircleOuterBevel")
	if bevel and bevel:IsA("BasePart") then
		if smooth and RunService:IsRunning() then
			TweenService:Create(bevel, ti, { Color = theme.bevelColor }):Play()
		else
			bevel.Color = theme.bevelColor
		end
	end

	local neonRing = circleModel:FindFirstChild("CircleNeonRing")
	if neonRing and neonRing:IsA("BasePart") then
		if smooth and RunService:IsRunning() then
			TweenService:Create(neonRing, ti, { Color = theme.neonColor }):Play()
		else
			neonRing.Color = theme.neonColor
		end
	end

	local medallion = circleModel:FindFirstChild("CircleInnerMedallion")
	if medallion and medallion:IsA("BasePart") then
		if smooth and RunService:IsRunning() then
			TweenService:Create(medallion, ti, { Color = theme.medallionColor }):Play()
		else
			medallion.Color = theme.medallionColor
		end
		crossFadeDualTexture(medallion, "MedallionTex", theme.floorTex, theme.tileStuds * 0.85, 0.14, smooth)
	end

	updateVortexRigColors(portal, theme, smooth)

	-- Sync PortalEntryPad & VortexLight cleanly with theme color (even in Edit preview & prevents Ice Cream pink washout!)
	local entryPad = portal:FindFirstChild("PortalEntryPad")
	if entryPad and entryPad:IsA("BasePart") then
		if smooth and RunService:IsRunning() then
			TweenService:Create(entryPad, ti, { Color = theme.vortexPrimary }):Play()
		else
			entryPad.Color = theme.vortexPrimary
		end
	end
	local vortexPart = portal:FindFirstChild("PortalVortex")
	local vLight = vortexPart and vortexPart:FindFirstChild("VortexLight")
	if vLight and vLight:IsA("PointLight") then
		if smooth and RunService:IsRunning() then
			TweenService:Create(vLight, ti, { Color = theme.vortexPrimary }):Play()
		else
			vLight.Color = theme.vortexPrimary
		end
	end

	local propsFolder = circleModel:FindFirstChild("PortalThemeProps")
	if propsFolder and propsFolder:IsA("Folder") then
		buildPortalThemeProps(propsFolder, theme.propStyle, smooth and RunService:IsRunning())
		if smooth and RunService:IsRunning() then
			-- Staggered radial bloom upward out of the circle stage!
			for idx = 1, 8 do
				local cluster = propsFolder:FindFirstChild("ThemePropCluster_" .. tostring(idx))
				if cluster then
					task.delay(0.04 + (idx - 1) * 0.055, function()
						if not cluster.Parent then return end
						local riseTi = TweenInfo.new(0.48, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						for _, p in ipairs(cluster:GetChildren()) do
							if p:IsA("BasePart") then
								local finalCF = p:GetAttribute("FinalCFrame")
								if typeof(finalCF) == "CFrame" then
									TweenService:Create(p, riseTi, { CFrame = finalCF }):Play()
								end
							end
						end
					end)
				end
			end
		end
	end
end

local function animateModelPivot(model: Model, startCF: CFrame, endCF: CFrame, duration: number, style: string, token: number)
	local t0 = os.clock()
	while model.Parent and token == transformToken do
		local alpha = math.clamp((os.clock() - t0) / math.max(0.01, duration), 0, 1)
		local eased = alpha
		if style == "easeOutBack" then
			local c1 = 1.70158
			local c3 = c1 + 1
			eased = 1 + c3 * ((alpha - 1) ^ 3) + c1 * ((alpha - 1) ^ 2)
		elseif style == "easeInSpin" then
			eased = alpha * alpha
			local shakeX = math.sin(alpha * 42) * 1.0 * (1 - alpha)
			local spinY = alpha * math.rad(220)
			local lerpedPos = startCF.Position:Lerp(endCF.Position, eased) + Vector3.new(shakeX, 0, 0)
			model:PivotTo(CFrame.new(lerpedPos) * startCF.Rotation * CFrame.Angles(0, spinY, 0))
			if alpha >= 1 then break end
			task.wait()
			continue
		end
		local pos = startCF.Position:Lerp(endCF.Position, eased)
		model:PivotTo(CFrame.new(pos) * endCF.Rotation)
		if alpha >= 1 then break end
		task.wait()
	end
	if model.Parent and token == transformToken then
		model:PivotTo(endCF)
	end
end

-- =============================================================================
-- TRANSFORMABLE CENTRAL PORTAL (GRADUAL 1.25s CHOREOGRAPHED TRANSITION!)
-- =============================================================================

function HubBuilder.SetActivePortalWorld(worldId: string, animate: boolean?)
	local hub = workspace:FindFirstChild("DDTF_Hub")
	local portal = hub and hub:FindFirstChild("CentralPortal")
	if not portal then return end

	local kitName = WORLD_TO_PORTAL_KIT[worldId] or "portal_ice_cream"
	local currentWorld = portal:GetAttribute("ActivePortalWorld")
	if currentWorld == worldId and portal:FindFirstChild("ActiveSkin") then
		return
	end
	portal:SetAttribute("ActivePortalWorld", worldId)
	portal:SetAttribute("ActivePortalKit", kitName)

	transformToken += 1
	local myToken = transformToken
	local stageCF = CFrame.new(0, 1.32, 0) * CFrame.Angles(0, math.rad(180), 0)
	local shouldAnimate = (animate == true) and RunService:IsRunning()

	local function spawnAndFinish(withBounce: boolean)
		if myToken ~= transformToken or not portal.Parent then return end
		for _, ch in ipairs(portal:GetChildren()) do
			if ch.Name == "ActiveSkin" then ch:Destroy() end
		end

		applyPortalCircleTheme(portal, worldId, withBounce)

		local skin = placeKit(kitName, stageCF, portal, 1.0, true, false)
		if not skin then return end
		skin.Name = "ActiveSkin"

		local vortex = portal:FindFirstChild("PortalVortex")
		if vortex and vortex:IsA("BasePart") then
			local burst = vortex:FindFirstChild("TransformBurst")
			if burst and burst:IsA("ParticleEmitter") then
				burst:Emit(if withBounce then 56 else 20)
			end
		end

		if withBounce then
			local finalPivot = skin:GetPivot()
			local startPivot = finalPivot * CFrame.new(0, -24, 0)
			skin:PivotTo(startPivot)
			animateModelPivot(skin, startPivot, finalPivot, 0.72, "easeOutBack", myToken)
		end
	end

	if not shouldAnimate then
		spawnAndFinish(false)
		return
	end

	-- Gradual Choreographed Wave: old props sink in clockwise ripple + old portal spins down -> crossfade & rise!
	task.spawn(function()
		local circleModel = portal:FindFirstChild("PortalThemeCircle")
		local propsFolder = circleModel and circleModel:FindFirstChild("PortalThemeProps")
		if propsFolder then
			for idx = 1, 8 do
				local cluster = propsFolder:FindFirstChild("ThemePropCluster_" .. tostring(idx))
				if cluster then
					task.delay((idx - 1) * 0.025, function()
						if not cluster.Parent then return end
						local sinkTi = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.In)
						for _, p in ipairs(cluster:GetChildren()) do
							if p:IsA("BasePart") then
								TweenService:Create(p, sinkTi, { CFrame = p.CFrame * CFrame.new(0, -10.5, 0) }):Play()
							end
						end
					end)
				end
			end
		end

		local oldSkin = portal:FindFirstChild("ActiveSkin")
		if oldSkin and oldSkin:IsA("Model") then
			local startPivot = oldSkin:GetPivot()
			local sunkPivot = startPivot * CFrame.new(0, -26, 0)
			animateModelPivot(oldSkin, startPivot, sunkPivot, 0.48, "easeInSpin", myToken)
			if oldSkin.Parent then
				oldSkin:Destroy()
			end
		else
			task.wait(0.45)
		end

		if myToken ~= transformToken then return end
		spawnAndFinish(true)
	end)
end

local function buildCentralPortal(parent: Instance): Model
	local portalModel = Instance.new("Model")
	portalModel.Name = "CentralPortal"
	portalModel.Parent = parent

	-- NON-OVERLAPPING CIRCULAR THEMATIC PORTAL PLAZA (Strict vertical tiers -> ZERO z-fighting!)
	local circleModel = Instance.new("Model")
	circleModel.Name = "PortalThemeCircle"
	circleModel.Parent = portalModel

	-- Tier 1: Y in [0.00, 0.40]
	makeCylinder({ name = "CircleOuterBevel", radius = 44.8, height = 0.40, cframe = CFrame.new(0, 0.20, 0), color = Color3.fromRGB(116, 204, 248), parent = circleModel })
	-- Tier 2: Y in [0.40, 0.70]
	makeCylinder({ name = "CircleNeonRing", radius = 43.4, height = 0.30, cframe = CFrame.new(0, 0.55, 0), color = Color3.fromRGB(96, 232, 255), material = Enum.Material.Neon, canCollide = false, castShadow = false, parent = circleModel })
	-- Tier 3: Y in [0.70, 1.00] (Dual cross-fade textures A/B!)
	local stageMain = makeCylinder({ name = "CircleStageMain", radius = 42.0, height = 0.30, cframe = CFrame.new(0, 0.85, 0), color = Color3.fromRGB(214, 244, 255), parent = circleModel })
	stageMain:SetAttribute("ActiveTexSlot", "A")
	for _, slot in ipairs({ "A", "B" }) do
		local t = Instance.new("Texture")
		t.Name = "CircleFloorTex_" .. slot
		t.Texture = StylizedTextures.IceGlacierTile
		t.Face = Enum.NormalId.Right -- Horizontal makeCylinder top circular face!
		t.StudsPerTileU = 16
		t.StudsPerTileV = 16
		t.Transparency = if slot == "A" then 0.04 else 1
		t.Parent = stageMain
	end

	-- Tier 4: Y in [1.00, 1.32] (0.32 studs cleanly above StageMain -> ZERO distance flicker!)
	local medallion = makeCylinder({ name = "CircleInnerMedallion", radius = 18.2, height = 0.32, cframe = CFrame.new(0, 1.16, 0), color = Color3.fromRGB(240, 252, 255), parent = circleModel })
	medallion:SetAttribute("ActiveTexSlot", "A")
	for _, slot in ipairs({ "A", "B" }) do
		local t = Instance.new("Texture")
		t.Name = "MedallionTex_" .. slot
		t.Texture = StylizedTextures.IceGlacierTile
		t.Face = Enum.NormalId.Right
		t.StudsPerTileU = 14
		t.StudsPerTileV = 14
		t.Transparency = if slot == "A" then 0.14 else 1
		t.Parent = medallion
	end

	local propsFolder = Instance.new("Folder")
	propsFolder.Name = "PortalThemeProps"
	propsFolder.Parent = circleModel

	-- Solid colliders framing the left/right pillars & top lintel (keeps central 14x18 doorway walkable!)
	for _, sx in ipairs({ -1, 1 }) do
		makePart({ name = "PortalPillarCollider_" .. tostring(sx), size = Vector3.new(6.8, 25, 9.5), position = Vector3.new(sx * 11.2, 13.8, 0), transparency = 1, canCollide = true, castShadow = false, parent = portalModel })
	end
	makePart({ name = "PortalLintelCollider", size = Vector3.new(30, 8, 9.5), position = Vector3.new(0, 24.3, 0), transparency = 1, canCollide = true, castShadow = false, parent = portalModel })

	-- Invisible Anchor `PortalVortex` (keeps compatibility + carries PointLight & TransformBurst!)
	local vortex = makePart({ name = "PortalVortex", size = Vector3.new(14.5, 18.5, 0.8), position = Vector3.new(0, 10.79, 0), color = Color3.fromRGB(72, 214, 255), transparency = 1, canCollide = false, castShadow = false, parent = portalModel })
	local vortexLight = Instance.new("PointLight")
	vortexLight.Name = "VortexLight"
	vortexLight.Color = Color3.fromRGB(92, 234, 255)
	vortexLight.Brightness = 1.25
	vortexLight.Range = 46
	vortexLight.Parent = vortex

	local burst = Instance.new("ParticleEmitter")
	burst.Name = "TransformBurst"
	burst.Texture = StylizedTextures.EmberSpark
	burst.Rate = 0
	burst.Speed = NumberRange.new(18, 36)
	burst.Lifetime = NumberRange.new(0.7, 1.35)
	burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.8), NumberSequenceKeypoint.new(1, 0) })
	burst.RotSpeed = NumberRange.new(-140, 140)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Color = ColorSequence.new(Color3.fromRGB(255, 236, 128), Color3.fromRGB(110, 235, 255))
	burst.LightEmission = 1.0
	burst.Parent = vortex

	-- 4-LAYER ANIMATED SWIRLING PORTAL VORTEX RIG (NO FLAT NEON RECTANGLE!)
	local vortexRig = Instance.new("Model")
	vortexRig.Name = "VortexRig"
	vortexRig.Parent = portalModel

	-- Layer 1: Smooth Circular Translucent Glow Core (faces North/South)
	makePart({
		name = "VortexCoreDisc",
		size = Vector3.new(0.18, 17.8, 17.8),
		cframe = CFrame.new(0, 12.4, 0) * CFrame.Angles(0, math.rad(90), 0),
		color = Color3.fromRGB(92, 234, 255),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		transparency = 0.68,
		canCollide = false,
		castShadow = false,
		parent = vortexRig,
	})

	-- Layer 2: Primary 4-Arm Swirling Energy Spiral (spun continuously clockwise by PortalTransformFX!)
	local swirlPart = makePart({
		name = "VortexSwirlLayer",
		size = Vector3.new(19.0, 19.0, 0.14),
		cframe = CFrame.new(0, 12.4, 0),
		transparency = 1,
		canCollide = false,
		castShadow = false,
		parent = vortexRig,
	})
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local d = Instance.new("Decal")
		d.Name = "Swirl_" .. face.Name
		d.Face = face
		d.Texture = StylizedTextures.PortalVortexSwirl
		d.Color3 = Color3.fromRGB(92, 234, 255)
		d.Transparency = 0.08
		d.Parent = swirlPart
	end

	-- Layer 3: Counter-Rotating Arcane Rings & Arcs (spun counter-clockwise by PortalTransformFX!)
	local ringsPart = makePart({
		name = "VortexRingsLayer",
		size = Vector3.new(19.6, 19.6, 0.56),
		cframe = CFrame.new(0, 12.4, 0),
		transparency = 1,
		canCollide = false,
		castShadow = false,
		parent = vortexRig,
	})
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local d = Instance.new("Decal")
		d.Name = "Rings_" .. face.Name
		d.Face = face
		d.Texture = StylizedTextures.PortalVortexRings
		d.Color3 = Color3.fromRGB(255, 132, 206)
		d.Transparency = 0.12
		d.Parent = ringsPart
	end

	-- Layer 4: World-Themed Particles Pouring OUT of the Portal Mouth into the Lobby!
	local pourAnchor = makePart({ name = "PortalPourAnchor", size = Vector3.new(11.5, 14.0, 1.0), position = Vector3.new(0, 10.6, 0), transparency = 1, canCollide = false, castShadow = false, parent = vortexRig })
	for _, info in ipairs({ { "PortalPourBack", Enum.NormalId.Back }, { "PortalPourFront", Enum.NormalId.Front } }) do
		local em = Instance.new("ParticleEmitter")
		em.Name = info[1]
		em.Texture = StylizedTextures.Snowflake
		em.EmissionDirection = info[2]
		em.Rate = 28
		em.Speed = NumberRange.new(8, 16)
		em.Drag = 1.6
		em.Lifetime = NumberRange.new(1.2, 2.2)
		em.RotSpeed = NumberRange.new(-130, 130)
		em.Rotation = NumberRange.new(0, 360)
		em.SpreadAngle = Vector2.new(28, 28)
		em.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(186, 240, 255))
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.3, 1.2), NumberSequenceKeypoint.new(1, 0) })
		em.LightEmission = 0.8
		em.Parent = pourAnchor
	end

	-- Tier 5: Walk-in entry pad cleanly resting on top of InnerMedallion (Y in [1.32, 1.54])
	local entryPad = makePart({ name = "PortalEntryPad", size = Vector3.new(14.2, 0.22, 9.6), position = Vector3.new(0, 1.43, 0), color = Color3.fromRGB(72, 214, 255), material = Enum.Material.Neon, transparency = 0.30, canCollide = false, castShadow = false, parent = portalModel })
	entryPad:SetAttribute("IsPortalEntry", true)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "EnterPortalPrompt"
	prompt.ActionText = "Entrar no Mundo"
	prompt.ObjectText = "Portal Transformável"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 18
	prompt.HoldDuration = 0
	prompt.Parent = entryPad

	makeFloatingSign("PortalMarquee", Vector3.new(22, 4.6, 0.8), CFrame.new(0, 41.2, 0), "🍦 REINO DOS SORVETES", "Próx: 🍝 Massas", Color3.fromRGB(108, 224, 255), portalModel)

	portalModel.PrimaryPart = vortex
	return portalModel
end

-- =============================================================================
-- GIANT VISUAL 3D LEADERBOARD WALL & TOP-3 AVATAR PODIUMS (NORTH WALL!)
-- =============================================================================

local function buildScoreboardPanel(parent: Instance, name: string, pos: Vector3, titleText: string, headerColor: Color3)
	local frame = makePart({ name = name .. "_Frame", size = Vector3.new(27.6, 19.6, 1.6), position = pos + Vector3.new(0, 0, -0.3), color = Color3.fromRGB(196, 140, 82), parent = parent })
	applyTileTexture(frame, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Top }, 10, 10, 0.12)

	local board = makePart({ name = name, size = Vector3.new(25.6, 17.6, 0.8), position = pos + Vector3.new(0, 0, 0.35), color = Color3.fromRGB(34, 28, 46), parent = parent })

	local gui = Instance.new("SurfaceGui")
	gui.Name = "BoardGui"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(520, 360)
	gui.LightInfluence = 0.05
	gui.Parent = board

	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(30, 24, 42)
	root.BorderSizePixel = 0
	root.Parent = gui

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 68)
	header.BackgroundColor3 = headerColor
	header.BorderSizePixel = 0
	header.Parent = root

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.94, 0.82)
	title.Position = UDim2.fromScale(0.03, 0.09)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.Text = titleText
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeColor3 = Color3.fromRGB(20, 14, 30)
	title.TextStrokeTransparency = 0.15
	title.TextScaled = true
	title.Parent = header

	local rows = Instance.new("Frame")
	rows.Name = "Rows"
	rows.Size = UDim2.new(1, -24, 1, -82)
	rows.Position = UDim2.new(0, 12, 0, 74)
	rows.BackgroundTransparency = 1
	rows.Parent = root

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = rows

	local rankColors = {
		Color3.fromRGB(255, 212, 62), Color3.fromRGB(214, 224, 236),
		Color3.fromRGB(232, 152, 92), Color3.fromRGB(185, 192, 208), Color3.fromRGB(165, 172, 188),
	}

	for r = 1, 5 do
		local row = Instance.new("Frame")
		row.Name = "Row_" .. tostring(r)
		row.Size = UDim2.new(1, 0, 0, 46)
		row.BackgroundColor3 = if r % 2 == 1 then Color3.fromRGB(46, 38, 62) else Color3.fromRGB(38, 32, 52)
		row.BorderSizePixel = 0
		row.Parent = rows
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(0, 10)
		rc.Parent = row
		local nm = Instance.new("TextLabel")
		nm.Name = "PlayerName"
		nm.Size = UDim2.new(0.62, -12, 1, 0)
		nm.Position = UDim2.new(0, 14, 0, 0)
		nm.BackgroundTransparency = 1
		nm.Font = Enum.Font.FredokaOne
		nm.Text = string.format("#%d  ---", r)
		nm.TextColor3 = rankColors[r]
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextScaled = true
		nm.Parent = row
		local val = Instance.new("TextLabel")
		val.Name = "Value"
		val.Size = UDim2.new(0.36, -12, 1, 0)
		val.Position = UDim2.new(0.64, 0, 0, 0)
		val.BackgroundTransparency = 1
		val.Font = Enum.Font.FredokaOne
		val.Text = "--"
		val.TextColor3 = Color3.fromRGB(110, 242, 156)
		val.TextXAlignment = Enum.TextXAlignment.Right
		val.TextScaled = true
		val.Parent = row
	end
end

local function buildVisualLeaderboardWall(parent: Instance)
	local lb = Instance.new("Model")
	lb.Name = "LeaderboardWall"
	lb.Parent = parent

	-- Raised marble stage cleanly ending at Z = -98 (disjoint from CenterAisle_North!)
	local stage = makePart({ name = "LeaderboardStage", size = Vector3.new(108, 1.4, 24), position = Vector3.new(0, 0.7, -110), color = Color3.fromRGB(246, 236, 220), parent = lb })
	applyTileTexture(stage, StylizedTextures.FloorCafeCheckerStone, { Enum.NormalId.Top }, 14, 14, 0.08)

	buildScoreboardPanel(lb, "Board_Richest", Vector3.new(-35, 20.5, -121.5), "💰 MAIS RICOS", Color3.fromRGB(238, 174, 34))
	buildScoreboardPanel(lb, "Board_Income", Vector3.new(0, 20.5, -121.5), "⚡ MAIOR $/s", Color3.fromRGB(46, 196, 118))
	buildScoreboardPanel(lb, "Board_Rebirths", Vector3.new(35, 20.5, -121.5), "⭐ MAIS REBIRTHS", Color3.fromRGB(156, 88, 245))

	local podiums = Instance.new("Folder")
	podiums.Name = "Top3Podiums"
	podiums.Parent = lb

	local podiumSpecs = {
		{ rank = 1, x = 0, h = 4.6, col = Color3.fromRGB(255, 208, 54), trim = Color3.fromRGB(224, 162, 24) },
		{ rank = 2, x = -13.5, h = 3.2, col = Color3.fromRGB(214, 224, 236), trim = Color3.fromRGB(164, 176, 194) },
		{ rank = 3, x = 13.5, h = 2.4, col = Color3.fromRGB(226, 144, 82), trim = Color3.fromRGB(184, 108, 52) },
	}
	for _, ps in ipairs(podiumSpecs) do
		makeCylinder({ name = "Podium_" .. tostring(ps.rank), radius = 4.2, height = ps.h, cframe = CFrame.new(ps.x, 1.4 + ps.h * 0.5, -101.0), color = ps.col, parent = podiums })
		makeCylinder({ name = "PodiumRim_" .. tostring(ps.rank), radius = 4.6, height = 0.45, cframe = CFrame.new(ps.x, 1.4 + ps.h + 0.225, -101.0), color = ps.trim, parent = podiums })
		makePart({ name = "StatueAnchor_" .. tostring(ps.rank), size = Vector3.new(1, 0.2, 1), cframe = CFrame.new(ps.x, 1.4 + ps.h + 0.55, -101.0) * CFrame.Angles(0, math.rad(180), 0), transparency = 1, canCollide = false, castShadow = false, parent = podiums })
		makeFloatingSign("PodiumLabel_" .. tostring(ps.rank), Vector3.new(9.5, 2.5, 0.5), CFrame.new(ps.x, 1.4 + ps.h * 0.55, -95.8), "#" .. tostring(ps.rank) .. " VAGA LIVRE", "Jogue para liderar!", ps.col, podiums)
	end
end

-- =============================================================================
-- 3 CLEAN SERVICE COUNTERS ON SOUTH PROMENADE (DISJOINT TRIGGER MATS!)
-- =============================================================================

local function buildServiceCounter(parent: Instance, pos: Vector3, kitName: string, title: string, subtitle: string, accentColor: Color3, actionKey: string)
	local cf = CFrame.new(pos)
	local station = Instance.new("Model")
	station.Name = "Stall_" .. actionKey
	station.Parent = parent

	placeKit(kitName, cf, station, 1.15, true, true)
	makeFloatingSign("SignBoard", Vector3.new(16, 4.2, 0.6), cf * CFrame.new(0, 18.2, 0), title, subtitle, accentColor, station)

	-- Clean mat resting strictly on Y in [0.00, 0.28], clear of CenterAisle_South (Z <= 88.2)!
	local triggerPad = makePart({ name = "ShopTriggerPad", size = Vector3.new(12, 0.28, 6.0), cframe = cf * CFrame.new(0, 0.14, -7.4), color = accentColor, material = Enum.Material.SmoothPlastic, canCollide = false, castShadow = false, parent = station })
	applyTileTexture(triggerPad, StylizedTextures.FloorCafeCheckerStone, { Enum.NormalId.Top }, 6, 6, 0.45, accentColor)
	triggerPad:SetAttribute("StallAction", actionKey)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StallPrompt"
	prompt.ActionText = "Abrir"
	prompt.ObjectText = title
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 14
	prompt.HoldDuration = 0
	prompt.Parent = triggerPad
end

-- =============================================================================
-- 8 MODERN FULL-HEIGHT "PATISSERIE GLASSHOUSE BOUTIQUE" BASES!
--   * ZERO ugly striped kiosk awning! Sleek curved conservatory roof (`base_boutique_roof`)
--   * FULL-HEIGHT crystal-clear framed glass walls & skylight roof (100% solid anti-jump!)
--   * Owner-exempt LaserGate (`CollisionGroup = BaseBarrier_i`) -> OWNER walks right through!
--   * Open Magical Free-Roaming Brainrot Food Sanctuary inside (ZERO cramped domes!)
--   * 100% butt-jointed walls -> ZERO corner z-fighting!
-- =============================================================================

local function buildPatisserieBase(parent: Instance, plotIndex: number): Model
	local isWest = (plotIndex <= 4)
	local rowIdx = if isWest then plotIndex else (plotIndex - 4)
	local xPos = if isWest then -106 else 106
	local zPositions = { -66, -22, 22, 66 }
	local zPos = zPositions[rowIdx]
	local centerPos = Vector3.new(xPos, 0, zPos)
	local lookTarget = Vector3.new(0, 0, zPos)
	local baseCF = CFrame.lookAt(centerPos, lookTarget)
	local accent = PLOT_ACCENT_COLORS[((plotIndex - 1) % #PLOT_ACCENT_COLORS) + 1]
	local barrierGroup = "BaseBarrier_" .. tostring(plotIndex)

	local plot = Instance.new("Model")
	plot.Name = "BasePlot_" .. tostring(plotIndex)
	plot:SetAttribute("PlotIndex", plotIndex)
	plot:SetAttribute("OwnerUserId", 0)
	plot:SetAttribute("IsLocked", false)
	plot.Parent = parent

	-- Strictly stacked non-overlapping floor & accent trim (ZERO volume overlap!)
	-- Trim: Y in [0.00, 0.40] | BaseFloor: Y in [0.40, 0.80]
	makePart({ name = "BaseOakTrim", size = Vector3.new(39.6, 0.40, 39.6), cframe = baseCF * CFrame.new(0, 0.20, 0), color = accent, parent = plot })
	local floor = makePart({ name = "BaseFloor", size = Vector3.new(38.0, 0.40, 38.0), cframe = baseCF * CFrame.new(0, 0.60, 0), color = Color3.fromRGB(255, 248, 236), parent = plot })
	applyTileTexture(floor, StylizedTextures.FloorCafeCheckerStone, { Enum.NormalId.Top }, 12, 12, 0.06)
	plot.PrimaryPart = floor

	-- 1) BACK WALL (local X in [-19.0, 19.0], Z in [17.6, 19.0], full height Y in [0.80, 12.20]!)
	local backLower = makePart({ name = "BackWallLower", size = Vector3.new(38.0, 3.8, 1.4), cframe = baseCF * CFrame.new(0, 2.70, 18.3), color = accent, parent = plot })
	applyTileTexture(backLower, StylizedTextures.WallWainscotingCream, { Enum.NormalId.Front }, 10, 4, 0.45, accent)
	local backUpper = makePart({ name = "BackWallUpper", size = Vector3.new(38.0, 7.6, 1.4), cframe = baseCF * CFrame.new(0, 8.40, 18.3), color = Color3.fromRGB(255, 249, 238), parent = plot })
	applyTileTexture(backUpper, StylizedTextures.WallpaperPatisserieMotif, { Enum.NormalId.Front }, 12, 12, 0.08)

	-- 2) FULL-HEIGHT FRAMED GLASS SIDE WALLS (butt-jointed local Z in [-17.6, +17.6] -> ZERO corner overlap!)
	for _, sx in ipairs({ -1, 1 }) do
		local sideX = sx * 18.3
		-- Lower painted wainscoting (Y in [0.80, 4.60])
		local sLower = makePart({ name = "SideWallLower_" .. tostring(sx), size = Vector3.new(1.4, 3.8, 35.2), cframe = baseCF * CFrame.new(sideX, 2.70, 0), color = accent, parent = plot })
		applyTileTexture(sLower, StylizedTextures.WallWainscotingCream, { Enum.NormalId.Left, Enum.NormalId.Right }, 10, 4, 0.45, accent)
		-- Honey-oak window sill cap (Y in [4.60, 5.10])
		local cap = makePart({ name = "SideWallCap_" .. tostring(sx), size = Vector3.new(1.8, 0.50, 34.6), cframe = baseCF * CFrame.new(sideX, 4.85, 0), color = Color3.fromRGB(214, 158, 98), parent = plot })
		applyTileTexture(cap, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Top }, 10, 10, 0.12)
		-- FULL-HEIGHT CRYSTAL-CLEAR SOLID GLASS WALL (Y in [5.14, 11.16], CanCollide = true -> IMPOSSIBLE TO JUMP OVER!)
		makePart({
			name = "SideWallGlass_" .. tostring(sx),
			size = Vector3.new(0.45, 6.02, 35.0),
			cframe = baseCF * CFrame.new(sideX, 8.15, 0),
			color = Color3.fromRGB(224, 246, 255),
			material = Enum.Material.Glass,
			transparency = 0.74,
			reflectance = 0.08,
			canCollide = true,
			castShadow = false,
			parent = plot,
		})
		-- Slim boutique glass mullions dividing the glass bays cleanly
		for _, mz in ipairs({ -10.5, 0, 10.5 }) do
			makePart({ name = "SideGlassMullion_" .. tostring(sx) .. "_" .. tostring(mz), size = Vector3.new(0.85, 6.10, 0.75), cframe = baseCF * CFrame.new(sideX, 8.15, mz), color = Color3.fromRGB(255, 250, 242), parent = plot })
		end
		-- Top header beam sealing side wall to conservatory roof (Y in [11.20, 12.20])
		makePart({ name = "SideWallHeader_" .. tostring(sx), size = Vector3.new(1.5, 1.0, 35.2), cframe = baseCF * CFrame.new(sideX, 11.70, 0), color = Color3.fromRGB(255, 249, 238), parent = plot })
	end

	-- 3) FULL-HEIGHT FRONT STOREFRONT FACADE (local Z in [-19.0, -17.6], central doorway X in [-8.0, +8.0]!)
	for _, sx in ipairs({ -1, 1 }) do
		-- Sturdy Doorway Column at |X| = 9.0 (X in [8.0, 10.0])
		makePart({ name = "FrontPillar_" .. tostring(sx), size = Vector3.new(2.0, 11.4, 2.0), cframe = baseCF * CFrame.new(sx * 9.0, 6.50, -18.3), color = Color3.fromRGB(255, 249, 238), parent = plot })
		-- Front boutique bay flanking the doorway (|X| in [10.0, 19.0], width 9.0 -> ZERO overlap with pillar/side!)
		local fLower = makePart({ name = "FrontCornerWall_" .. tostring(sx), size = Vector3.new(9.0, 3.8, 1.4), cframe = baseCF * CFrame.new(sx * 14.5, 2.70, -18.3), color = accent, parent = plot })
		applyTileTexture(fLower, StylizedTextures.WallWainscotingCream, { Enum.NormalId.Front, Enum.NormalId.Back }, 9, 4, 0.45, accent)
		makePart({ name = "FrontCornerSill_" .. tostring(sx), size = Vector3.new(9.0, 0.50, 1.8), cframe = baseCF * CFrame.new(sx * 14.5, 4.85, -18.3), color = Color3.fromRGB(214, 158, 98), parent = plot })
		-- Large Boutique Display Showcase Glass Window (Y in [5.10, 11.20], CanCollide = true!)
		makePart({
			name = "FrontShowcaseGlass_" .. tostring(sx),
			size = Vector3.new(8.8, 6.10, 0.45),
			cframe = baseCF * CFrame.new(sx * 14.5, 8.15, -18.3),
			color = Color3.fromRGB(224, 246, 255),
			material = Enum.Material.Glass,
			transparency = 0.72,
			reflectance = 0.1,
			canCollide = true,
			castShadow = false,
			parent = plot,
		})
		makePart({ name = "FrontCornerHeader_" .. tostring(sx), size = Vector3.new(9.0, 1.0, 1.5), cframe = baseCF * CFrame.new(sx * 14.5, 11.70, -18.3), color = Color3.fromRGB(255, 249, 238), parent = plot })
	end
	-- Top Doorway Lintel sealing above the doorway (X in [-8.0, +8.0], Y in [10.80, 12.20])
	makePart({ name = "FrontDoorLintel", size = Vector3.new(16.0, 1.4, 1.6), cframe = baseCF * CFrame.new(0, 11.50, -18.3), color = Color3.fromRGB(255, 249, 238), parent = plot })

	-- 4) SLEEK MODERN GLASS CONSERVATORY ROOF (Replaces ugly striped kiosk awning! 100% solid anti-drop-in seal!)
	placeKit("base_boutique_roof", baseCF * CFrame.new(0, 12.20, 0), plot, 1.0, true, true)
	-- Solid translucent skylight ceiling glass sealing the entire roof (Owner-exempt barrier on multi-floor, solid on 1F!)
	makePart({
		name = "BaseSkylightSeal",
		size = Vector3.new(37.6, 0.40, 37.6),
		cframe = baseCF * CFrame.new(0, 12.40, 0),
		color = Color3.fromRGB(224, 246, 255),
		material = Enum.Material.Glass,
		transparency = 0.80,
		canCollide = true,
		castShadow = false,
		collisionGroup = barrierGroup,
		parent = plot,
	})

	-- 5) CLEAN INTERIOR KITCHEN BACKLINE, COMPACT BLENDER, CASH REGISTER & LOCK CONSOLE
	placeKit("base_counter_backline", baseCF * CFrame.new(-2.2, 0.80, 14.6), plot, 1.0, true, true)
	placeKit("base_composter_blender", baseCF * CFrame.new(14.0, 0.80, 14.5), plot, 1.05, true, true)

	local composter = makePart({ name = "Composter", size = Vector3.new(5.2, 5.5, 5.2), cframe = baseCF * CFrame.new(14.0, 3.6, 14.5), transparency = 1, canCollide = false, castShadow = false, parent = plot })
	local compPrompt = Instance.new("ProximityPrompt")
	compPrompt.Name = "ComposterPrompt"
	compPrompt.ActionText = "Compostar Podres (+Sorte)"
	compPrompt.ObjectText = "Liquidificador Composteiro"
	compPrompt.KeyboardKeyCode = Enum.KeyCode.E
	compPrompt.MaxActivationDistance = 10
	compPrompt.Parent = composter

	placeKit("base_cash_register", baseCF * CFrame.new(-13.8, 0.80, -13.2), plot, 1.0, true, true)
	-- CollectPad cleanly flush on BaseFloor top Y=0.80 (Y in [0.80, 1.04] -> ZERO dip into floor!)
	local collectPad = makePart({ name = "CollectPad", size = Vector3.new(5.2, 0.24, 4.2), cframe = baseCF * CFrame.new(-14.2, 0.92, -9.2), color = Color3.fromRGB(58, 214, 134), material = Enum.Material.SmoothPlastic, canCollide = false, castShadow = false, parent = plot })
	local collectPrompt = Instance.new("ProximityPrompt")
	collectPrompt.Name = "CollectCashPrompt"
	collectPrompt.ActionText = "Coletar Renda ($0)"
	collectPrompt.ObjectText = "Caixa Registradora"
	collectPrompt.KeyboardKeyCode = Enum.KeyCode.F
	collectPrompt.MaxActivationDistance = 12
	collectPrompt.HoldDuration = 0
	collectPrompt.Parent = collectPad

	makePart({ name = "LockCounter", size = Vector3.new(5.2, 3.4, 3.6), cframe = baseCF * CFrame.new(13.8, 2.50, -13.2), color = Color3.fromRGB(255, 245, 228), parent = plot })
	local lockPad = makeCylinder({ name = "LockButton", radius = 1.6, height = 0.65, cframe = baseCF * CFrame.new(13.8, 4.53, -13.2), color = Color3.fromRGB(239, 68, 68), material = Enum.Material.Neon, canCollide = true, parent = plot })
	local lockPrompt = Instance.new("ProximityPrompt")
	lockPrompt.Name = "LockBasePrompt"
	lockPrompt.ActionText = "Trancar Boutique (60s)"
	lockPrompt.ObjectText = "Trava de Segurança"
	lockPrompt.KeyboardKeyCode = Enum.KeyCode.E
	lockPrompt.MaxActivationDistance = 12
	lockPrompt.HoldDuration = 0
	lockPrompt.Parent = lockPad

	-- 6) MAGICAL OPEN FREE-ROAMING FOOD SANCTUARY (NO CRAMPED GLASS DOMES!)
	-- Spacious gleaming circular habitat arena where placed Brainrot foods (including Giant/Colossal!)
	-- walk, hop, bounce & sparkle happily inside the enclosed glass boutique!
	local sRim = makeCylinder({
		name = "SanctuaryGlowRim",
		radius = 11.1,
		height = 0.08,
		cframe = baseCF * CFrame.new(0, 0.84, -0.8),
		color = accent,
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
		parent = plot,
	})
	sRim.Transparency = 0.35
	local sanctuary = makeCylinder({
		name = "MagicalFoodSanctuary",
		radius = 10.6,
		height = 0.12,
		cframe = baseCF * CFrame.new(0, 0.94, -0.8),
		color = Color3.fromRGB(255, 244, 218),
		canCollide = false,
		castShadow = false,
		parent = plot,
	})

	local sanctuaryLight = Instance.new("PointLight")
	sanctuaryLight.Color = Color3.fromRGB(255, 240, 206)
	sanctuaryLight.Brightness = 0.75
	sanctuaryLight.Range = 28
	sanctuaryLight.Parent = sanctuary

	-- Roaming Foods container populated live by BaseManager & animated smoothly on Client!
	local roamingFolder = Instance.new("Folder")
	roamingFolder.Name = "RoamingFoods"
	roamingFolder.Parent = plot

	-- Invisible named slot waypoints (`Pedestal_1..6`) kept for full compatibility with existing systems!
	local pedestalsFolder = Instance.new("Folder")
	pedestalsFolder.Name = "Pedestals"
	pedestalsFolder.Parent = plot
	local slotOffsets = {
		Vector3.new(-6.0, 0.96, -5.5), Vector3.new(6.0, 0.96, -5.5),
		Vector3.new(-6.5, 0.96, 0.0), Vector3.new(6.5, 0.96, 0.0),
		Vector3.new(-5.5, 0.96, 5.5), Vector3.new(5.5, 0.96, 5.5),
	}
	for slotIdx, off in ipairs(slotOffsets) do
		local ped = makePart({ name = "Pedestal_" .. tostring(slotIdx), size = Vector3.new(2, 0.2, 2), cframe = baseCF * CFrame.new(off), transparency = 1, canCollide = false, castShadow = false, parent = pedestalsFolder })
		ped:SetAttribute("SlotIndex", slotIdx)
	end

	-- Welcome Mat cleanly on Y in [0.00, 0.26], disjoint from pathway runners (|X| >= 78.75 vs runners <= 78.2)!
	local mat = makePart({ name = "WelcomeMat", size = Vector3.new(13, 0.26, 6.2), cframe = baseCF * CFrame.new(0, 0.13, -24.2), color = accent, canCollide = false, castShadow = false, parent = plot })
	applyTileTexture(mat, StylizedTextures.FloorCafeCheckerStone, { Enum.NormalId.Top }, 6, 6, 0.42, accent)

	makeFloatingSign("OwnerSign", Vector3.new(18.5, 4.2, 0.6), baseCF * CFrame.new(0, 22.0, -19.6), "BOUTIQUE #" .. tostring(plotIndex) .. " LIVRE", "Sua confeitaria mágica!", accent, plot)

	-- 7) OWNER-EXEMPT LASER SECURITY GATE (Owner passes right through; intruders hit solid barrier!)
	local laserFolder = Instance.new("Folder")
	laserFolder.Name = "LaserGate"
	laserFolder.Parent = plot

	local laserBarrier = makePart({
		name = "BarrierWall",
		size = Vector3.new(16.0, 10.0, 0.40),
		cframe = baseCF * CFrame.new(0, 5.80, -18.20),
		color = Color3.fromRGB(72, 206, 255),
		material = Enum.Material.Neon,
		transparency = 1,
		canCollide = false,
		castShadow = false,
		collisionGroup = barrierGroup,
		parent = laserFolder,
	})
	laserBarrier:SetAttribute("IsBaseBarrier", true)
	-- Laser bars cleanly inset (15.6 < 16.0) & offset forward to Z = -18.60 -> ZERO overlap with BarrierWall!
	for i = 1, 4 do
		makePart({
			name = "LaserBar_" .. tostring(i),
			size = Vector3.new(15.6, 0.32, 0.32),
			cframe = baseCF * CFrame.new(0, 2.2 + (i - 1) * 2.2, -18.60),
			color = Color3.fromRGB(239, 68, 68),
			material = Enum.Material.Neon,
			transparency = 1,
			canCollide = false,
			castShadow = false,
			parent = laserFolder,
		})
	end

	local extraFloors = Instance.new("Folder")
	extraFloors.Name = "ExtraFloors"
	extraFloors.Parent = plot

	return plot
end

-- =============================================================================
-- ARCHITECTURAL STORYTELLING HELPERS (CABINETS, ART FRAMES, CURTAINS!)
-- =============================================================================

local function buildShakerCabinet(parent: Instance, cf: CFrame, width: number, height: number, depth: number, doorColor: Color3)
	makePart({ name = "KitchenCabinet", size = Vector3.new(width, height, depth), cframe = cf, color = doorColor, parent = parent })
	local halfW = width * 0.44
	for _, sx in ipairs({ -1, 1 }) do
		makePart({ name = "CabinetDoor", size = Vector3.new(halfW, height - 2.4, 0.9), cframe = cf * CFrame.new(sx * (width * 0.24), 0, -depth * 0.5 - 0.45), color = Color3.fromRGB(255, 250, 240), parent = parent })
		makePart({ name = "CabinetInnerPanel", size = Vector3.new(halfW - 2.2, height - 4.8, 0.5), cframe = cf * CFrame.new(sx * (width * 0.24), 0, -depth * 0.5 - 0.95), color = doorColor, parent = parent })
		makeCylinder({ name = "CabinetHandle", radius = 0.45, height = 4.0, cframe = cf * CFrame.new(sx * 1.8, -1.5, -depth * 0.5 - 1.55), color = Color3.fromRGB(242, 192, 68), parent = parent })
	end
end

local function buildWallArtPoster(parent: Instance, cf: CFrame, w: number, h: number, bgCol: Color3, accentCol: Color3, labelText: string)
	local frame = makePart({ name = "ArtFrame", size = Vector3.new(w + 2.0, h + 2.0, 1.2), cframe = cf, color = Color3.fromRGB(194, 136, 76), parent = parent })
	applyTileTexture(frame, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Front, Enum.NormalId.Back }, 8, 8, 0.12)
	local canvas = makePart({ name = "ArtCanvas", size = Vector3.new(w, h, 0.5), cframe = cf * CFrame.new(0, 0, -0.85), color = bgCol, parent = parent })
	makePart({ name = "ArtStripe", size = Vector3.new(w * 0.78, h * 0.42, 0.3), cframe = cf * CFrame.new(0, 0.8, -1.25), color = accentCol, parent = parent })
	makePart({ name = "ArtDot", size = Vector3.new(h * 0.28, h * 0.28, 0.35), cframe = cf * CFrame.new(0, 0.8, -1.48), color = Color3.fromRGB(255, 246, 214), shape = Enum.PartType.Ball, parent = parent })
	canvas:SetAttribute("PosterTheme", labelText)
end

-- =============================================================================
-- ENCLOSED GIANT KITCHEN ARCHITECTURE (ZERO Z-FIGHTING + RICH HAND-PAINTED V2 TEXTURES!)
-- =============================================================================

local function buildGiantKitchenRoom(parent: Instance)
	local room = Instance.new("Folder")
	room.Name = "GiantKitchenRoom"
	room.Parent = parent

	local roomW = 304 -- X: -152 to +152
	local roomD = 264 -- Z: -132 to +132
	local wallH = 112

	-- 1) Colossal Hand-Painted Terrazzo Café Floor (Y in [-4.00, 0.00]) + Built-in Blizzard Frost Texture (ZERO extra slab!)
	local floor = makePart({ name = "CountertopFloor", size = Vector3.new(roomW, 4, roomD), position = Vector3.new(0, -2, 0), color = Color3.fromRGB(255, 248, 236), parent = room })
	applyTileTexture(floor, StylizedTextures.FloorTerrazzoCafe, { Enum.NormalId.Top }, 18, 18, 0.04)
	-- Built-in Blizzard frost sheen texture directly on CountertopFloor (faded by WeatherVisuals -> ZERO z-fighting!)
	local floorFrost = Instance.new("Texture")
	floorFrost.Name = "BlizzardFrostTex"
	floorFrost.Texture = StylizedTextures.IceGlacierTile
	floorFrost.Face = Enum.NormalId.Top
	floorFrost.StudsPerTileU = 22
	floorFrost.StudsPerTileV = 22
	floorFrost.Transparency = 1
	floorFrost:SetAttribute("TargetTransparency", 0.36)
	floorFrost.Parent = floor

	-- 100% DISJOINT HONEY-OAK PLANK PATHWAY RUNNERS (ZERO overlapping aisle junctions!)
	local runnerSpecs = {
		-- Center North & South aisles (clear of LeaderboardStage Z=-98, PortalCircle r=44.8, StallPad Z=89.7!)
		{ name = "CenterAisle_North", size = Vector3.new(16.0, 0.22, 52.4), pos = Vector3.new(0, 0.11, -71.5) },
		{ name = "CenterAisle_South", size = Vector3.new(16.0, 0.22, 42.6), pos = Vector3.new(0, 0.11, 66.8) },
		-- Side runners for Z = -66 and Z = +66 (start cleanly at |X| = 8.10, stop at 78.10 before WelcomeMat!)
		{ name = "Runner_N_L", size = Vector3.new(70.0, 0.22, 9.2), pos = Vector3.new(-43.1, 0.11, -66) },
		{ name = "Runner_N_R", size = Vector3.new(70.0, 0.22, 9.2), pos = Vector3.new(43.1, 0.11, -66) },
		{ name = "Runner_S_L", size = Vector3.new(70.0, 0.22, 9.2), pos = Vector3.new(-43.1, 0.11, 66) },
		{ name = "Runner_S_R", size = Vector3.new(70.0, 0.22, 9.2), pos = Vector3.new(43.1, 0.11, 66) },
		-- Mid runners for Z = -22 and Z = +22 (start outside PortalCircle at |X| = 45.4, stop at 78.1!)
		{ name = "Runner_M1_L", size = Vector3.new(32.7, 0.22, 9.2), pos = Vector3.new(-61.75, 0.11, -22) },
		{ name = "Runner_M1_R", size = Vector3.new(32.7, 0.22, 9.2), pos = Vector3.new(61.75, 0.11, -22) },
		{ name = "Runner_M2_L", size = Vector3.new(32.7, 0.22, 9.2), pos = Vector3.new(-61.75, 0.11, 22) },
		{ name = "Runner_M2_R", size = Vector3.new(32.7, 0.22, 9.2), pos = Vector3.new(61.75, 0.11, 22) },
	}
	for _, rs in ipairs(runnerSpecs) do
		local rp = makePart({ name = rs.name, size = rs.size, position = rs.pos, color = Color3.fromRGB(238, 206, 162), canCollide = false, castShadow = false, parent = room })
		applyTileTexture(rp, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Top }, 14, 14, 0.08)
	end

	-- 2) NORTH WALL WITH COLOSSAL PANORAMIC WEATHER WINDOW (Z in [-134, -130]) + REAL SKY/CLOUDS OUTSIDE!
	local winW, winBot, winTop = 148, 34, 94
	local sideSegW = (roomW - winW) / 2

	local northLower = makePart({ name = "NorthWall_Lower", size = Vector3.new(roomW, winBot, 4), position = Vector3.new(0, winBot * 0.5, -132), color = Color3.fromRGB(214, 242, 234), parent = room })
	applyTileTexture(northLower, StylizedTextures.SubwayTileMint, { Enum.NormalId.Back }, 12, 12, 0.05)

	local northBaseboard = makePart({ name = "NorthBaseboard", size = Vector3.new(roomW - 4, 2.2, 2.0), position = Vector3.new(0, 1.1, -129.0), color = Color3.fromRGB(255, 250, 242), parent = room })
	applyTileTexture(northBaseboard, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Back, Enum.NormalId.Top }, 14, 14, 0.35)

	local sill = makePart({ name = "NorthWindowSill", size = Vector3.new(winW + 12, 2.4, 7.6), position = Vector3.new(0, winBot, -129.6), color = Color3.fromRGB(255, 250, 242), parent = room })
	applyTileTexture(sill, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Top, Enum.NormalId.Back }, 14, 14, 0.30)

	local topH = wallH - winTop
	local northTop = makePart({ name = "NorthWall_Top", size = Vector3.new(roomW, topH, 4), position = Vector3.new(0, winTop + topH * 0.5, -132), color = Color3.fromRGB(255, 246, 230), parent = room })
	applyTileTexture(northTop, StylizedTextures.WallpaperPatisserieMotif, { Enum.NormalId.Back }, 18, 18, 0.06)

	for _, sx in ipairs({ -1, 1 }) do
		local pier = makePart({ name = "NorthWall_Pier_" .. tostring(sx), size = Vector3.new(sideSegW, winTop - winBot, 4), position = Vector3.new(sx * (winW * 0.5 + sideSegW * 0.5), (winBot + winTop) * 0.5, -132), color = Color3.fromRGB(255, 246, 230), parent = room })
		applyTileTexture(pier, StylizedTextures.WallpaperPatisserieMotif, { Enum.NormalId.Back }, 18, 18, 0.06)
		buildShakerCabinet(room, CFrame.new(sx * 112, 68, -124) * CFrame.Angles(0, math.rad(180), 0), 38, 28, 12, Color3.fromRGB(168, 224, 210))
		-- Curtains cleanly raised above WindowSill top (Y >= 35.4) -> ZERO sill clipping!
		local curtainH = (winTop + 1.4) - 35.4
		local curtain = makePart({ name = "WindowCurtain_" .. tostring(sx), size = Vector3.new(14, curtainH, 2.2), position = Vector3.new(sx * (winW * 0.5 - 5.5), 35.4 + curtainH * 0.5, -128.8), color = Color3.fromRGB(255, 244, 244), parent = room })
		applyTileTexture(curtain, StylizedTextures.CheckeredItalian, { Enum.NormalId.Back, Enum.NormalId.Front }, 8, 8, 0.05)
	end

	makeCylinder({ name = "CurtainRod", radius = 1.2, height = winW + 22, cframe = CFrame.new(0, winTop + 2.6, -128.0) * CFrame.Angles(0, 0, math.rad(90)), color = Color3.fromRGB(196, 134, 72), parent = room })
	for _, sx in ipairs({ -1, 1 }) do
		makePart({ name = "CurtainFinial_" .. tostring(sx), size = Vector3.new(4.2, 4.2, 4.2), position = Vector3.new(sx * (winW * 0.5 + 11.5), winTop + 2.6, -128.0), color = Color3.fromRGB(255, 212, 74), shape = Enum.PartType.Ball, parent = room })
	end

	-- Window Glass inset 0.3 studs + Staggered Mullion Depths (V=2.8 vs H=2.2 -> ZERO coplanar mullion crosses!)
	makePart({ name = "WindowGlass", size = Vector3.new(winW - 0.6, (winTop - winBot) - 0.6, 0.5), position = Vector3.new(0, (winBot + winTop) * 0.5, -132.2), color = Color3.fromRGB(210, 242, 255), material = Enum.Material.Glass, transparency = 0.86, castShadow = false, parent = room })
	for _, mx in ipairs({ -48, 0, 48 }) do
		makePart({ name = "WindowMullionV_" .. tostring(mx), size = Vector3.new(2.6, winTop - winBot - 0.2, 2.8), position = Vector3.new(mx, (winBot + winTop) * 0.5, -131.6), color = Color3.fromRGB(255, 252, 248), parent = room })
	end
	makePart({ name = "WindowMullionH", size = Vector3.new(winW - 0.2, 2.6, 2.2), position = Vector3.new(0, (winBot + winTop) * 0.5, -131.6), color = Color3.fromRGB(255, 252, 248), parent = room })

	-- Real Sky + Rolling Stylized Outdoor Hills (NO harsh flat Neon sky wall! Real Roblox Sky & Clouds shine through!)
	makePart({ name = "OutdoorHorizonMeadow", size = Vector3.new(440, 28, 70), position = Vector3.new(0, 12, -195), color = Color3.fromRGB(116, 212, 120), canCollide = false, castShadow = false, parent = room })
	for idx, hx in ipairs({ -110, -45, 35, 105 }) do
		makePart({ name = "OutdoorHill_" .. idx, size = Vector3.new(95, 36 + (idx % 2) * 14, 52), position = Vector3.new(hx, 22, -215 - (idx % 2) * 18), color = if idx % 2 == 0 then Color3.fromRGB(102, 202, 114) else Color3.fromRGB(132, 222, 126), shape = Enum.PartType.Ball, canCollide = false, castShadow = false, parent = room })
	end

	-- 3) EAST & WEST WALLS (Butt-jointed Z in [-130, +130] cleanly inside North/South -> ZERO corner z-fighting!)
	for _, sx in ipairs({ -1, 1 }) do
		local wx = sx * (roomW * 0.5)
		local inwardFace = if sx < 0 then Enum.NormalId.Right else Enum.NormalId.Left
		local rotY = if sx < 0 then math.rad(-90) else math.rad(90)

		local lower = makePart({ name = "SideWallLower_" .. tostring(sx), size = Vector3.new(4, 24, roomD - 4), position = Vector3.new(wx, 12, 0), color = Color3.fromRGB(255, 248, 236), parent = room })
		applyTileTexture(lower, StylizedTextures.WallWainscotingCream, { inwardFace }, 16, 24, 0.04)

		makePart({ name = "SideBaseboard_" .. tostring(sx), size = Vector3.new(2.0, 2.2, roomD - 10), position = Vector3.new(wx - sx * 3.05, 1.1, 0), color = Color3.fromRGB(255, 250, 242), parent = room })

		local trim = makePart({ name = "SideWallTrim_" .. tostring(sx), size = Vector3.new(2.4, 2.4, roomD - 11), position = Vector3.new(wx - sx * 3.25, 24.5, 0), color = Color3.fromRGB(214, 158, 98), parent = room })
		applyTileTexture(trim, StylizedTextures.WoodHoneyPlanks, { inwardFace, Enum.NormalId.Top }, 12, 12, 0.12)

		local upper = makePart({ name = "SideWallUpper_" .. tostring(sx), size = Vector3.new(4, wallH - 24, roomD - 4), position = Vector3.new(wx, 24 + (wallH - 24) * 0.5, 0), color = Color3.fromRGB(255, 246, 230), parent = room })
		applyTileTexture(upper, StylizedTextures.WallpaperPatisserieMotif, { inwardFace }, 18, 18, 0.06)

		makePart({ name = "SideCrown_" .. tostring(sx), size = Vector3.new(2.6, 3.0, roomD - 11), position = Vector3.new(wx - sx * 3.35, wallH - 1.5, 0), color = Color3.fromRGB(255, 250, 242), parent = room })

		for _, sy in ipairs({ 56, 82 }) do
			local shelf = makePart({ name = "GiantShelf_" .. tostring(sx) .. "_" .. tostring(sy), size = Vector3.new(16, 2.6, 210), position = Vector3.new(wx - sx * 10.0, sy, 0), color = Color3.fromRGB(204, 144, 84), parent = room })
			applyTileTexture(shelf, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Top, inwardFace }, 14, 14, 0.08)
		end

		local artSpecs = {
			{ z = -72, bg = Color3.fromRGB(255, 224, 168), acc = Color3.fromRGB(238, 92, 92), name = "PizzaArt" },
			{ z = 0, bg = Color3.fromRGB(192, 236, 255), acc = Color3.fromRGB(82, 184, 242), name = "IceCreamArt" },
			{ z = 72, bg = Color3.fromRGB(218, 246, 198), acc = Color3.fromRGB(76, 196, 118), name = "ChefArt" },
		}
		for _, art in ipairs(artSpecs) do
			buildWallArtPoster(room, CFrame.new(wx - sx * 2.7, 39, art.z) * CFrame.Angles(0, rotY, 0), 22, 15, art.bg, art.acc, art.name)
		end

		local shelfProps = { "giant_jar_tall", "giant_coffee_mug", "giant_jar_wide", "giant_ketchup_bottle", "giant_stockpot", "giant_jar_tall", "giant_frying_pan" }
		for idx, propName in ipairs(shelfProps) do
			local pz = -90 + (idx - 1) * 30
			local sy = if idx % 2 == 1 then 57.3 else 83.3
			placeKit(propName, CFrame.new(wx - sx * 10.2, sy, pz) * CFrame.Angles(0, math.rad(if sx < 0 then -90 else 90), 0), room, 0.9, true, true)
		end
	end

	-- South Wall (Z in [130, 134])
	local southLower = makePart({ name = "SouthWallLower", size = Vector3.new(roomW, 24, 4), position = Vector3.new(0, 12, 132), color = Color3.fromRGB(255, 248, 236), parent = room })
	applyTileTexture(southLower, StylizedTextures.WallWainscotingCream, { Enum.NormalId.Front }, 16, 24, 0.04)

	makePart({ name = "SouthBaseboard", size = Vector3.new(roomW - 8, 2.2, 2.0), position = Vector3.new(0, 1.1, 129.0), color = Color3.fromRGB(255, 250, 242), parent = room })

	local southTrim = makePart({ name = "SouthWallTrim", size = Vector3.new(roomW - 8, 2.4, 2.4), position = Vector3.new(0, 24.5, 128.9), color = Color3.fromRGB(214, 158, 98), parent = room })
	applyTileTexture(southTrim, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Front, Enum.NormalId.Top }, 12, 12, 0.12)

	local southUpper = makePart({ name = "SouthWallUpper", size = Vector3.new(roomW, wallH - 24, 4), position = Vector3.new(0, 24 + (wallH - 24) * 0.5, 132), color = Color3.fromRGB(255, 246, 230), parent = room })
	applyTileTexture(southUpper, StylizedTextures.WallpaperPatisserieMotif, { Enum.NormalId.Front }, 18, 18, 0.06)

	for _, cx in ipairs({ -74, 74 }) do
		buildShakerCabinet(room, CFrame.new(cx, 84, 124), 46, 26, 12, Color3.fromRGB(252, 204, 148))
	end
	local southShelf = makePart({ name = "SouthGiantShelf", size = Vector3.new(210, 2.6, 16), position = Vector3.new(0, 56, 122), color = Color3.fromRGB(204, 144, 84), parent = room })
	applyTileTexture(southShelf, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Top, Enum.NormalId.Front }, 14, 14, 0.08)

	for i, propName in ipairs({ "giant_stockpot", "giant_jar_tall", "giant_coffee_mug", "giant_ketchup_bottle", "giant_jar_wide", "giant_frying_pan" }) do
		placeKit(propName, CFrame.new(-80 + (i - 1) * 32, 57.3, 121), room, 0.95, true, true)
	end

	-- 4) COZY CEILING WITH HONEY-OAK BEAMS (strictly below Y = 112.0 & inside Z in [-130, 130]!)
	makePart({ name = "KitchenCeiling", size = Vector3.new(roomW + 8, 3, roomD + 8), position = Vector3.new(0, wallH + 1.5, 0), color = Color3.fromRGB(255, 250, 242), parent = room })
	for _, bx in ipairs({ -90, 0, 90 }) do
		local beam = makePart({ name = "CeilingBeam_" .. tostring(bx), size = Vector3.new(5.5, 5.5, roomD - 4), position = Vector3.new(bx, wallH - 2.75, 0), color = Color3.fromRGB(196, 140, 82), parent = room })
		applyTileTexture(beam, StylizedTextures.WoodHoneyPlanks, { Enum.NormalId.Bottom, Enum.NormalId.Left, Enum.NormalId.Right }, 14, 14, 0.10)
	end
	for _, lx in ipairs({ -70, 0, 70 }) do
		for _, lz in ipairs({ -52, 52 }) do
			makeCylinder({ name = "LampCord", radius = 0.7, height = 18.5, cframe = CFrame.new(lx, wallH - 14.75, lz), color = Color3.fromRGB(72, 68, 82), canCollide = false, parent = room })
			makeCylinder({ name = "LampShade", radius = 9.5, height = 5.0, cframe = CFrame.new(lx, wallH - 24, lz), color = Color3.fromRGB(255, 212, 118), canCollide = false, parent = room })
			local bulb = makePart({ name = "LampBulb", size = Vector3.new(6, 3.5, 6), position = Vector3.new(lx, wallH - 26.8, lz), color = Color3.fromRGB(255, 248, 224), material = Enum.Material.Neon, shape = Enum.PartType.Ball, canCollide = false, castShadow = false, parent = room })
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 244, 218)
			pl.Brightness = 0.85
			pl.Range = 95
			pl.Parent = bulb
		end
	end

	-- 5) COLOSSAL KITCHEN APPLIANCES IN THE 4 CORNERS (cleanly clear of BasePlot_1/4/5/8 back walls!)
	placeKit("giant_fridge_tower", CFrame.new(-126, 0, -110) * CFrame.Angles(0, math.rad(145), 0), room, 0.72, true, true)
	placeKit("giant_stove_tower", CFrame.new(126, 0, -110) * CFrame.Angles(0, math.rad(-145), 0), room, 0.76, true, true)
	placeKit("giant_oven_tower", CFrame.new(-126, 0, 110) * CFrame.Angles(0, math.rad(35), 0), room, 0.76, true, true)
	placeKit("giant_fridge_tower", CFrame.new(126, 0, 110) * CFrame.Angles(0, math.rad(-35), 0), room, 0.72, true, true)

	placeKit("giant_crate_produce", CFrame.new(-66, 0, 104) * CFrame.Angles(0, math.rad(20), 0), room, 0.85, true, true)
	placeKit("giant_crate_produce", CFrame.new(66, 0, 104) * CFrame.Angles(0, math.rad(-20), 0), room, 0.85, true, true)
	placeKit("giant_table_bistro", CFrame.new(-58, 0, 68), room, 1.0, true, true)
	placeKit("giant_table_bistro", CFrame.new(58, 0, 68), room, 1.0, true, true)
	placeKit("giant_table_bistro", CFrame.new(-58, 0, -68), room, 1.0, true, true)
	placeKit("giant_table_bistro", CFrame.new(58, 0, -68), room, 1.0, true, true)
end

-- =============================================================================
-- PRE-BUILT 3D WEATHER FX (ZERO BLOCKY LIGHT CUBES! SOFT VOLUMETRIC BEAMS + SNOW DRIFTS!)
-- =============================================================================

local function buildWeatherGroundFX(parent: Instance)
	local fxRoot = Instance.new("Folder")
	fxRoot.Name = "WeatherGroundFX"
	fxRoot.Parent = parent

	-- 1) BLIZZARD SNOW LAYER: 36 Sculpted 3D Snow Drifts + 14 Window Icicles (Floor Frost uses CountertopFloor.BlizzardFrostTex -> ZERO z-fighting!)
	local snowFolder = Instance.new("Folder")
	snowFolder.Name = "SnowLayer"
	snowFolder.Parent = fxRoot

	local driftCoords: { { number } } = {
		{ -68, 0.6, -118, 24, 3.6, 14 }, { -44, 0.5, -114, 18, 2.8, 12 }, { 44, 0.5, -114, 18, 2.8, 12 }, { 68, 0.6, -118, 24, 3.6, 14 },
		{ -96, 0.8, -118, 26, 4.4, 16 }, { 96, 0.8, -118, 26, 4.4, 16 },
		{ -52, 35.6, -128.5, 32, 2.8, 7 }, { 0, 35.6, -128.5, 42, 3.2, 7 }, { 52, 35.6, -128.5, 32, 2.8, 7 },
		{ -80, 0.5, -88, 18, 2.6, 14 }, { 80, 0.5, -88, 18, 2.6, 14 },
		{ -80, 0.45, -44, 16, 2.2, 12 }, { 80, 0.45, -44, 16, 2.2, 12 },
		{ -80, 0.45, 0, 16, 2.4, 12 }, { 80, 0.45, 0, 16, 2.4, 12 },
		{ -80, 0.45, 44, 16, 2.2, 12 }, { 80, 0.45, 44, 16, 2.2, 12 },
		{ -80, 0.55, 88, 20, 2.8, 14 }, { 80, 0.55, 88, 20, 2.8, 14 },
		{ -46, 0.5, -24, 16, 2.4, 13 }, { 46, 0.5, -24, 16, 2.4, 13 },
		{ -46, 0.5, 24, 16, 2.4, 13 }, { 46, 0.5, 24, 16, 2.4, 13 },
		{ -28, 0.45, -44, 15, 2.2, 11 }, { 28, 0.45, -44, 15, 2.2, 11 },
		{ -34, 0.45, 42, 15, 2.2, 11 }, { 34, 0.45, 42, 15, 2.2, 11 },
		{ -56, 0.5, 116, 22, 3.0, 14 }, { 0, 0.5, 120, 26, 3.2, 14 }, { 56, 0.5, 116, 22, 3.0, 14 },
		{ -20, 0.4, 82, 14, 1.9, 10 }, { 20, 0.4, 82, 14, 1.9, 10 },
		{ -52, 0.45, -58, 14, 2.1, 11 }, { 52, 0.45, -58, 14, 2.1, 11 },
		{ -52, 0.45, 58, 14, 2.1, 11 }, { 52, 0.45, 58, 14, 2.1, 11 },
	}
	for i, d in ipairs(driftCoords) do
		local drift = makePart({ name = "SnowDrift_" .. tostring(i), size = Vector3.new(d[4], d[5], d[6]), position = Vector3.new(d[1], d[2], d[3]), color = Color3.fromRGB(246, 252, 255), shape = Enum.PartType.Ball, transparency = 1, canCollide = false, castShadow = false, parent = snowFolder })
		drift:SetAttribute("TargetTransparency", 0.04)
	end

	for i = 1, 14 do
		local ix = -65 + (i - 1) * 10
		local ih = 4.5 + (i % 3) * 2.4
		local icicle = makePart({ name = "WindowIcicle_" .. tostring(i), size = Vector3.new(1.5, ih, 1.5), cframe = CFrame.new(ix, 93.6 - ih * 0.5, -129.6) * CFrame.Angles(0, math.rad(45), 0), color = Color3.fromRGB(162, 236, 255), material = Enum.Material.Glass, transparency = 1, canCollide = false, castShadow = false, parent = snowFolder })
		icicle:SetAttribute("TargetTransparency", 0.16)
	end

	-- 2) STORM RAIN PUDDLES (strictly clear of ALL pathway runners -> ZERO z-fighting!)
	local stormFolder = Instance.new("Folder")
	stormFolder.Name = "StormPuddles"
	stormFolder.Parent = fxRoot
	local puddleCoords = {
		{ -34, -48, 8 }, { 36, -48, 8 }, { -56, -4, 7 }, { 56, -4, 7 },
		{ -52, 42, 8 }, { 52, 42, 8 }, { -26, 82, 8 }, { 26, 82, 8 },
		{ -28, -84, 8 }, { 28, -84, 8 }, { -70, 42, 6 }, { 70, -42, 6 },
	}
	for i, pc in ipairs(puddleCoords) do
		local pud = makeCylinder({ name = "RainPuddle_" .. tostring(i), radius = pc[3], height = 0.08, cframe = CFrame.new(pc[1], 0.04, pc[2]), color = Color3.fromRGB(122, 188, 236), material = Enum.Material.Glass, reflectance = 0.4, transparency = 1, canCollide = false, castShadow = false, parent = stormFolder })
		pud:SetAttribute("TargetTransparency", 0.36)
	end

	-- 3) HEATWAVE SOFT VOLUMETRIC GOD-RAY BEAMS (ZERO BLOCKY NEON CUBES!!)
	local heatFolder = Instance.new("Folder")
	heatFolder.Name = "HeatSunbeams"
	heatFolder.Parent = fxRoot
	local beamAnchor = makePart({ name = "SunbeamAnchor", size = Vector3.new(2, 2, 2), position = Vector3.new(0, 60, -100), transparency = 1, canCollide = false, castShadow = false, parent = heatFolder })
	for i, sx in ipairs({ -46, -15, 15, 46 }) do
		local a0 = Instance.new("Attachment")
		a0.Name = "RayTop_" .. i
		a0.WorldPosition = Vector3.new(sx, 89, -129)
		a0.Parent = beamAnchor

		local a1 = Instance.new("Attachment")
		a1.Name = "RayBot_" .. i
		a1.WorldPosition = Vector3.new(sx + 6, 12, -74)
		a1.Parent = beamAnchor

		local beam = Instance.new("Beam")
		beam.Name = "VolumetricSunbeam_" .. i
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Texture = StylizedTextures.SunbeamSoftShaft
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Width0 = 15
		beam.Width1 = 34
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 244, 188), Color3.fromRGB(255, 204, 102))
		beam.Transparency = NumberSequence.new(1)
		beam.Enabled = false
		beam.Parent = beamAnchor
	end

	-- 4) 3D RAINBOW ARC outside the Panoramic Window during `rainbow`
	local rainbowFolder = Instance.new("Folder")
	rainbowFolder.Name = "RainbowArc"
	rainbowFolder.Parent = fxRoot
	local bandColors = {
		Color3.fromRGB(255, 84, 98), Color3.fromRGB(255, 168, 62), Color3.fromRGB(255, 236, 74),
		Color3.fromRGB(92, 236, 148), Color3.fromRGB(82, 198, 255), Color3.fromRGB(186, 114, 255),
	}
	for bIdx, col in ipairs(bandColors) do
		local radius = 92 - (bIdx - 1) * 5.2
		for seg = 1, 14 do
			local a0 = math.rad(14 + (seg - 1) * (152 / 14))
			local a1 = math.rad(14 + seg * (152 / 14))
			local am = (a0 + a1) * 0.5
			local segLen = radius * (a1 - a0) + 1.2
			local rx = math.cos(am) * radius
			local ry = 22 + math.sin(am) * radius * 0.85
			local arcSeg = makePart({ name = string.format("RainbowBand_%d_%d", bIdx, seg), size = Vector3.new(segLen, 4.6, 2.2), cframe = CFrame.new(rx, ry, -172) * CFrame.Angles(0, 0, am - math.pi * 0.5), color = col, material = Enum.Material.Neon, transparency = 1, canCollide = false, castShadow = false, parent = rainbowFolder })
			arcSeg:SetAttribute("TargetTransparency", 0.24)
		end
	end

	-- 5) TOXIC FOG LOW-LYING PARTICLE MIST (NO hard Neon brick slicing floors!)
	local toxicFolder = Instance.new("Folder")
	toxicFolder.Name = "ToxicMist"
	toxicFolder.Parent = fxRoot
	local fogPad = makePart({ name = "ToxicFogEmitterPad", size = Vector3.new(240, 1, 200), position = Vector3.new(0, 1.5, 0), transparency = 1, canCollide = false, castShadow = false, parent = toxicFolder })
	local fogEm = Instance.new("ParticleEmitter")
	fogEm.Name = "ToxicGroundFog"
	fogEm.Texture = StylizedTextures.ToxicBubble
	fogEm.Rate = 0
	fogEm:SetAttribute("TargetRate", 28)
	fogEm.Speed = NumberRange.new(1.5, 3.5)
	fogEm.Lifetime = NumberRange.new(3, 5)
	fogEm.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(0.7, 2.8), NumberSequenceKeypoint.new(1, 0) })
	fogEm.Color = ColorSequence.new(Color3.fromRGB(132, 248, 98), Color3.fromRGB(76, 198, 72))
	fogEm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.5), NumberSequenceKeypoint.new(1, 1) })
	fogEm.LightEmission = 0.65
	fogEm.Parent = fogPad
end

-- =============================================================================
-- MAIN BUILD ENTRYPOINT
-- =============================================================================

function HubBuilder.BuildHub(): Model
	for _, oldName in ipairs({ "DDTF_Assets", "DDTF_Environment", "Baseplate", "DDTF_Hub" }) do
		local old = workspace:FindFirstChild(oldName)
		if old then old:Destroy() end
	end

	ensureBaseCollisionGroups()
	HubBuilder.ApplyStylizedLighting()
	HubBuilder.PreloadKitchenKit(false)

	local hub = Instance.new("Model")
	hub.Name = "DDTF_Hub"
	hub.Parent = workspace

	buildGiantKitchenRoom(hub)
	buildCentralPortal(hub)
	HubBuilder.SetActivePortalWorld("ice_cream_kingdom", false)
	buildWeatherGroundFX(hub)
	buildVisualLeaderboardWall(hub)

	local existingSpawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if existingSpawn then
		existingSpawn.Anchored = true
		existingSpawn.Size = Vector3.new(10, 0.4, 10)
		existingSpawn.CFrame = CFrame.new(0, 0.4, 50)
		existingSpawn.Transparency = 1
		existingSpawn.CanCollide = false
		existingSpawn.Neutral = true
		local decal = existingSpawn:FindFirstChildOfClass("Decal")
		if decal then decal.Transparency = 1 end
	end

	local stallsFolder = Instance.new("Folder")
	stallsFolder.Name = "HubStalls"
	stallsFolder.Parent = hub
	buildServiceCounter(stallsFolder, Vector3.new(-36, 0, 96), "hub_counter_shop", "🛒 LOJA DE GEARS", "Tapas, Molas, Jetpack & Escudo", Color3.fromRGB(232, 74, 95), "shop")
	buildServiceCounter(stallsFolder, Vector3.new(0, 0, 100), "hub_counter_pets", "🥚 CHOCADEIRA DE PETS", "Ovos & Pets de Extração", Color3.fromRGB(156, 88, 245), "pets")
	buildServiceCounter(stallsFolder, Vector3.new(36, 0, 96), "hub_counter_rebirth", "🎂 REBIRTH & ANDARES", "+Multiplicador • Novos Andares", Color3.fromRGB(242, 186, 42), "rebirth")

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "BasePlots"
	plotsFolder.Parent = hub
	for i = 1, WorldCatalog.Base.PlotCount do
		buildPatisserieBase(plotsFolder, i)
		task.wait()
	end

	print("[HubBuilder] Built V2 Stylized Giant Kitchen (Zero Z-Fighting, Swirling Sculpted Portals, Volumetric Beams & Full Glass Boutiques)!")
	return hub
end

return HubBuilder
