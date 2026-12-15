--!strict
-- WorldCatalog: Single source of truth for the 8 Rotating Vertical Worlds (+ Secret Cosmic World),
-- 68 Brainrot/Cartoon Foods, 6 Dynamic Weathers (Weather x World/Food synergy),
-- Extraction/Drop/Rot rules, Balanced Gear Shop, and Steal-a-Brainrot Rebirth Progression.

local WorldCatalog = {}

-- =============================================================================
-- PORTAL & EXTRACTION CORE NUMBERS
-- =============================================================================

WorldCatalog.Portal = {
	DurationSeconds = 420, -- 7 minutes per rotating world
	FinalBonusWindowRatio = 0.10, -- Last 10% of total portal duration (42s on 7 min)
	MaxFinalBonusMultiplier = 0.35, -- Up to +35% extraction value/$/s bonus
	FinalBonusPublicServerOnly = true, -- Only active when game.PrivateServerId == ""
	FinalBonusMinPublicPlayers = 2, -- Minimum players in public server for final-time bonus
	SafeZoneRadius = 24, -- Anti-spawn-camp radius around portal exit/entry
	RotationOrder = {
		"fruit_orchard",
		"pasta_village",
		"ice_cream_kingdom",
		"fast_food_factory",
		"bakery_town",
		"tokyo_night_market",
		"cheese_citadel",
		"bbq_volcano",
	},
	SecretWorldId = "cosmic_kitchen",
	SecretWorldChance = 0.06, -- 6% surprise chance on each rotation (or summoned via Dimensional Ticket)
}

WorldCatalog.Extraction = {
	DropRotSeconds = 5.0, -- Dropped foods rot after 5s on the ground
	ToxicFogRotSeconds = 2.5, -- Accelerated rot during Toxic Fog
	PanicRunSpeed = 14.5, -- Studs/sec that dropped foods run away on cartoon legs
	PanicDespawnSeconds = 18.0, -- Max lifetime of an unclaimed dropped food
	KnockbackBaseForce = 68, -- Horizontal launch speed when slapped
	KnockbackUpForce = 32, -- Upward arc when slapped
	KnockbackImmunitySeconds = 2.5, -- Anti-stunlock grace window
	BaseCarrySlots = 4, -- Starting stack slots before upgrades/pets
	MaxCarrySlots = 12,
}

WorldCatalog.Base = {
	PlotCount = 8, -- 8 player base plots in a circle around the Central Portal Plaza
	AllowStealing = true, -- Steal-a-Brainrot style base raid (toggleable!)
	BaseLockDurationSeconds = 60, -- Starting laser lock duration
	BaseLockBonusPerRebirth = 10, -- +10s lock duration per Rebirth
	BaseLockCooldownSeconds = 15, -- Brief window after unlock before re-locking
	OfflineIncomeCapSeconds = 14400, -- 4 hours offline cap
	OfflineIncomeEfficiency = 0.5, -- 50% offline $/s rate
}

-- =============================================================================
-- SIZE, CONDITION & MUTATION MODIFIERS
-- =============================================================================

export type SizeModifier = {
	id: string,
	label: string,
	scale: number,
	weightMultiplier: number,
	incomeMultiplier: number,
	chance: number,
}

WorldCatalog.Sizes = {
	mini = { id = "mini", label = "Mini", scale = 0.65, weightMultiplier = 0.6, incomeMultiplier = 0.85, chance = 0.14 },
	normal = { id = "normal", label = "Normal", scale = 1.0, weightMultiplier = 1.0, incomeMultiplier = 1.0, chance = 0.56 },
	large = { id = "large", label = "Grande", scale = 1.45, weightMultiplier = 1.5, incomeMultiplier = 2.0, chance = 0.21 },
	giant = { id = "giant", label = "GIGANTE", scale = 2.35, weightMultiplier = 2.6, incomeMultiplier = 6.0, chance = 0.085 },
	colossal = { id = "colossal", label = "COLOSSAL", scale = 3.2, weightMultiplier = 4.0, incomeMultiplier = 15.0, chance = 0.005 },
}

export type ConditionModifier = {
	id: string,
	label: string,
	incomeMultiplier: number,
	slipperyFactor: number,
	colorTint: Color3?,
}

WorldCatalog.Conditions = {
	fresh = { id = "fresh", label = "Fresco", incomeMultiplier = 1.0, slipperyFactor = 0.0, colorTint = nil },
	crispy = { id = "crispy", label = "Crocante", incomeMultiplier = 1.8, slipperyFactor = -0.1, colorTint = Color3.fromRGB(255, 195, 95) },
	juicy = { id = "juicy", label = "Suculento", incomeMultiplier = 1.8, slipperyFactor = 0.05, colorTint = Color3.fromRGB(130, 255, 165) },
	crystallized = { id = "crystallized", label = "Cristalizado", incomeMultiplier = 2.2, slipperyFactor = 0.1, colorTint = Color3.fromRGB(150, 235, 255) },
	melted = { id = "melted", label = "Derretido", incomeMultiplier = 0.6, slipperyFactor = 0.45, colorTint = Color3.fromRGB(255, 220, 170) },
	chilled = { id = "chilled", label = "Esfriado", incomeMultiplier = 0.75, slipperyFactor = 0.1, colorTint = Color3.fromRGB(170, 200, 230) },
	soggy = { id = "soggy", label = "Encharcado", incomeMultiplier = 0.7, slipperyFactor = 0.35, colorTint = Color3.fromRGB(140, 160, 180) },
	rotten = { id = "rotten", label = "Podre", incomeMultiplier = 0.3, slipperyFactor = 0.5, colorTint = Color3.fromRGB(115, 165, 65) },
	matured = { id = "matured", label = "Maturado Supremo", incomeMultiplier = 3.0, slipperyFactor = 0.15, colorTint = Color3.fromRGB(190, 225, 95) },
}

-- =============================================================================
-- 6 DYNAMIC WEATHERS (WEATHER x WORLD / FOOD SYNERGY)
-- =============================================================================

