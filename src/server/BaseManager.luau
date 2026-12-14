--!strict
-- BaseManager: Assigns Patisserie Glasshouse Boutique Base Plots to players, manages:
--   * Owner-Exempt Laser Security Gate via PhysicsService CollisionGroups (Owner passes freely; rivals blocked!)
--   * Full Anti-Jump Enclosure + Server-Authoritative Anti-Intruder Ejection Sweep (0.25s)
--   * Magical Free-Roaming Brainrot Food Sanctuary (foods walk/hop happily inside the Glass Boutique,
--     auto-miniaturizing Giant/Colossal foods with a magical aura so nothing EVER clips!)
--   * Multi-Floor Rebirth Expansions & Auto-Collect Cash Register!

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldCatalog = require(ReplicatedStorage.shared.Config.WorldCatalog)
local ProfileStoreCore = require(script.Parent.ProfileStoreCore)
local RemoteGateway = require(script.Parent.RemoteGateway)

local BaseManager = {}

export type PlotRuntime = {
	plotIndex: number,
	model: Model,
	ownerUserId: number?,
	isLocked: boolean,
	lockExpiresAt: number,
	lockCooldownUntil: number,
	accumulatedCash: number,
	incomePerSec: number,
	ownerConnections: { RBXScriptConnection },
}

local plotsByIndex: { [number]: PlotRuntime } = {}
local playerToPlotIndex: { [number]: number } = {}
local initialized = false

-- =============================================================================
-- COLLISION GROUPS (OWNER WALKS FREELY THROUGH OWN LOCKED LASER GATE!)
-- =============================================================================

local function setupCollisionGroups()
	for i = 1, WorldCatalog.Base.PlotCount do
		local ownerGrp = "BaseOwner_" .. tostring(i)
		local barrierGrp = "BaseBarrier_" .. tostring(i)
		pcall(function() PhysicsService:RegisterCollisionGroup(ownerGrp) end)
		pcall(function() PhysicsService:RegisterCollisionGroup(barrierGrp) end)
	end
	for i = 1, WorldCatalog.Base.PlotCount do
		pcall(function()
			PhysicsService:CollisionGroupSetCollidable("BaseBarrier_" .. tostring(i), "BaseOwner_" .. tostring(i), false)
		end)
	end
end

local function setCharacterCollisionGroup(character: Model, groupName: string)
	for _, desc in ipairs(character:GetDescendants()) do
		if desc:IsA("BasePart") then
			pcall(function() desc.CollisionGroup = groupName end)
		end
	end
end

-- =============================================================================
-- MAGICAL FREE-ROAMING BRAINROT FOOD SANCTUARY SPAWNER!
-- =============================================================================

type RoamingMascotSpec = {
	name: string,
	kitName: string,
	fallbackColor: Color3,
	income: number,
	sizeTag: string?, -- e.g. "✨ GIGANTE (Miniatura) 6x"
	targetHeight: number,
}

local STARTER_MASCOTS: { RoamingMascotSpec } = {
	{ name = "Búrguer Saltitante", kitName = "roaming_burger", fallbackColor = Color3.fromRGB(238, 146, 62), income = 1, sizeTag = nil, targetHeight = 2.0 },
	{ name = "Cupcake Sorridente", kitName = "roaming_cupcake", fallbackColor = Color3.fromRGB(255, 138, 192), income = 2, sizeTag = nil, targetHeight = 2.5 },
	{ name = "Sorvetão Mágico", kitName = "roaming_ice_cream", fallbackColor = Color3.fromRGB(132, 232, 255), income = 5, sizeTag = "✨ GIGANTE (Miniatura) 6x", targetHeight = 3.4 },
}

