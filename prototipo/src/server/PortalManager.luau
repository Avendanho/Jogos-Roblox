--!strict
-- PortalManager: Server-authoritative rotating Vertical World Portal,
-- Dynamic Weather roller, 3D Portal Marquee updater, Animated Portal Transformation trigger,
-- and Public-Server Final Extraction Bonus.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldCatalog = require(ReplicatedStorage.shared.Config.WorldCatalog)
local RemoteGateway = require(script.Parent.RemoteGateway)
local HubBuilder = require(script.Parent.HubBuilder)

local PortalManager = {}

export type PortalState = {
	activeWorldId: string,
	nextWorldId: string,
	activeWeatherId: string,
	cycleIndex: number,
	totalDuration: number,
	timeRemaining: number,
	isFinalWindow: boolean,
	publicBonusActive: boolean,
	publicBonusMultiplier: number,
}

local rotationIndex = 1
local activeWorldId = WorldCatalog.Portal.RotationOrder[1]
local nextWorldId = WorldCatalog.Portal.RotationOrder[2]
local activeWeatherId = "heatwave"
local totalDuration = WorldCatalog.Portal.DurationSeconds
local timeRemaining = totalDuration
local isRunning = false
local playersInPortalWorld: { [number]: boolean } = {}

-- =============================================================================
-- HELPERS
-- =============================================================================

local function rollWeightedWeather(): string
	local totalWeight = 0
	for _, w in pairs(WorldCatalog.Weathers) do
		totalWeight += w.weight
	end
	local roll = math.random() * totalWeight
	local acc = 0
	for id, w in pairs(WorldCatalog.Weathers) do
		acc += w.weight
		if roll <= acc then
			return id
		end
	end
	return "heatwave"
end

function PortalManager.IsPublicServer(): boolean
	if game.PrivateServerId ~= "" then
		return false
	end
	if WorldCatalog.Portal.FinalBonusPublicServerOnly then
		return #Players:GetPlayers() >= WorldCatalog.Portal.FinalBonusMinPublicPlayers
	end
	return true
end

function PortalManager.GetFinalBonusMultiplier(): number
	local windowSecs = totalDuration * WorldCatalog.Portal.FinalBonusWindowRatio
	if timeRemaining > windowSecs or timeRemaining <= 0 then
		return 0
	end
	if WorldCatalog.Portal.FinalBonusPublicServerOnly and not PortalManager.IsPublicServer() then
		return 0
	end
	local urgency = 1 - (timeRemaining / math.max(1, windowSecs))
	return math.clamp(0.10 + urgency * (WorldCatalog.Portal.MaxFinalBonusMultiplier - 0.10), 0, WorldCatalog.Portal.MaxFinalBonusMultiplier)
end

function PortalManager.GetState(): PortalState
	local windowSecs = totalDuration * WorldCatalog.Portal.FinalBonusWindowRatio
	local inFinal = timeRemaining <= windowSecs and timeRemaining > 0
	local bonusMult = PortalManager.GetFinalBonusMultiplier()
	return {
		activeWorldId = activeWorldId,
		nextWorldId = nextWorldId,
		activeWeatherId = activeWeatherId,
		cycleIndex = rotationIndex,
		totalDuration = totalDuration,
		timeRemaining = math.max(0, math.floor(timeRemaining)),
		isFinalWindow = inFinal,
		publicBonusActive = inFinal and bonusMult > 0,
		publicBonusMultiplier = bonusMult,
	}
end

-- =============================================================================
-- 3D PORTAL VISUAL UPDATES & TRANSFORMATION BROADCAST
-- =============================================================================

local function formatTimer(secs: number): string
	local s = math.max(0, math.floor(secs))
	local m = math.floor(s / 60)
	local r = s % 60
	return string.format("%02d:%02d", m, r)
end

local function broadcastPortalTransform(oldWorldId: string, newWorldId: string)
	local newWorld = WorldCatalog.GetWorld(newWorldId)
	if not newWorld then return end
	RemoteGateway.FireAllClients("PortalTransforming", {
		oldWorldId = oldWorldId,
		newWorldId = newWorldId,
		worldName = newWorld.name,
		worldIcon = newWorld.icon,
		portalColor = newWorld.portalColor,
	})
end