export type WeatherDef = {
	id: string,
	name: string,
	icon: string,
	description: string,
	weight: number,
	skyTint: Color3,
	ambientColor: Color3,
	brightness: number,
	fogDensity: number,
	windForce: number,
	rotSecondsOverride: number?,
	giantChanceMultiplier: number,
	globalIncomeBonus: number,
	specialMutationId: string?,
	positiveTags: { string },
	positiveCondition: string?,
	negativeTags: { string },
	negativeCondition: string?,
}

WorldCatalog.Weathers = {
	heatwave = {
		id = "heatwave",
		name = "Onda de Calor",
		icon = "☀️",
		description = "Sorvetes derretem rápido! Churrasco, Padaria e Fast Food ficam Extra Crocantes (+1.8x).",
		weight = 22,
		skyTint = Color3.fromRGB(255, 210, 145),
		ambientColor = Color3.fromRGB(165, 125, 95),
		brightness = 3.2,
		fogDensity = 0.22,
		windForce = 0.0,
		rotSecondsOverride = 4.0,
		giantChanceMultiplier = 1.0,
		globalIncomeBonus = 1.0,
		specialMutationId = "golden",
		positiveTags = { "spicy", "grilled", "baked", "fried" },
		positiveCondition = "crispy",
		negativeTags = { "ice_cream", "frozen", "dairy" },
		negativeCondition = "melted",
	},
	blizzard = {
		id = "blizzard",
		name = "Frente Fria",
		icon = "❄️",
		description = "Sorvetes cristalizam (+2.2x) e não derretem! Massas e pratos quentes esfriam (-25%).",
		weight = 20,
		skyTint = Color3.fromRGB(175, 220, 255),
		ambientColor = Color3.fromRGB(125, 155, 195),
		brightness = 2.3,
		fogDensity = 0.36,
		windForce = 8.0,
		rotSecondsOverride = 8.0,
		giantChanceMultiplier = 1.0,
		globalIncomeBonus = 1.0,
		specialMutationId = "frozen",
		positiveTags = { "ice_cream", "frozen", "sweet" },
		positiveCondition = "crystallized",
		negativeTags = { "pasta", "hot", "grilled" },
		negativeCondition = "chilled",
	},
	storm = {
		id = "storm",
		name = "Tempestade Tropical",
		icon = "🌧️",
		description = "Frutas ficam Suculentas (+1.8x) e 2x mais Gigantes! Pães/fritas encharcam (-30%). Raios criam Elétricas!",
		weight = 20,
		skyTint = Color3.fromRGB(115, 140, 175),
		ambientColor = Color3.fromRGB(95, 110, 135),
		brightness = 1.8,
		fogDensity = 0.4,
		windForce = 12.0,
		rotSecondsOverride = nil,
		giantChanceMultiplier = 2.0,
		globalIncomeBonus = 1.0,
		specialMutationId = "electric",
		positiveTags = { "fruit", "seafood" },
		positiveCondition = "juicy",
		negativeTags = { "baked", "fried" },
		negativeCondition = "soggy",
	},
	windstorm = {
		id = "windstorm",
		name = "Ventania Caótica",
		icon = "🌪️",
		description = "Rajadas fortes balançam pilhas altas, mas TUDO extraído ganha +50% bônus de coragem!",
		weight = 16,
		skyTint = Color3.fromRGB(195, 225, 215),
		ambientColor = Color3.fromRGB(130, 150, 145),
		brightness = 2.6,
		fogDensity = 0.28,
		windForce = 24.0,
		rotSecondsOverride = nil,
		giantChanceMultiplier = 1.25,
		globalIncomeBonus = 1.5,
		specialMutationId = "silvered",
		positiveTags = {},
		positiveCondition = nil,
		negativeTags = {},
		negativeCondition = nil,
	},
	toxic_fog = {
		id = "toxic_fog",
		name = "Névoa Tóxica",
		icon = "☢️",
		description = "Comidas caídas apodrecem em 2.5s! Queijos viram Maturados Supremos (+3x) e alta chance de Radioativa!",
		weight = 14,
		skyTint = Color3.fromRGB(135, 210, 120),
		ambientColor = Color3.fromRGB(95, 135, 85),
		brightness = 1.9,
		fogDensity = 0.45,
		windForce = 4.0,
		rotSecondsOverride = 2.5,
		giantChanceMultiplier = 1.15,
		globalIncomeBonus = 1.15,
		specialMutationId = "radioactive",
		positiveTags = { "cheese", "aged" },
		positiveCondition = "matured",
		negativeTags = { "fruit", "sweet" },
		negativeCondition = "rotten",
	},
	rainbow = {
		id = "rainbow",
		name = "Céu Arco-Íris",
		icon = "🌈",
		description = "EVENTO RARO! Todas as comidas ganham +1.5x, 2x chance de Gigante/Colossal e mutação Arco-Íris!",
		weight = 8,
		skyTint = Color3.fromRGB(255, 195, 245),
		ambientColor = Color3.fromRGB(165, 140, 195),
		brightness = 3.0,
		fogDensity = 0.16,
		windForce = 0.0,
		rotSecondsOverride = 7.0,
		giantChanceMultiplier = 2.2,
		globalIncomeBonus = 1.5,
		specialMutationId = "rainbow",
		positiveTags = { "fruit", "pasta", "ice_cream", "sweet", "baked", "fried", "cheese", "grilled", "seafood", "spicy" },
		positiveCondition = "juicy",
		negativeTags = {},
		negativeCondition = nil,
	},
}

-- =============================================================================
-- 8 ROTATING VERTICAL WORLDS (+ 1 SECRET COSMIC WORLD)
-- =============================================================================

export type WorldDef = {
	id: string,
	name: string,
	shortName: string,
	icon: string,
	themeTag: string,
	description: string,
	portalColor: Color3,
	accentColor: Color3,
	groundColor: Color3,
	skyColor: Color3,
	gravityMultiplier: number,
	signatureMutation: string,
	hazards: { string },
	originOffset: Vector3, -- Dedicated 3D world coordinates (non-overlapping!)
}