local function buildRoamingBrainrotFood(spec: RoamingMascotSpec, index: number, parent: Instance, centerCF: CFrame)
	local s = math.clamp(spec.targetHeight / 2.2, 0.85, 1.55)
	local startAngle = (index - 1) * ((math.pi * 2) / 3) + 0.35
	local startCF = centerCF * CFrame.new(math.cos(startAngle) * 6.4, 1.55 * s, math.sin(startAngle) * 6.4)

	local m = Instance.new("Model")
	m.Name = "RoamingFood_" .. tostring(index)
	m:SetAttribute("HabitatIndex", index)
	m:SetAttribute("SanctuaryScale", s)
	m:SetAttribute("IncomePerSec", spec.income)
	m.Parent = parent

	-- Prefer REAL 3D stylized low-poly Kenney/KayKit food mesh from ServerStorage.DDTF_KitchenKit!
	local kitFolder = game:GetService("ServerStorage"):FindFirstChild("DDTF_KitchenKit")
	local tmpl = kitFolder and kitFolder:FindFirstChild(spec.kitName)
	local body: BasePart
	local halfH = 1.0 * s
	local frontZ = -1.05 * s

	if tmpl and tmpl:IsA("Model") then
		local srcMesh = tmpl:FindFirstChildWhichIsA("BasePart", true)
		if srcMesh then
			local cloned = srcMesh:Clone()
			cloned.Name = "Body"
			local scaleFactor = spec.targetHeight / math.max(0.5, cloned.Size.Y)
			cloned.Size = cloned.Size * scaleFactor
			cloned.Anchored = true
			cloned.CanCollide = false
			cloned.CastShadow = true
			cloned.Material = Enum.Material.SmoothPlastic
			cloned.CFrame = startCF
			cloned.Parent = m
			body = cloned
			halfH = cloned.Size.Y * 0.5
			frontZ = -(cloned.Size.Z * 0.5) - 0.08
		end
	end

	if not body then
		local fallback = Instance.new("Part")
		fallback.Name = "Body"
		fallback.Anchored = true
		fallback.CanCollide = false
		fallback.CastShadow = true
		fallback.Material = Enum.Material.SmoothPlastic
		fallback.Color = spec.fallbackColor
		fallback.Shape = Enum.PartType.Ball
		fallback.Size = Vector3.new(2.1 * s, 2.1 * s, 2.1 * s)
		fallback.CFrame = startCF
		fallback.Parent = m
		body = fallback
		halfH = 1.05 * s
		frontZ = -1.05 * s
	end

	m.PrimaryPart = body
	m:SetAttribute("HalfHeight", halfH)

	-- Expressive Brainrot Cartoon Eyes (white sclera + glossy black pupils!)
	for _, sx in ipairs({ -1, 1 }) do
		local eye = Instance.new("Part")
		eye.Name = if sx < 0 then "EyeL" else "EyeR"
		eye.Anchored = true
		eye.CanCollide = false
		eye.CastShadow = false
		eye.Material = Enum.Material.SmoothPlastic
		eye.Color = Color3.new(1, 1, 1)
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.46 * s, 0.52 * s, 0.28 * s)
		local off = Vector3.new(sx * 0.42 * s, 0.14 * halfH, frontZ)
		eye.CFrame = startCF * CFrame.new(off)
		eye:SetAttribute("LocalOffset", off)
		eye.Parent = m

		local pupil = Instance.new("Part")
		pupil.Name = if sx < 0 then "PupilL" else "PupilR"
		pupil.Anchored = true
		pupil.CanCollide = false
		pupil.CastShadow = false
		pupil.Material = Enum.Material.SmoothPlastic
		pupil.Color = Color3.fromRGB(16, 14, 24)
		pupil.Shape = Enum.PartType.Ball
		pupil.Size = Vector3.new(0.24 * s, 0.28 * s, 0.22 * s)
		local pOff = Vector3.new(sx * 0.42 * s, 0.14 * halfH, frontZ - 0.12 * s)
		pupil.CFrame = startCF * CFrame.new(pOff)
		pupil:SetAttribute("LocalOffset", pOff)
		pupil.Parent = m
	end

	-- Cute Little Bouncing Cartoon Legs (swung alternately while waddling!)
	for _, sx in ipairs({ -1, 1 }) do
		local leg = Instance.new("Part")
		leg.Name = if sx < 0 then "LegL" else "LegR"
		leg.Anchored = true
		leg.CanCollide = false
		leg.CastShadow = false
		leg.Material = Enum.Material.SmoothPlastic
		leg.Color = Color3.fromRGB(36, 32, 46)
		leg.Size = Vector3.new(0.30 * s, 0.85 * s, 0.30 * s)
		local lOff = Vector3.new(sx * 0.48 * s, -(halfH + 0.32 * s), 0)
		leg.CFrame = startCF * CFrame.new(lOff)
		leg:SetAttribute("LocalOffset", lOff)
		leg.Parent = m
	end

	-- SELECTIVE BLACK CARTOON OUTLINE ON COLLECTIBLE BRAINROT FOODS (Per AGENTS.md!)
	local hl = Instance.new("Highlight")
	hl.Name = "CartoonOutline"
	hl.FillTransparency = 1
	hl.OutlineColor = Color3.fromRGB(16, 14, 22)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = m

	-- Magical Sparkle Aura for Giant/Colossal miniaturized showcase foods!
	if spec.sizeTag then
		local sp = Instance.new("ParticleEmitter")
		sp.Name = "MagicSizeAura"
		sp.Rate = 7
		sp.Speed = NumberRange.new(1.2, 2.8)
		sp.Lifetime = NumberRange.new(0.8, 1.4)
		sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(1, 0) })
		sp.Color = ColorSequence.new(Color3.fromRGB(255, 224, 96), Color3.fromRGB(186, 114, 255))
		sp.LightEmission = 1
		sp.Parent = body
	end

	-- Compact dark rounded pill tag overhead (crisp legibility, MaxDistance=32, zero overlapping clutter!)
	local bb = Instance.new("BillboardGui")
	bb.Name = "FoodTag"
	bb.Size = UDim2.fromScale(4.2, if spec.sizeTag then 1.45 else 0.95)
	bb.StudsOffset = Vector3.new(0, halfH + 1.05, 0)
	bb.MaxDistance = 40
	bb.AlwaysOnTop = false
	bb.Adornee = body
	bb.Parent = body

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromRGB(26, 20, 42)
	pill.BackgroundTransparency = 0.22
	pill.BorderSizePixel = 0
	pill.Parent = bb
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(0.32, 0)
	pc.Parent = pill
	local ps = Instance.new("UIStroke")
	ps.Color = if spec.sizeTag then Color3.fromRGB(255, 212, 68) else Color3.fromRGB(110, 232, 162)
	ps.Thickness = 2
	ps.Parent = pill

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.92, if spec.sizeTag then 0.54 else 0.84)
	lbl.Position = UDim2.fromScale(0.04, 0.06)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = string.format("%s • +$%d/s", spec.name, spec.income)
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeColor3 = Color3.fromRGB(14, 10, 24)
	lbl.TextStrokeTransparency = 0.15
	lbl.TextScaled = true
	lbl.Parent = pill

	if spec.sizeTag then
		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.fromScale(0.92, 0.36)
		badge.Position = UDim2.fromScale(0.04, 0.58)
		badge.BackgroundTransparency = 1
		badge.Font = Enum.Font.FredokaOne
		badge.Text = spec.sizeTag
		badge.TextColor3 = Color3.fromRGB(255, 224, 86)
		badge.TextStrokeColor3 = Color3.fromRGB(14, 10, 24)
		badge.TextStrokeTransparency = 0.2
		badge.TextScaled = true
		badge.Parent = pill
	end
