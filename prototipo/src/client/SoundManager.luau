--!strict
-- SoundManager (Client): Plays long pleasant cartoon BGM (112s-207s APM tracks, ZERO 4s loops!),
-- server-triggered 2D/3D SFX, and supports instant HUD Mute/Unmute + Settings volume sliders!

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SoundCatalog = require(ReplicatedStorage.shared.Config.SoundCatalog)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)

local SoundManager = {}

local sfxFolder: Folder? = nil
local activeMusic: Sound? = nil
local activeMusicTween: Tween? = nil
local currentTrackKey: string? = nil
local masterVolume = 1.0
local musicVolume = 1.0
local sfxVolume = 1.0
local isMuted = false
local initialized = false

local function effectiveMaster(): number
	return if isMuted then 0 else masterVolume
end

local function ensureFolder(): Folder
	if sfxFolder and sfxFolder.Parent then
		return sfxFolder
	end
	local f = SoundService:FindFirstChild("DDTF_Sounds")
	if f and f:IsA("Folder") then
		sfxFolder = f
		return f
	end
	local created = Instance.new("Folder")
	created.Name = "DDTF_Sounds"
	created.Parent = SoundService
	sfxFolder = created
	return created
end

function SoundManager.PlaySFX(sfxName: string, pitchOverride: number?)
	if isMuted then return end
	local def = SoundCatalog.SFX[sfxName]
	if not def then return end

	local sound = Instance.new("Sound")
	sound.Name = "SFX_" .. sfxName
	sound.SoundId = def.id
	sound.Volume = def.volume * sfxVolume * effectiveMaster()
	sound.PlaybackSpeed = pitchOverride or def.pitch or 1.0
	sound.Parent = ensureFolder()
	sound:Play()
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	task.delay(8, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

function SoundManager.PlayMusic(trackKey: string)
	if currentTrackKey == trackKey and activeMusic and activeMusic.IsPlaying then
		return
	end
	local def = SoundCatalog.Music[trackKey]
	if not def then return end

	currentTrackKey = trackKey

	if activeMusic then
		local old = activeMusic
		TweenService:Create(old, TweenInfo.new(0.6), { Volume = 0 }):Play()
		task.delay(0.65, function()
			if old.Parent then
				old:Stop()
				old:Destroy()
			end
		end)
	end

	local bgm = Instance.new("Sound")
	bgm.Name = "BGM_" .. trackKey
	bgm.SoundId = def.id
	bgm.Looped = true
	bgm.Volume = 0
	bgm.PlaybackSpeed = def.pitch or 1.0
	bgm.Parent = ensureFolder()
	bgm:Play()

	local targetVol = def.volume * musicVolume * effectiveMaster()
	if activeMusicTween then activeMusicTween:Cancel() end
	activeMusicTween = TweenService:Create(bgm, TweenInfo.new(0.8), { Volume = targetVol })
	if activeMusicTween then activeMusicTween:Play() end
	activeMusic = bgm
end

local function refreshMusicVolume()
	if activeMusicTween then
		activeMusicTween:Cancel()
		activeMusicTween = nil
	end
	if activeMusic and currentTrackKey then
		local def = SoundCatalog.Music[currentTrackKey]
		if def then
			activeMusic.Volume = def.volume * musicVolume * effectiveMaster()
		end
	end
end

function SoundManager.SetVolumes(master: number?, music: number?, sfx: number?)
	if master ~= nil then masterVolume = math.clamp(master, 0, 1) end
	if music ~= nil then musicVolume = math.clamp(music, 0, 1) end
	if sfx ~= nil then sfxVolume = math.clamp(sfx, 0, 1) end
	refreshMusicVolume()
end

function SoundManager.SetMuted(muted: boolean)
	isMuted = muted
	refreshMusicVolume()
end

function SoundManager.IsMuted(): boolean
	return isMuted
end

function SoundManager.ToggleMute(): boolean
	SoundManager.SetMuted(not isMuted)
	return isMuted
end

function SoundManager.Initialize()
	if initialized then return end
	initialized = true

	ensureFolder()

	RemoteGateway.OnClientEvent("PlaySound", function(payload: any)
		if type(payload) == "string" then
			SoundManager.PlaySFX(payload)
		elseif type(payload) == "table" and payload.name then
			SoundManager.PlaySFX(tostring(payload.name), payload.pitch)
		end
	end)

	RemoteGateway.OnClientEvent("PlayMusic", function(trackKey: string)
		SoundManager.PlayMusic(trackKey)
	end)

	SoundManager.PlayMusic("Hub")
	print("[SoundManager] Initialized long pleasant BGM (207s), SFX & Mute controller")
end

return SoundManager