WorldCatalog.Worlds = {
	fruit_orchard = {
		id = "fruit_orchard",
		name = "Pomar Tropical",
		shortName = "Frutas",
		icon = "🍓",
		themeTag = "fruit",
		description = "Árvores gigantes, poças de suco escorregadias e melancias rolantes!",
		portalColor = Color3.fromRGB(46, 204, 113),
		accentColor = Color3.fromRGB(255, 88, 105),
		groundColor = Color3.fromRGB(98, 198, 92),
		skyColor = Color3.fromRGB(120, 215, 255),
		gravityMultiplier = 1.0,
		signatureMutation = "overgrown",
		hazards = { "WetFloor", "RollingWatermelon", "Fan" },
		originOffset = Vector3.new(0, 0, -900),
	},
	pasta_village = {
		id = "pasta_village",
		name = "Vila das Massas",
		shortName = "Massas",
		icon = "🍝",
		themeTag = "pasta",
		description = "Canais de molho quente, jatos de vapor e rolos de massa gigantes!",
		portalColor = Color3.fromRGB(235, 168, 52),
		accentColor = Color3.fromRGB(220, 58, 48),
		groundColor = Color3.fromRGB(242, 214, 152),
		skyColor = Color3.fromRGB(255, 218, 165),
		gravityMultiplier = 1.0,
		signatureMutation = "golden",
		hazards = { "SauceRiver", "RollingPin", "SteamVent" },
		originOffset = Vector3.new(900, 0, -900),
	},
	ice_cream_kingdom = {
		id = "ice_cream_kingdom",
		name = "Reino dos Sorvetes",
		shortName = "Sorvetes",
		icon = "🍦",
		themeTag = "ice_cream",
		description = "Montanhas de chantilly, gravidade leve e pontes de wafer que quebram!",
		portalColor = Color3.fromRGB(255, 118, 188),
		accentColor = Color3.fromRGB(115, 232, 255),
		groundColor = Color3.fromRGB(255, 206, 230),
		skyColor = Color3.fromRGB(205, 230, 255),
		gravityMultiplier = 0.82,
		signatureMutation = "crystallized",
		hazards = { "BreakingWafer", "StickyGum", "WetFloor" },
		originOffset = Vector3.new(-900, 0, -900),
	},
	fast_food_factory = {
		id = "fast_food_factory",
		name = "Fábrica do Fast Food",
		shortName = "Fast Food",
		icon = "🍔",
		themeTag = "fried",
		description = "Esteiras rolantes contrárias, prensas e carrinhos NPC fora de controle!",
		portalColor = Color3.fromRGB(245, 76, 56),
		accentColor = Color3.fromRGB(255, 205, 42),
		groundColor = Color3.fromRGB(215, 218, 228),
		skyColor = Color3.fromRGB(255, 195, 145),
		gravityMultiplier = 1.0,
		signatureMutation = "phoenix",
		hazards = { "Conveyor", "Gate", "NPCCart" },
		originOffset = Vector3.new(900, 0, 0),
	},
	bakery_town = {
		id = "bakery_town",
		name = "Vila da Padaria",
		shortName = "Padaria",
		icon = "🥐",
		themeTag = "baked",
		description = "Fornos gigantes soprando ondas de ar quente e pontes de baguete!",
		portalColor = Color3.fromRGB(224, 152, 74),
		accentColor = Color3.fromRGB(255, 230, 175),
		groundColor = Color3.fromRGB(235, 198, 148),
		skyColor = Color3.fromRGB(255, 232, 190),
		gravityMultiplier = 1.0,
		signatureMutation = "copper",
		hazards = { "Fan", "FlourSlide", "Gate" },
		originOffset = Vector3.new(-900, 0, 0),
	},
	tokyo_night_market = {
		id = "tokyo_night_market",
		name = "Feira Noturna Neon",
		shortName = "Oriental",
		icon = "🍣",
		themeTag = "seafood",
		description = "Telhados neon sobre o abismo com trem-bala cruzando em alta velocidade!",
		portalColor = Color3.fromRGB(142, 68, 255),
		accentColor = Color3.fromRGB(0, 240, 255),
		groundColor = Color3.fromRGB(48, 52, 76),
		skyColor = Color3.fromRGB(25, 28, 62),
		gravityMultiplier = 0.95,
		signatureMutation = "electric",
		hazards = { "BulletTrain", "NarrowBridge", "Fan" },
		originOffset = Vector3.new(900, 0, 900),
	},
	cheese_citadel = {
		id = "cheese_citadel",
		name = "Cidadela dos Queijos",
		shortName = "Queijos",
		icon = "🧀",
		themeTag = "cheese",
		description = "Torres de queijo suíço com buracos-armadilha e ratos ladrões!",
		portalColor = Color3.fromRGB(255, 208, 48),
		accentColor = Color3.fromRGB(255, 248, 215),
		groundColor = Color3.fromRGB(255, 218, 92),
		skyColor = Color3.fromRGB(225, 240, 255),
		gravityMultiplier = 1.0,
		signatureMutation = "radioactive",
		hazards = { "CheesePit", "NPCCart", "WetFloor" },
		originOffset = Vector3.new(-900, 0, 900),
	},
	bbq_volcano = {
		id = "bbq_volcano",
		name = "Vulcão da Brasa",
		shortName = "Churrasco",
		icon = "🥩",
		themeTag = "grilled",
		description = "Ilhas sobre brasa ardente, grelhas quentes em ciclo e gêiseres de pimenta!",
		portalColor = Color3.fromRGB(255, 92, 32),
		accentColor = Color3.fromRGB(255, 185, 52),
		groundColor = Color3.fromRGB(78, 62, 60),
		skyColor = Color3.fromRGB(255, 130, 75),
		gravityMultiplier = 1.0,
		signatureMutation = "phoenix",
		hazards = { "HotGrill", "SpiceGeyser", "Conveyor" },
		originOffset = Vector3.new(0, 0, 900),
	},
	cosmic_kitchen = {
		id = "cosmic_kitchen",
		name = "Cozinha Cósmica",
		shortName = "Cósmico",
		icon = "🌌",
		themeTag = "cosmic",
		description = "MUNDO SECRETO! Gravidade espacial, lasers e comidas Celestiais & do Vazio!",
		portalColor = Color3.fromRGB(98, 24, 255),
		accentColor = Color3.fromRGB(255, 85, 235),
		groundColor = Color3.fromRGB(32, 24, 58),
		skyColor = Color3.fromRGB(14, 10, 32),
		gravityMultiplier = 0.65,
		signatureMutation = "celestial",
		hazards = { "LaserGate", "Fan", "Conveyor" },
		originOffset = Vector3.new(0, 250, -1800),
	},
}