end

function BaseManager.SyncRoamingFoods(plot: PlotRuntime, owner: Player?)
	local roamingFolder = plot.model:FindFirstChild("RoamingFoods")
	if not roamingFolder or not roamingFolder:IsA("Folder") then return end
	roamingFolder:ClearAllChildren()
	if not owner then return end

	local sanctuary = plot.model:FindFirstChild("MagicalFoodSanctuary")
	local baseFloor = plot.model:FindFirstChild("BaseFloor")
	local centerCF = if sanctuary and sanctuary:IsA("BasePart")
		then CFrame.new(sanctuary.Position) * (if baseFloor and baseFloor:IsA("BasePart") then baseFloor.CFrame.Rotation else CFrame.identity)
		elseif baseFloor and baseFloor:IsA("BasePart") then baseFloor.CFrame * CFrame.new(0, 0.4, 0)
		else CFrame.new(0, 1, 0)

	local totalIncome = 0
	for idx, spec in ipairs(STARTER_MASCOTS) do
		buildRoamingBrainrotFood(spec, idx, roamingFolder, centerCF)
		totalIncome += spec.income
	end
	plot.incomePerSec = math.max(2, totalIncome)
end

-- =============================================================================
-- PLOT VISUALS & OWNER-EXEMPT LASER GATE
-- =============================================================================

