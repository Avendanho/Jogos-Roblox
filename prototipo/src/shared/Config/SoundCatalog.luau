--!strict
-- SoundCatalog: Curated, verified free Roblox Creator Store Audio IDs (APMOfficial long 112s-207s tracks!)
-- for pleasant Cartoon BGM (ZERO short 4-5s loops!) and expressive Brainrot gameplay SFX.

local SoundCatalog = {}

export type SoundDef = {
	id: string,
	volume: number,
	pitch: number?,
	looped: boolean?,
}

SoundCatalog.Music = {
	-- All verified APMOfficial long tracks (112s to 207s — pleasant, cozy & zero repetitive short loops!)
	Hub = { id = "rbxassetid://9043824232", volume = 0.24, pitch = 1.0, looped = true }, -- Happy Island (207s, City Breeze Jazz)
	WorldUpbeat = { id = "rbxassetid://1842285773", volume = 0.24, pitch = 1.0, looped = true }, -- The Cactus Kid (133s, Happy Easy Listening)
	WorldChaos = { id = "rbxassetid://9045803411", volume = 0.25, pitch = 1.0, looped = true }, -- High Five Happy (112s, Swinging Brass & Beats)
	Winter = { id = "rbxassetid://9046757549", volume = 0.24, pitch = 1.0, looped = true }, -- Winter Bells (APM Winter)
}

SoundCatalog.SFX = {
	Pickup = { id = "rbxassetid://7381723941", volume = 0.65, pitch = 1.1 },
	RarePickup = { id = "rbxassetid://100288208393628", volume = 0.75, pitch = 1.0 },
	DropBoing = { id = "rbxassetid://121636841921703", volume = 0.7, pitch = 1.05 },
	FoodPanic = { id = "rbxassetid://125984645781295", volume = 0.65, pitch = 1.15 },
	SlapHit = { id = "rbxassetid://80103657054047", volume = 0.8, pitch = 1.05 },
	GoldenBonk = { id = "rbxassetid://95289657947366", volume = 0.85, pitch = 1.0 },
	ShieldBlock = { id = "rbxassetid://82764048537040", volume = 0.75, pitch = 1.1 },
	CashCollect = { id = "rbxassetid://119490509522422", volume = 0.7, pitch = 1.0 },
	CashAlt = { id = "rbxassetid://129883472803535", volume = 0.65, pitch = 1.05 },
	OvenChime = { id = "rbxassetid://82537155566266", volume = 0.65, pitch = 1.0 },
	LevelUp = { id = "rbxassetid://120374265837254", volume = 0.75, pitch = 1.0 },
	RebirthFanfare = { id = "rbxassetid://1847254868", volume = 0.75, pitch = 1.0 },
	PortalExtract = { id = "rbxassetid://1847237532", volume = 0.7, pitch = 1.0 },
	BaseLock = { id = "rbxassetid://1271364974", volume = 0.7, pitch = 1.15 },
	JumpBoost = { id = "rbxassetid://120226932949854", volume = 0.65, pitch = 1.0 },
	ButtonClick = { id = "rbxassetid://86850632846358", volume = 0.42, pitch = 1.18 },
}

return SoundCatalog