-- =============================================================================
-- 68 BRAINROT / CARTOON FOODS (8 PER WORLD + 4 COSMIC SECRET)
-- =============================================================================

export type CatalogFoodDef = {
	id: string,
	name: string,
	worldId: string,
	rarity: "common" | "uncommon" | "rare" | "epic" | "legendary" | "mythic",
	ring: number, -- 1 = near portal, 2 = mid risk, 3 = deep/hardest extraction
	baseIncomePerSec: number,
	baseWeight: number,
	tags: { string },
	rotBonus: boolean?, -- True if rotten/matured actually increases value (e.g. Gorgonzola!)
	primaryColor: Color3,
	secondaryColor: Color3,
	shapeStyle: string,
}

local function makeFood(
	id: string,
	name: string,
	worldId: string,
	rarity: "common" | "uncommon" | "rare" | "epic" | "legendary" | "mythic",
	ring: number,
	income: number,
	weight: number,
	tags: { string },
	c1: Color3,
	c2: Color3,
	shapeStyle: string,
	rotBonus: boolean?
): CatalogFoodDef
	return {
		id = id,
		name = name,
		worldId = worldId,
		rarity = rarity,
		ring = ring,
		baseIncomePerSec = income,
		baseWeight = weight,
		tags = tags,
		rotBonus = rotBonus,
		primaryColor = c1,
		secondaryColor = c2,
		shapeStyle = shapeStyle,
	}
end