function PortalManager.UpdatePortalVisuals(animateMorph: boolean?)
	local hub = workspace:FindFirstChild("DDTF_Hub")
	if not hub then return end
	local portal = hub:FindFirstChild("CentralPortal")
	if not portal then return end

	local world = WorldCatalog.GetWorld(activeWorldId)
	local nextWorld = WorldCatalog.GetWorld(nextWorldId)
	local weather = WorldCatalog.GetWeather(activeWeatherId)
	if not world or not weather then return end

	local state = PortalManager.GetState()
	local activeColor = if state.isFinalWindow then Color3.fromRGB(239, 68, 68) else world.portalColor

	HubBuilder.SetActivePortalWorld(activeWorldId, animateMorph == true)

	local function applyPanelAndGlow()
		if not portal.Parent then return end
		local lightColor = if state.isFinalWindow
			then Color3.fromRGB(239, 68, 68)
			elseif activeWorldId == "ice_cream_kingdom" then Color3.fromRGB(92, 234, 255)
			else world.portalColor
		local vortex = portal:FindFirstChild("PortalVortex")
		if vortex and vortex:IsA("BasePart") then
			vortex.Color = lightColor
			local light = vortex:FindFirstChild("VortexLight")
			if light and light:IsA("PointLight") then
				light.Color = lightColor
			end
		end

		local pad = portal:FindFirstChild("PortalEntryPad")
		if pad and pad:IsA("BasePart") then
			pad.Color = lightColor
		end

		local marquee = portal:FindFirstChild("PortalMarquee")
		if marquee then
			local titleStr = string.format("%s %s", world.icon, string.upper(world.name))
			local subStr: string
			if state.isFinalWindow then
				if state.publicBonusActive then
					subStr = string.format("⚠️ EXTRAIA AGORA! +%d%% BÔNUS PÚBLICO!", math.floor(state.publicBonusMultiplier * 100 + 0.5))
				else
					subStr = string.format("⚠️ FECHANDO • Próx: %s %s", nextWorld and nextWorld.icon or "", nextWorld and nextWorld.shortName or "?")
				end
			else
				subStr = string.format("Próx: %s %s", nextWorld and nextWorld.icon or "", nextWorld and nextWorld.shortName or "?")
			end

			for _, faceName in ipairs({ "Sign_Front", "Sign_Back" }) do
				local gui = marquee:FindFirstChild(faceName)
				if gui then
					local titleLbl = gui:FindFirstChild("Title", true)
					local subLbl = gui:FindFirstChild("Subtitle", true)
					if titleLbl and titleLbl:IsA("TextLabel") then
						titleLbl.Text = titleStr
					end
					if subLbl and subLbl:IsA("TextLabel") then
						subLbl.Text = subStr
						subLbl.TextColor3 = if state.isFinalWindow then Color3.fromRGB(255, 110, 110) else Color3.fromRGB(255, 224, 110)
					end
				end
			end
		end
	end

	if animateMorph == true and RunService:IsRunning() then
		-- Sync glow & marquee swap cleanly with peak shockwave flash (t = 0.48s)!
		task.delay(0.48, applyPanelAndGlow)
	else
		applyPanelAndGlow()
	end
end

-- =============================================================================
-- ROTATION & TELEPORTATION
-- =============================================================================

function PortalManager.ReturnAllPlayersToHub()
	for userId in pairs(playersInPortalWorld) do
		local player = Players:GetPlayerByUserId(userId)
		if player and player.Character then
			local hrp = player.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				hrp.CFrame = CFrame.new(math.random(-8, 8), 4, 48)
			end
			player:SetAttribute("InPortalWorld", "")
		end
		playersInPortalWorld[userId] = nil
	end
end