local function updatePlotSign(plot: PlotRuntime, ownerName: string?, rebirths: number)
	local sign = plot.model:FindFirstChild("OwnerSign")
	if not sign then return end

	local titleStr: string
	local subStr: string
	if ownerName then
		local lockTag = if plot.isLocked then " 🔒 TRANCADA" else ""
		titleStr = string.format("BOUTIQUE DE %s%s", string.upper(ownerName), lockTag)
		subStr = string.format("$%d/s • Rebirth %d • Caixa: $%d", math.floor(plot.incomePerSec), rebirths, math.floor(plot.accumulatedCash))
	else
		titleStr = string.format("BOUTIQUE #%d LIVRE", plot.plotIndex)
		subStr = "Sua confeitaria mágica!"
	end

	for _, faceName in ipairs({ "Sign_Front", "Sign_Back" }) do
		local gui = sign:FindFirstChild(faceName)
		if gui then
			local t = gui:FindFirstChild("Title", true)
			local s = gui:FindFirstChild("Subtitle", true)
			if t and t:IsA("TextLabel") then t.Text = titleStr end
			if s and s:IsA("TextLabel") then s.Text = subStr end
		end
	end
end

local function setLaserGateVisual(plot: PlotRuntime, locked: boolean)
	local barrierGroup = "BaseBarrier_" .. tostring(plot.plotIndex)
	local laserFolder = plot.model:FindFirstChild("LaserGate")
	if laserFolder then
		for _, child in ipairs(laserFolder:GetChildren()) do
			if child:IsA("BasePart") then
				if child.Name == "BarrierWall" then
					child.Transparency = if locked then 0.88 else 1
					child.CanCollide = locked
					pcall(function() child.CollisionGroup = barrierGroup end)
				else
					child.Transparency = if locked then 0.10 else 1
				end
			end
		end
	end

	local skylight = plot.model:FindFirstChild("BaseSkylightSeal")
	if skylight and skylight:IsA("BasePart") then
		pcall(function() skylight.CollisionGroup = barrierGroup end)
	end

	plot.model:SetAttribute("IsLocked", locked)

	local lockBtn = plot.model:FindFirstChild("LockButton")
	if lockBtn and lockBtn:IsA("BasePart") then
		lockBtn.Color = if locked then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(239, 68, 68)
		local prompt = lockBtn:FindFirstChild("LockBasePrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			if locked then
				local rem = math.max(0, math.ceil(plot.lockExpiresAt - os.clock()))
				prompt.ActionText = string.format("Trancada (%ds)", rem)
			else
				prompt.ActionText = "Trancar Boutique"
			end
		end
	end
end

-- Server-authoritative Anti-Intruder Sweep: immediately ejects ANY non-owner found inside a locked boutique!
local function ejectIntruders(plot: PlotRuntime)
	if not plot.isLocked or not plot.ownerUserId then return end
	local baseFloor = plot.model:FindFirstChild("BaseFloor")
	if not baseFloor or not baseFloor:IsA("BasePart") then return end

	local ownerProfile = ProfileStoreCore.GetProfile(plot.ownerUserId)
	local floors = if ownerProfile then WorldCatalog.GetRebirthConfig(ownerProfile.rebirths).baseFloors else 1
	local maxY = floors * 13 + 3

	for _, other in ipairs(Players:GetPlayers()) do
		if other.UserId ~= plot.ownerUserId and other.Character then
			local hrp = other.Character:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				local localPos = baseFloor.CFrame:PointToObjectSpace(hrp.Position)
				if math.abs(localPos.X) < 18.8 and localPos.Z > -18.2 and localPos.Z < 18.8 and localPos.Y >= -1 and localPos.Y < maxY then
					hrp.CFrame = baseFloor.CFrame * CFrame.new(math.random(-5, 5), 4.0, -28.0)
					hrp.AssemblyLinearVelocity = Vector3.zero
					RemoteGateway.FireClient("PlaySound", other, "ShieldBlock")
					RemoteGateway.FireClient("ShowToast", other, {
						message = "🔒 Esta Boutique está trancada! Só o dono pode entrar.",
						type = "warning",
					})
				end
			end
		end
	end
end

-- =============================================================================
-- MULTI-FLOOR EXPANSION BY REBIRTH (STEAL-A-BRAINROT STYLE)
-- =============================================================================

function BaseManager.BuildRebirthFloors(plot: PlotRuntime, rebirths: number)
	local extraFloors = plot.model:FindFirstChild("ExtraFloors")
	if not extraFloors then return end
	extraFloors:ClearAllChildren()

	local rebirthCfg = WorldCatalog.GetRebirthConfig(rebirths)
	local floors = rebirthCfg.baseFloors
	if floors <= 1 then return end

	local baseFloor = plot.model:FindFirstChild("BaseFloor")
	if not baseFloor or not baseFloor:IsA("BasePart") then return end
	local baseCF = baseFloor.CFrame
	local barrierGroup = "BaseBarrier_" .. tostring(plot.plotIndex)

	for f = 2, floors do
		local yOff = (f - 1) * 13
		local slab = Instance.new("Part")
		slab.Name = "Floor_" .. tostring(f)
		slab.Anchored = true
		slab.Size = Vector3.new(38, 0.8, 38)
		slab.CFrame = baseCF * CFrame.new(0, yOff, 0)
		slab.Color = Color3.fromRGB(252, 246, 236)
		slab.Material = Enum.Material.SmoothPlastic
		slab.Parent = extraFloors

		-- Glass wrap walls + top security seal for upper floors too!
		for _, sx in ipairs({ -1, 1 }) do
			local gWall = Instance.new("Part")
			gWall.Name = "UpperGlass_" .. f .. "_" .. sx
			gWall.Anchored = true
			gWall.Size = Vector3.new(0.5, 11.4, 36.8)
			gWall.CFrame = baseCF * CFrame.new(sx * 18.4, yOff + 6.1, 0)
			gWall.Color = Color3.fromRGB(224, 246, 255)
			gWall.Material = Enum.Material.Glass
			gWall.Transparency = 0.76
			gWall.CanCollide = true
			pcall(function() gWall.CollisionGroup = barrierGroup end)
			gWall.Parent = extraFloors
		end
	end
end

-- =============================================================================
-- PLOT CLAIMING, LOCKING & CASH COLLECTION
-- =============================================================================

function BaseManager.LockBase(player: Player): (boolean, string?)
	local plotIdx = playerToPlotIndex[player.UserId]
	if not plotIdx then return false, "No base assigned" end
	local plot = plotsByIndex[plotIdx]
	if not plot then return false, "Invalid base" end

	local now = os.clock()
	if plot.isLocked then
		return false, "Sua Boutique já está trancada!"
	end
	if now < plot.lockCooldownUntil then
		return false, string.format("Aguarde %ds para trancar novamente", math.ceil(plot.lockCooldownUntil - now))
	end

	local profile = ProfileStoreCore.GetProfile(player.UserId)
	local rebirths = if profile then profile.rebirths else 0
	local rebirthCfg = WorldCatalog.GetRebirthConfig(rebirths)
	local duration = rebirthCfg.lockDurationSeconds

	plot.isLocked = true
	plot.lockExpiresAt = now + duration
	setLaserGateVisual(plot, true)
	ejectIntruders(plot)
	updatePlotSign(plot, player.Name, rebirths)

	RemoteGateway.FireClient("PlaySound", player, "BaseLock")
	RemoteGateway.FireClient("ShowToast", player, {
		message = string.format("🔒 Boutique trancada por %ds! Você atravessa livremente!", duration),
		type = "success",
	})
	return true
end

function BaseManager.CollectCash(player: Player): number
	local plotIdx = playerToPlotIndex[player.UserId]
	if not plotIdx then return 0 end
	local plot = plotsByIndex[plotIdx]
	if not plot or plot.accumulatedCash < 1 then return 0 end

	local amount = math.floor(plot.accumulatedCash)
	plot.accumulatedCash -= amount

	local profile = ProfileStoreCore.GetProfile(player.UserId)
	if profile then
		profile.money += amount
		player:SetAttribute("Coins", profile.money)
		RemoteGateway.FireClient("MoneyChanged", player, profile.money)
		RemoteGateway.FireClient("PlaySound", player, "CashCollect")
		updatePlotSign(plot, player.Name, profile.rebirths)
	end

	local collectPad = plot.model:FindFirstChild("CollectPad")
	local prompt = collectPad and collectPad:FindFirstChild("CollectCashPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ActionText = "Coletar Renda ($0)"
	end

	return amount
end

function BaseManager.GetBaseFrontCFrame(plot: PlotRuntime): CFrame
	local baseFloor = plot.model:FindFirstChild("BaseFloor")
	if baseFloor and baseFloor:IsA("BasePart") then
		local frontPos = (baseFloor.CFrame * CFrame.new(0, 4.0, -24.2)).Position
		local lookTarget = (baseFloor.CFrame * CFrame.new(0, 4.0, 0)).Position
		return CFrame.lookAt(frontPos, lookTarget)
	end
	return CFrame.new(0, 5, 50)
end

function BaseManager.TeleportPlayerToOwnBase(player: Player): boolean
	local plot = BaseManager.GetPlayerPlot(player)
	if not plot then
		plot = BaseManager.AssignPlotToPlayer(player)
	end
	if not plot then return false end

	local char = player.Character
	if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.CFrame = BaseManager.GetBaseFrontCFrame(plot)
		return true
	end
	return false
end

function BaseManager.AssignPlotToPlayer(player: Player): PlotRuntime?
	if playerToPlotIndex[player.UserId] then
		return plotsByIndex[playerToPlotIndex[player.UserId]]
	end

	for i = 1, WorldCatalog.Base.PlotCount do
		local plot = plotsByIndex[i]
		if plot and plot.ownerUserId == nil then
			plot.ownerUserId = player.UserId
			plot.accumulatedCash = 0
			plot.incomePerSec = 2
			playerToPlotIndex[player.UserId] = i
			plot.model:SetAttribute("OwnerUserId", player.UserId)

			local ownerGroup = "BaseOwner_" .. tostring(i)
			local profile = ProfileStoreCore.GetProfile(player.UserId)
			local rebirths = if profile then profile.rebirths else 0
			BaseManager.BuildRebirthFloors(plot, rebirths)
			BaseManager.SyncRoamingFoods(plot, player)
			setLaserGateVisual(plot, false)
			updatePlotSign(plot, player.Name, rebirths)
			player:SetAttribute("BasePlotIndex", i)

			-- Tag owner's character parts with BaseOwner_i so they walk RIGHT THROUGH their own locked gate!
			local function setupOwnerCharacter(character: Model)
				setCharacterCollisionGroup(character, ownerGroup)
				local descConn = character.DescendantAdded:Connect(function(desc)
					if desc:IsA("BasePart") then
						pcall(function() desc.CollisionGroup = ownerGroup end)
					end
				end)
				table.insert(plot.ownerConnections, descConn)
				task.defer(function()
					local hrp = character:WaitForChild("HumanoidRootPart", 5)
					if hrp and hrp:IsA("BasePart") and plot.ownerUserId == player.UserId then
						hrp.CFrame = BaseManager.GetBaseFrontCFrame(plot)
					end
				end)
			end

			if player.Character then
				setupOwnerCharacter(player.Character)
			end
			local charConn = player.CharacterAdded:Connect(setupOwnerCharacter)
			table.insert(plot.ownerConnections, charConn)

			RemoteGateway.FireClient("BaseStatsUpdated", player, {
				incomePerSec = plot.incomePerSec,
				rebirths = rebirths,
				plotIndex = i,
			})

			print(string.format("[BaseManager] Assigned Glasshouse BasePlot_%d to %s (Owner CollisionGroup=%s, Roaming Foods Active!)", i, player.Name, ownerGroup))
			return plot
		end
	end
	return nil
end

function BaseManager.ReleasePlayerPlot(player: Player)
	local plotIdx = playerToPlotIndex[player.UserId]
	if not plotIdx then return end
	local plot = plotsByIndex[plotIdx]
	if plot then
		for _, conn in ipairs(plot.ownerConnections) do
			conn:Disconnect()
		end
		table.clear(plot.ownerConnections)

		if player.Character then
			setCharacterCollisionGroup(player.Character, "Default")
		end

		plot.ownerUserId = nil
		plot.isLocked = false
		plot.accumulatedCash = 0
		plot.incomePerSec = 0
		plot.model:SetAttribute("OwnerUserId", 0)
		BaseManager.BuildRebirthFloors(plot, 0)
		BaseManager.SyncRoamingFoods(plot, nil)
		setLaserGateVisual(plot, false)
		updatePlotSign(plot, nil, 0)
	end
	playerToPlotIndex[player.UserId] = nil
end

function BaseManager.GetPlayerPlot(player: Player): PlotRuntime?
	local idx = playerToPlotIndex[player.UserId]
	return if idx then plotsByIndex[idx] else nil
end

-- =============================================================================
-- INITIALIZATION
-- =============================================================================

function BaseManager.Initialize()
	if initialized then return end
	initialized = true

	setupCollisionGroups()

	local hub = workspace:FindFirstChild("DDTF_Hub")
	local plotsFolder = hub and hub:FindFirstChild("BasePlots")
	if not plotsFolder then
		warn("[BaseManager] DDTF_Hub/BasePlots not found!")
		return
	end

	for i = 1, WorldCatalog.Base.PlotCount do
		local model = plotsFolder:FindFirstChild("BasePlot_" .. tostring(i))
		if model and model:IsA("Model") then
			local runtime: PlotRuntime = {
				plotIndex = i,
				model = model,
				ownerUserId = nil,
				isLocked = false,
				lockExpiresAt = 0,
				lockCooldownUntil = 0,
				accumulatedCash = 0,
				incomePerSec = 0,
				ownerConnections = {},
			}
			plotsByIndex[i] = runtime

			local lockBtn = model:FindFirstChild("LockButton")
			local lockPrompt = lockBtn and lockBtn:FindFirstChild("LockBasePrompt")
			if lockPrompt and lockPrompt:IsA("ProximityPrompt") then
				lockPrompt.Triggered:Connect(function(player: Player)
					if runtime.ownerUserId ~= player.UserId then
						RemoteGateway.FireClient("ShowToast", player, { message = "Esta não é a sua Boutique!", type = "warning" })
						return
					end
					local ok, err = BaseManager.LockBase(player)
					if not ok and err then
						RemoteGateway.FireClient("ShowToast", player, { message = err, type = "warning" })
					end
				end)
			end

			local collectPad = model:FindFirstChild("CollectPad")
			local collectPrompt = collectPad and collectPad:FindFirstChild("CollectCashPrompt")
			if collectPrompt and collectPrompt:IsA("ProximityPrompt") then
				collectPrompt.Triggered:Connect(function(player: Player)
					if runtime.ownerUserId ~= player.UserId then return end
					local earned = BaseManager.CollectCash(player)
					if earned > 0 then
						RemoteGateway.FireClient("ShowToast", player, { message = string.format("+$%d coletados na Caixa Registradora!", earned), type = "success" })
					end
				end)
			end
			if collectPad and collectPad:IsA("BasePart") then
				local lastTouchCollect = 0
				collectPad.Touched:Connect(function(hit: BasePart)
					local now = os.clock()
					if now - lastTouchCollect < 1.2 then return end
					local char = hit.Parent
					local player = char and Players:GetPlayerFromCharacter(char)
					if player and runtime.ownerUserId == player.UserId and runtime.accumulatedCash >= 1 then
						lastTouchCollect = now
						local earned = BaseManager.CollectCash(player)
						if earned > 0 then
							RemoteGateway.FireClient("ShowToast", player, { message = string.format("+$%d coletados automaticamente!", earned), type = "success" })
						end
					end
				end)
			end
		end
	end

	local stallsFolder = hub and hub:FindFirstChild("HubStalls")
	if stallsFolder then
		for _, desc in ipairs(stallsFolder:GetDescendants()) do
			if desc:IsA("ProximityPrompt") and desc.Name == "StallPrompt" then
				local parentPart = desc.Parent
				local actionKey = parentPart and parentPart:GetAttribute("StallAction")
				desc.Triggered:Connect(function(player: Player)
					if actionKey == "shop" then
						RemoteGateway.FireClient("ShowScreen", player, "shop")
					elseif actionKey == "pets" then
						RemoteGateway.FireClient("ShowScreen", player, "petUI")
					elseif actionKey == "leaderboards" then
						RemoteGateway.FireClient("ShowScreen", player, "leaderboards")
					elseif actionKey == "rebirth" then
						RemoteGateway.FireClient("ShowScreen", player, "restaurantUI")
					end
				end)
			end
		end
	end

	RemoteGateway.RegisterEvent("BaseStatsUpdated")
	RemoteGateway.OnServerEvent("TeleportToBase", function(player: Player)
		if BaseManager.TeleportPlayerToOwnBase(player) then
			RemoteGateway.FireClient("PlaySound", player, "JumpBoost")
		end
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		BaseManager.AssignPlotToPlayer(player)
	end
	Players.PlayerAdded:Connect(function(player)
		task.defer(function()
			if player.Parent then
				BaseManager.AssignPlotToPlayer(player)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		BaseManager.ReleasePlayerPlot(player)
	end)

	-- 0.25s Server-Authoritative Anti-Intruder Sweep for all locked Glasshouse Boutiques!
	if RunService:IsRunning() then
		task.spawn(function()
			while initialized do
				task.wait(0.25)
				for _, plot in pairs(plotsByIndex) do
					if plot.isLocked then
						ejectIntruders(plot)
					end
				end
			end
		end)

		-- 1 Hz Base tick: accumulate $/s cash and manage Laser Lock expiration
		task.spawn(function()
			while initialized do
				task.wait(1)
				local now = os.clock()
				for _, plot in pairs(plotsByIndex) do
					if plot.ownerUserId then
						local owner = Players:GetPlayerByUserId(plot.ownerUserId)
						if owner then
							if plot.incomePerSec > 0 then
								plot.accumulatedCash += plot.incomePerSec
								local collectPad = plot.model:FindFirstChild("CollectPad")
								local prompt = collectPad and collectPad:FindFirstChild("CollectCashPrompt")
								if prompt and prompt:IsA("ProximityPrompt") then
									prompt.ActionText = string.format("Coletar Renda ($%d)", math.floor(plot.accumulatedCash))
								end
							end

							if plot.isLocked then
								if now >= plot.lockExpiresAt then
									plot.isLocked = false
									plot.lockCooldownUntil = now + WorldCatalog.Base.BaseLockCooldownSeconds
									setLaserGateVisual(plot, false)
									RemoteGateway.FireClient("ShowToast", owner, {
										message = "⚠️ A trava de lasers da sua Boutique abriu!",
										type = "warning",
									})
								else
									setLaserGateVisual(plot, true)
								end
							end

							local profile = ProfileStoreCore.GetProfile(owner.UserId)
							updatePlotSign(plot, owner.Name, if profile then profile.rebirths else 0)
						end
					end
				end
			end
		end)
	end

	print("[BaseManager] Initialized 8 Glasshouse Boutiques (Owner-Exempt Lasers + Anti-Intruder + Free-Roaming Foods)")
end

return BaseManager