local FOODS_LIST: { CatalogFoodDef } = {
	-- 1) POMAR TROPICAL (Frutas)
	makeFood("maca_sorriso", "Maçã Sorriso", "fruit_orchard", "common", 1, 4, 1.0, { "fruit" }, Color3.fromRGB(235, 55, 55), Color3.fromRGB(70, 195, 75), "apple"),
	makeFood("banana_maluca", "Banana Maluca", "fruit_orchard", "common", 1, 6, 0.9, { "fruit" }, Color3.fromRGB(255, 224, 58), Color3.fromRGB(165, 118, 45), "banana"),
	makeFood("morango_feliz", "Morango Feliz", "fruit_orchard", "uncommon", 1, 12, 0.8, { "fruit", "sweet" }, Color3.fromRGB(245, 48, 86), Color3.fromRGB(68, 196, 82), "berry"),
	makeFood("abacaxi_rei", "Abacaxi Rei", "fruit_orchard", "rare", 2, 28, 1.6, { "fruit" }, Color3.fromRGB(250, 192, 42), Color3.fromRGB(48, 178, 78), "pineapple"),
	makeFood("melancia_bombada", "Melancia Bombada", "fruit_orchard", "rare", 2, 42, 2.5, { "fruit" }, Color3.fromRGB(48, 168, 72), Color3.fromRGB(248, 65, 92), "watermelon"),
	makeFood("manga_dourada", "Manga Dourada", "fruit_orchard", "epic", 2, 85, 1.4, { "fruit", "sweet" }, Color3.fromRGB(255, 168, 35), Color3.fromRGB(255, 92, 65), "mango"),
	makeFood("pitaya_estrela", "Pitaya Estrela", "fruit_orchard", "legendary", 3, 220, 1.8, { "fruit" }, Color3.fromRGB(242, 45, 148), Color3.fromRGB(110, 238, 92), "dragonfruit"),
	makeFood("fruta_do_mundo", "Fruta do Mundo", "fruit_orchard", "mythic", 3, 650, 2.4, { "fruit", "sweet" }, Color3.fromRGB(255, 220, 65), Color3.fromRGB(92, 255, 220), "mythic_orb"),

	-- 2) VILA DAS MASSAS (Italiano)
	makeFood("espiralinho", "Macarrão Espiralinho", "pasta_village", "common", 1, 5, 1.0, { "pasta", "hot" }, Color3.fromRGB(250, 214, 110), Color3.fromRGB(220, 70, 50), "bowl"),
	makeFood("ravioli_bochechudo", "Ravioli Bochechudo", "pasta_village", "common", 1, 7, 1.0, { "pasta", "hot" }, Color3.fromRGB(248, 206, 118), Color3.fromRGB(240, 145, 70), "pillow"),
	makeFood("espaguete_almondega", "Espaguete Turbinado", "pasta_village", "uncommon", 1, 14, 1.3, { "pasta", "hot" }, Color3.fromRGB(245, 200, 92), Color3.fromRGB(185, 58, 42), "spaghetti"),
	makeFood("nhocao_saltitante", "Nhocão Saltitante", "pasta_village", "rare", 2, 32, 1.5, { "pasta", "hot" }, Color3.fromRGB(245, 225, 168), Color3.fromRGB(195, 52, 42), "bowl"),
	makeFood("lasanha_5_camadas", "Lasanha 5 Camadas", "pasta_village", "rare", 2, 48, 2.2, { "pasta", "hot", "cheese" }, Color3.fromRGB(242, 175, 62), Color3.fromRGB(205, 52, 42), "layered_cube"),
	makeFood("pizza_calabresa", "Pizza Calabresa", "pasta_village", "epic", 2, 92, 1.6, { "pasta", "hot", "cheese", "baked" }, Color3.fromRGB(255, 204, 72), Color3.fromRGB(215, 48, 42), "pizza"),
	makeFood("calzone_explosivo", "Calzone Explosivo", "pasta_village", "legendary", 3, 240, 2.0, { "pasta", "hot", "baked" }, Color3.fromRGB(228, 162, 78), Color3.fromRGB(235, 68, 45), "calzone"),
	makeFood("trufa_imperial", "Trufa Imperial", "pasta_village", "mythic", 3, 680, 2.1, { "pasta", "hot", "aged" }, Color3.fromRGB(68, 46, 38), Color3.fromRGB(255, 215, 72), "mythic_orb", true),

	-- 3) REINO DOS SORVETES (Doces)
	makeFood("picole_colorido", "Picolé Colorido", "ice_cream_kingdom", "common", 1, 5, 0.8, { "ice_cream", "sweet" }, Color3.fromRGB(255, 92, 158), Color3.fromRGB(95, 225, 255), "popsicle"),
	makeFood("casquinha_dupla", "Casquinha Dupla", "ice_cream_kingdom", "common", 1, 8, 0.9, { "ice_cream", "sweet" }, Color3.fromRGB(255, 155, 195), Color3.fromRGB(218, 155, 82), "cone"),
	makeFood("donut_fofinho", "Donut Fofinho", "ice_cream_kingdom", "uncommon", 1, 15, 1.0, { "sweet", "baked" }, Color3.fromRGB(255, 110, 185), Color3.fromRGB(225, 168, 95), "donut"),
	makeFood("cupcake_arcoiris", "Cupcake Arco-Íris", "ice_cream_kingdom", "rare", 2, 34, 1.2, { "sweet", "baked" }, Color3.fromRGB(165, 118, 255), Color3.fromRGB(255, 220, 125), "cupcake"),
	makeFood("milkshake_turbo", "Milkshake Turbo", "ice_cream_kingdom", "rare", 2, 50, 1.6, { "ice_cream", "sweet", "dairy" }, Color3.fromRGB(255, 145, 215), Color3.fromRGB(255, 250, 245), "cup"),
	makeFood("banana_split", "Banana Split Real", "ice_cream_kingdom", "epic", 2, 95, 1.9, { "ice_cream", "fruit", "sweet" }, Color3.fromRGB(255, 224, 72), Color3.fromRGB(255, 125, 168), "sundae"),
	makeFood("bolo_3_andares", "Bolo 3 Andares", "ice_cream_kingdom", "legendary", 3, 250, 2.6, { "sweet", "baked" }, Color3.fromRGB(255, 238, 245), Color3.fromRGB(255, 85, 142), "cake"),
	makeFood("sundae_galactico", "Sundae Galáctico", "ice_cream_kingdom", "mythic", 3, 700, 2.2, { "ice_cream", "sweet" }, Color3.fromRGB(115, 235, 255), Color3.fromRGB(215, 92, 255), "sundae"),

	-- 4) FÁBRICA DO FAST FOOD
	makeFood("batata_frita", "Batata Frita", "fast_food_factory", "common", 1, 5, 0.8, { "fried", "hot" }, Color3.fromRGB(255, 208, 52), Color3.fromRGB(225, 42, 42), "fries"),
	makeFood("nugget_corredor", "Nugget Corredor", "fast_food_factory", "common", 1, 7, 0.7, { "fried", "hot" }, Color3.fromRGB(228, 152, 58), Color3.fromRGB(255, 208, 95), "nugget"),
	makeFood("hotdog_turbo", "Hot-Dog Turbo", "fast_food_factory", "uncommon", 1, 14, 1.1, { "hot", "baked" }, Color3.fromRGB(218, 92, 62), Color3.fromRGB(245, 192, 102), "hotdog"),
	makeFood("taco_picante", "Taco Picante", "fast_food_factory", "rare", 2, 33, 1.2, { "hot", "spicy", "fried" }, Color3.fromRGB(245, 198, 68), Color3.fromRGB(78, 196, 72), "taco"),
	makeFood("xburguer_duplo", "X-Burguer Duplo", "fast_food_factory", "rare", 2, 46, 1.8, { "hot", "grilled", "cheese" }, Color3.fromRGB(235, 165, 72), Color3.fromRGB(132, 68, 42), "burger"),
	makeFood("balde_frango", "Balde de Frango", "fast_food_factory", "epic", 2, 90, 2.1, { "fried", "hot" }, Color3.fromRGB(225, 52, 48), Color3.fromRGB(232, 158, 68), "bucket"),
	makeFood("torre_onion_rings", "Torre de Onion Rings", "fast_food_factory", "legendary", 3, 235, 1.9, { "fried", "hot" }, Color3.fromRGB(235, 168, 58), Color3.fromRGB(255, 224, 132), "tower"),
	makeFood("mega_burguer_dourado", "Mega Burguer Dourado", "fast_food_factory", "mythic", 3, 690, 2.6, { "hot", "grilled", "cheese" }, Color3.fromRGB(255, 212, 48), Color3.fromRGB(255, 118, 42), "burger"),

	-- 5) VILA DA PADARIA
	makeFood("paozinho_quente", "Pãozinho Quente", "bakery_town", "common", 1, 5, 0.8, { "baked", "hot" }, Color3.fromRGB(235, 178, 98), Color3.fromRGB(252, 228, 175), "bread"),
	makeFood("croissant_dourado", "Croissant Dourado", "bakery_town", "common", 1, 8, 0.9, { "baked", "hot" }, Color3.fromRGB(242, 175, 68), Color3.fromRGB(255, 218, 128), "croissant"),
	makeFood("pretzel_gigante", "Pretzel Gigante", "bakery_town", "uncommon", 1, 15, 1.2, { "baked" }, Color3.fromRGB(185, 112, 52), Color3.fromRGB(255, 248, 235), "donut"),
	makeFood("sonho_recheado", "Sonho Recheado", "bakery_town", "rare", 2, 31, 1.1, { "baked", "sweet" }, Color3.fromRGB(248, 198, 115), Color3.fromRGB(255, 242, 165), "berry"),
	makeFood("baguete_espada", "Baguete Espada", "bakery_town", "rare", 2, 45, 1.5, { "baked" }, Color3.fromRGB(228, 165, 78), Color3.fromRGB(252, 224, 162), "baguette"),
	makeFood("brioche_real", "Brioche Real", "bakery_town", "epic", 2, 88, 1.6, { "baked", "sweet" }, Color3.fromRGB(245, 185, 75), Color3.fromRGB(255, 238, 180), "cupcake"),
	makeFood("torta_maca", "Torta de Maçã", "bakery_town", "legendary", 3, 230, 2.0, { "baked", "fruit", "sweet" }, Color3.fromRGB(228, 158, 72), Color3.fromRGB(225, 68, 52), "pie"),
	makeFood("bolo_coroado", "Bolo Real Coroado", "bakery_town", "mythic", 3, 670, 2.5, { "baked", "sweet" }, Color3.fromRGB(255, 215, 65), Color3.fromRGB(255, 92, 138), "cake"),

	-- 6) FEIRA NOTURNA NEON (Oriental)
	makeFood("onigiri_kawaii", "Onigiri Kawaii", "tokyo_night_market", "common", 1, 6, 0.8, { "seafood" }, Color3.fromRGB(250, 250, 252), Color3.fromRGB(38, 52, 42), "onigiri"),
	makeFood("gyoza_saltitante", "Gyoza Saltitante", "tokyo_night_market", "common", 1, 8, 0.9, { "hot", "fried" }, Color3.fromRGB(245, 206, 132), Color3.fromRGB(205, 132, 62), "pillow"),
	makeFood("takoyaki_quente", "Takoyaki Quente", "tokyo_night_market", "uncommon", 1, 16, 1.0, { "seafood", "hot" }, Color3.fromRGB(218, 145, 72), Color3.fromRGB(132, 65, 38), "berry"),
	makeFood("temaki_ninja", "Temaki Ninja", "tokyo_night_market", "rare", 2, 36, 1.2, { "seafood" }, Color3.fromRGB(38, 58, 45), Color3.fromRGB(255, 118, 82), "cone"),
	makeFood("sushi_salmao", "Sushi Salmão", "tokyo_night_market", "rare", 2, 52, 1.3, { "seafood" }, Color3.fromRGB(255, 118, 78), Color3.fromRGB(250, 250, 252), "sushi"),
	makeFood("ramen_fumegante", "Ramen Fumegante", "tokyo_night_market", "epic", 2, 98, 2.0, { "pasta", "hot", "seafood" }, Color3.fromRGB(225, 58, 52), Color3.fromRGB(255, 218, 110), "bowl"),
	makeFood("bento_supremo", "Bento Supremo", "tokyo_night_market", "legendary", 3, 255, 2.2, { "seafood", "hot" }, Color3.fromRGB(42, 42, 52), Color3.fromRGB(255, 122, 85), "layered_cube"),
	makeFood("void_ramen", "Void Ramen Neon", "tokyo_night_market", "mythic", 3, 720, 2.3, { "pasta", "seafood", "hot" }, Color3.fromRGB(138, 52, 255), Color3.fromRGB(0, 245, 255), "bowl"),

	-- 7) CIDADELA DOS QUEIJOS (Lácteo)
	makeFood("caixinha_leite", "Caixinha de Leite", "cheese_citadel", "common", 1, 5, 1.0, { "dairy" }, Color3.fromRGB(248, 250, 255), Color3.fromRGB(72, 155, 248), "carton"),
	makeFood("iogurte_pulo", "Iogurte Saltador", "cheese_citadel", "common", 1, 7, 0.9, { "dairy", "sweet" }, Color3.fromRGB(255, 168, 205), Color3.fromRGB(252, 250, 255), "cup"),
	makeFood("queijo_minas", "Queijo Minas", "cheese_citadel", "uncommon", 1, 14, 1.4, { "cheese", "dairy" }, Color3.fromRGB(255, 248, 215), Color3.fromRGB(245, 228, 165), "wheel"),
	makeFood("queijo_suico", "Queijo Suíço", "cheese_citadel", "rare", 2, 34, 1.5, { "cheese", "dairy" }, Color3.fromRGB(255, 215, 58), Color3.fromRGB(228, 172, 32), "wedge"),
	makeFood("fondue_borbulhante", "Fondue Borbulhante", "cheese_citadel", "rare", 2, 48, 1.9, { "cheese", "hot" }, Color3.fromRGB(255, 205, 65), Color3.fromRGB(195, 58, 48), "bowl"),
	makeFood("tabua_real", "Tábua de Frios Real", "cheese_citadel", "epic", 2, 92, 2.0, { "cheese", "aged" }, Color3.fromRGB(185, 128, 72), Color3.fromRGB(255, 215, 78), "layered_cube"),
	makeFood("gorgonzola_maturado", "Gorgonzola Maturado", "cheese_citadel", "legendary", 3, 245, 1.8, { "cheese", "aged" }, Color3.fromRGB(235, 238, 198), Color3.fromRGB(82, 148, 118), "wedge", true),
	makeFood("queijo_lunar", "Roda de Queijo Lunar", "cheese_citadel", "mythic", 3, 695, 2.8, { "cheese", "aged" }, Color3.fromRGB(255, 232, 92), Color3.fromRGB(155, 225, 255), "wheel", true),

	-- 8) VULCÃO DA BRASA (Churrasco)
	makeFood("salsicha_brasa", "Salsicha na Brasa", "bbq_volcano", "common", 1, 6, 0.9, { "grilled", "hot" }, Color3.fromRGB(205, 72, 52), Color3.fromRGB(255, 168, 65), "hotdog"),
	makeFood("espetinho", "Espetinho Supremo", "bbq_volcano", "common", 1, 8, 1.0, { "grilled", "hot" }, Color3.fromRGB(162, 78, 48), Color3.fromRGB(235, 195, 125), "skewer"),
	makeFood("coxinha_crocante", "Coxinha Crocante", "bbq_volcano", "uncommon", 1, 16, 1.0, { "fried", "hot" }, Color3.fromRGB(232, 162, 58), Color3.fromRGB(255, 208, 92), "cone"),
	makeFood("costelinha_bbq", "Costelinha BBQ", "bbq_volcano", "rare", 2, 36, 1.8, { "grilled", "hot", "spicy" }, Color3.fromRGB(152, 52, 36), Color3.fromRGB(245, 238, 220), "steak"),
	makeFood("picanha_suculenta", "Picanha Suculenta", "bbq_volcano", "rare", 2, 54, 2.0, { "grilled", "hot" }, Color3.fromRGB(172, 62, 48), Color3.fromRGB(248, 232, 195), "steak"),
	makeFood("pimenta_infernal", "Pimenta Infernal", "bbq_volcano", "epic", 2, 96, 0.9, { "spicy", "hot" }, Color3.fromRGB(255, 38, 28), Color3.fromRGB(255, 198, 42), "pepper"),
	makeFood("lagosta_grelhada", "Lagosta Grelhada", "bbq_volcano", "legendary", 3, 260, 2.2, { "grilled", "seafood", "hot" }, Color3.fromRGB(245, 68, 42), Color3.fromRGB(255, 215, 92), "steak"),
	makeFood("banquete_fenix", "Banquete da Fênix", "bbq_volcano", "mythic", 3, 740, 2.6, { "grilled", "spicy", "hot" }, Color3.fromRGB(255, 108, 28), Color3.fromRGB(255, 232, 68), "mythic_orb"),

	-- 9) MUNDO SECRETO: COZINHA CÓSMICA
	makeFood("estrela_doce", "Estrela Açucarada", "cosmic_kitchen", "rare", 1, 65, 1.0, { "sweet", "cosmic" }, Color3.fromRGB(255, 228, 82), Color3.fromRGB(165, 95, 255), "mythic_orb"),
	makeFood("nebulosa_burger", "Nebulosa Burguer", "cosmic_kitchen", "epic", 2, 160, 1.6, { "hot", "cosmic" }, Color3.fromRGB(128, 72, 255), Color3.fromRGB(0, 242, 255), "burger"),
	makeFood("cometa_pizza", "Cometa Pizza", "cosmic_kitchen", "legendary", 3, 380, 1.8, { "pasta", "cosmic" }, Color3.fromRGB(255, 85, 215), Color3.fromRGB(255, 225, 72), "pizza"),
	makeFood("banquete_celestial", "Banquete Celestial", "cosmic_kitchen", "mythic", 3, 1200, 2.5, { "cosmic" }, Color3.fromRGB(255, 255, 255), Color3.fromRGB(128, 215, 255), "mythic_orb"),
}