function PortalManager.RotateWorld(forcedWorldId: string?)
	PortalManager.ReturnAllPlayersToHub()

	local oldWorldId = activeWorldId
	local order = WorldCatalog.Portal.RotationOrder
	if forcedWorldId and WorldCatalog.Worlds[forcedWorldId] then
		activeWorldId = forcedWorldId
	else
		activeWorldId = nextWorldId
		rotationIndex = (rotationIndex % #order) + 1
	end

	local nextIdx = (rotationIndex % #order) + 1
	if math.random() < WorldCatalog.Portal.SecretWorldChance then
		nextWorldId = WorldCatalog.Portal.SecretWorldId
	else
		nextWorldId = order[nextIdx]
	end

	activeWeatherId = rollWeightedWeather()
	totalDuration = WorldCatalog.Portal.DurationSeconds
	timeRemaining = totalDuration

	broadcastPortalTransform(oldWorldId, activeWorldId)
	PortalManager.UpdatePortalVisuals(true)
	RemoteGateway.FireAllClients("PortalStateUpdated", PortalManager.GetState())
	print(string.format("[PortalManager] Portal rotated -> %s (%s) | Next: %s", activeWorldId, activeWeatherId, nextWorldId))
end

function PortalManager.ForceSwitchWorld(worldId: string, weatherId: string?)
	-- If called from an external Studio Command VM while live ServerMain holds the running loop, proxy cleanly via BindableFunction!
	if not isRunning then
		local bridge = game:GetService("ServerStorage"):FindFirstChild("DDTF_ForceSwitchPortal")
		if bridge and bridge:IsA("BindableFunction") then
			bridge:Invoke(worldId, weatherId)
			return
		end
	end
	local oldWorldId = activeWorldId
	local worldChanged = false
	if WorldCatalog.GetWorld(worldId) then
		worldChanged = (worldId ~= activeWorldId)
		activeWorldId = worldId
	end
	if weatherId and WorldCatalog.GetWeather(weatherId) then
		activeWeatherId = weatherId
	end
	timeRemaining = totalDuration
	if worldChanged then
		broadcastPortalTransform(oldWorldId, activeWorldId)
	end
	PortalManager.UpdatePortalVisuals(worldChanged)
	RemoteGateway.FireAllClients("PortalStateUpdated", PortalManager.GetState())
end

function PortalManager.Initialize()
	if isRunning then return end
	isRunning = true

	-- Expose live cross-VM bridge so Command Bar / live tests trigger the exact active portal loop & animation!
	local ss = game:GetService("ServerStorage")
	local existingBridge = ss:FindFirstChild("DDTF_ForceSwitchPortal")
	if existingBridge then existingBridge:Destroy() end
	local bridge = Instance.new("BindableFunction")
	bridge.Name = "DDTF_ForceSwitchPortal"
	bridge.OnInvoke = function(worldId: string, weatherId: string?)
		PortalManager.ForceSwitchWorld(worldId, weatherId)
		return PortalManager.GetState()
	end
	bridge.Parent = ss

	RemoteGateway.RegisterEvent("PortalStateUpdated")
	RemoteGateway.RegisterEvent("PortalTransforming")
	RemoteGateway.RegisterFunction("GetPortalState")
	RemoteGateway.OnServerInvoke("GetPortalState", function()
		return PortalManager.GetState()
	end)

	activeWeatherId = rollWeightedWeather()
	PortalManager.UpdatePortalVisuals(false)

	local hub = workspace:FindFirstChild("DDTF_Hub")
	local entryPad = hub and hub:FindFirstChild("PortalEntryPad", true)
	local prompt = entryPad and entryPad:FindFirstChild("EnterPortalPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Triggered:Connect(function(player: Player)
			local world = WorldCatalog.GetWorld(activeWorldId)
			if not world then return end
			RemoteGateway.FireClient("ShowToast", player, {
				message = string.format("%s %s (%s) — Mundos de Extração chegando na Etapa 3!", world.icon, world.name, WorldCatalog.Weathers[activeWeatherId].name),
				type = "info",
			})
		end)
	end

	Players.PlayerAdded:Connect(function(player)
		task.delay(1, function()
			if player.Parent then
				RemoteGateway.FireClient("PortalStateUpdated", player, PortalManager.GetState())
			end
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		playersInPortalWorld[player.UserId] = nil
	end)

	if RunService:IsRunning() then
		task.spawn(function()
			while isRunning do
				task.wait(1)
				timeRemaining -= 1
				if timeRemaining <= 0 then
					PortalManager.RotateWorld()
				else
					PortalManager.UpdatePortalVisuals(false)
					RemoteGateway.FireAllClients("PortalStateUpdated", PortalManager.GetState())
				end
			end
		end)
	end

	print("[PortalManager] Initialized -> Active:", activeWorldId, "| Weather:", activeWeatherId)
end

return PortalManager