WorldCatalog.Foods = {} :: { [string]: CatalogFoodDef }
WorldCatalog.FoodsByWorld = {} :: { [string]: { CatalogFoodDef } }

for _, food in ipairs(FOODS_LIST) do
	WorldCatalog.Foods[food.id] = food
	if not WorldCatalog.FoodsByWorld[food.worldId] then
		WorldCatalog.FoodsByWorld[food.worldId] = {}
	end
	table.insert(WorldCatalog.FoodsByWorld[food.worldId], food)
end

-- =============================================================================
-- BALANCED GEAR SHOP (REBIRTH-GATED, STEAL-A-BRAINROT INSPIRED)
-- =============================================================================

export type GearDef = {
	id: string,
	name: string,
	icon: string,
	description: string,
	price: number,
	requiredRebirth: number,
	category: "slap" | "movement" | "defense" | "troll",
	cooldown: number,
	duration: number?,
	power: number,
}

WorldCatalog.Gears = {
	{
		id = "basic_slap",
		name = "Tapa Básico",
		icon = "🖐️",
		description = "Empurra rivais para longe (cooldown 4s).",
		price = 250,
		requiredRebirth = 0,
		category = "slap",
		cooldown = 4.0,
		power = 1.0,
	},
	{
		id = "speed_coil",
		name = "Mola de Velocidade",
		icon = "⚡",
		description = "+22% velocidade enquanto equipada (não estabiliza pilha ao segurar).",
		price = 600,
		requiredRebirth = 0,
		category = "movement",
		cooldown = 0,
		power = 1.22,
	},
	{
		id = "banana_trap",
		name = "Casca de Banana",
		icon = "🍌",
		description = "Joga armadilha escorregadia atrás de você na fuga!",
		price = 900,
		requiredRebirth = 0,
		category = "troll",
		cooldown = 10.0,
		duration = 12.0,
		power = 1.0,
	},
	{
		id = "cake_jetpack",
		name = "Jetpack de Bolo",
		icon = "🎈",
		description = "Voo curto de 2.5s para pular abismos! Gasta 2x mais com comidas Gigantes.",
		price = 4500,
		requiredRebirth = 1,
		category = "movement",
		cooldown = 18.0,
		duration = 2.5,
		power = 1.0,
	},
	{
		id = "thermal_box",
		name = "Caixa Térmica",
		icon = "🧊",
		description = "Protege sua pilha contra Derreter/Esfriar por 30s.",
		price = 6500,
		requiredRebirth = 1,
		category = "defense",
		cooldown = 25.0,
		duration = 30.0,
		power = 1.0,
	},
	{
		id = "golden_pan",
		name = "Frigideira Dourada",
		icon = "🍳",
		description = "Tapa reforçado com BONK! e knockback 1.4x.",
		price = 15000,
		requiredRebirth = 2,
		category = "slap",
		cooldown = 5.0,
		power = 1.4,
	},
	{
		id = "sausage_grapple",
		name = "Gancho de Salsicha",
		icon = "🧲",
		description = "Puxa você para plataformas (dá leve tranco na pilha).",
		price = 22000,
		requiredRebirth = 2,
		category = "movement",
		cooldown = 14.0,
		power = 1.0,
	},
	{
		id = "bubble_shield",
		name = "Escudo de Bolha",
		icon = "🛡️",
		description = "Bloqueia 1 tapa ou obstáculo por 3s na reta final do portal.",
		price = 48000,
		requiredRebirth = 3,
		category = "defense",
		cooldown = 22.0,
		duration = 3.0,
		power = 1.0,
	},
	{
		id = "boogie_horn",
		name = "Buzina Brainrot",
		icon = "🎺",
		description = "Faz rivais próximos dançarem por 2s!",
		price = 95000,
		requiredRebirth = 4,
		category = "troll",
		cooldown = 25.0,
		duration = 2.0,
		power = 1.0,
	},
	{
		id = "nuclear_slap",
		name = "Tapa Nuclear",
		icon = "☢️",
		description = "Knockback épico (1.75x) com explosão cartoonesca!",
		price = 280000,
		requiredRebirth = 5,
		category = "slap",
		cooldown = 6.0,
		power = 1.75,
	},
}

-- =============================================================================
-- REBIRTH TIERS (STEAL-A-BRAINROT STYLE)
-- =============================================================================

export type RebirthTierDef = {
	rebirth: number,
	cashRequired: number,
	requiredRarity: string,
	incomeMultiplier: number,
	baseFloors: number,
	pedestalSlots: number,
	startingCash: number,
	lockDurationSeconds: number,
	title: string,
}

WorldCatalog.RebirthTiers = {
	[0] = { rebirth = 0, cashRequired = 0, requiredRarity = "common", incomeMultiplier = 1.0, baseFloors = 1, pedestalSlots = 6, startingCash = 100, lockDurationSeconds = 60, title = "Barraquinha" },
	[1] = { rebirth = 1, cashRequired = 25000, requiredRarity = "epic", incomeMultiplier = 1.5, baseFloors = 1, pedestalSlots = 8, startingCash = 1500, lockDurationSeconds = 70, title = "Lanchonete" },
	[2] = { rebirth = 2, cashRequired = 150000, requiredRarity = "epic", incomeMultiplier = 2.0, baseFloors = 2, pedestalSlots = 12, startingCash = 8000, lockDurationSeconds = 80, title = "Restaurante 2 Andares" },
	[3] = { rebirth = 3, cashRequired = 750000, requiredRarity = "legendary", incomeMultiplier = 2.5, baseFloors = 2, pedestalSlots = 14, startingCash = 35000, lockDurationSeconds = 90, title = "Empório Gourmet" },
	[4] = { rebirth = 4, cashRequired = 3500000, requiredRarity = "legendary", incomeMultiplier = 3.0, baseFloors = 3, pedestalSlots = 18, startingCash = 150000, lockDurationSeconds = 100, title = "Torre Neon 3 Andares" },
	[5] = { rebirth = 5, cashRequired = 15000000, requiredRarity = "mythic", incomeMultiplier = 4.0, baseFloors = 3, pedestalSlots = 20, startingCash = 500000, lockDurationSeconds = 110, title = "Palácio Brainrot" },
	[6] = { rebirth = 6, cashRequired = 60000000, requiredRarity = "mythic", incomeMultiplier = 5.0, baseFloors = 4, pedestalSlots = 24, startingCash = 2000000, lockDurationSeconds = 120, title = "Arranha-Céu Mítico" },
}

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

function WorldCatalog.GetWorld(worldId: string): WorldDef?
	return WorldCatalog.Worlds[worldId]
end

function WorldCatalog.GetWeather(weatherId: string): WeatherDef?
	return WorldCatalog.Weathers[weatherId]
end

function WorldCatalog.GetRebirthConfig(rebirths: number): RebirthTierDef
	local clamped = math.clamp(math.floor(rebirths or 0), 0, 6)
	return WorldCatalog.RebirthTiers[clamped]
end

function WorldCatalog.EvaluateWeatherCondition(food: CatalogFoodDef, weatherId: string): string
	local weather = WorldCatalog.Weathers[weatherId]
	if not weather then
		return "fresh"
	end
	local tagSet: { [string]: boolean } = {}
	for _, t in ipairs(food.tags) do
		tagSet[t] = true
	end
	for _, pTag in ipairs(weather.positiveTags) do
		if tagSet[pTag] and weather.positiveCondition then
			return weather.positiveCondition
		end
	end
	for _, nTag in ipairs(weather.negativeTags) do
		if tagSet[nTag] and weather.negativeCondition then
			return weather.negativeCondition
		end
	end
	return "fresh"
end

function WorldCatalog.CalculateFoodIncome(
	foodId: string,
	sizeId: string?,
	conditionId: string?,
	mutationMultiplier: number?,
	rebirths: number?,
	publicFinalBonus: number?
): number
	local food = WorldCatalog.Foods[foodId]
	if not food then
		return 1
	end
	local size = WorldCatalog.Sizes[sizeId or "normal"] or WorldCatalog.Sizes.normal
	local cond = WorldCatalog.Conditions[conditionId or "fresh"] or WorldCatalog.Conditions.fresh
	local condMult = cond.incomeMultiplier
	if conditionId == "rotten" and food.rotBonus then
		condMult = WorldCatalog.Conditions.matured.incomeMultiplier
	end
	local rebirthCfg = WorldCatalog.GetRebirthConfig(rebirths or 0)
	local mutMult = mutationMultiplier or 1.0
	local bonusMult = 1.0 + (publicFinalBonus or 0)
	return math.max(1, math.floor(food.baseIncomePerSec * size.incomeMultiplier * condMult * mutMult * rebirthCfg.incomeMultiplier * bonusMult + 0.5))
end

return WorldCatalog
