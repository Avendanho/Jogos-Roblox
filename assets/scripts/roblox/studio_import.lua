--!strict
--[[
	Studio Import Helper for DDTF Assets

	Usage in Roblox Studio Command Bar:
	1. Sync via Rojo (AssetManifest is at ReplicatedStorage.Shared.AssetManifest)
	   OR copy src/shared/AssetManifest.luau to ReplicatedStorage.AssetManifest
	2. Put this module in ServerScriptService.StudioImport
	3. Run: require(game.ServerScriptService.StudioImport).RunFullImport()
--]]

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function loadManifest(): any
	local target: ModuleScript? = nil
	for _, folderName in ipairs({ "shared", "Shared" }) do
		local sharedFolder = ReplicatedStorage:FindFirstChild(folderName)
		if sharedFolder then
			for _, child in ipairs(sharedFolder:GetChildren()) do
				if child.Name == "AssetManifest" and child:IsA("ModuleScript") then
					target = child
					break
				end
			end
		end
		if target then break end
	end
	if not target then
		for _, child in ipairs(ReplicatedStorage:GetChildren()) do
			if child.Name == "AssetManifest" and child:IsA("ModuleScript") then
				target = child
				break
			end
		end
	end
	if not target then
		error("[StudioImport] AssetManifest ModuleScript not found in ReplicatedStorage or ReplicatedStorage.shared")
	end
	local clone = target:Clone()
	local ok, result = pcall(require, clone)
	clone:Destroy()
	if not ok then
		error("[StudioImport] Failed loading AssetManifest: " .. tostring(result))
	end
	return result
end

local AssetManifest = loadManifest()

local StudioImport = {}

local CONFIG = {
	assetFolderName = "DDTF_Assets",
	meshFolderName = "Meshes",
	animationFolderName = "Animations",
	surfaceAppearanceFolderName = "SurfaceAppearances",
	verbose = true,
}

local function log(...: any)
	if CONFIG.verbose then
		print("[StudioImport]", ...)
	end
end

local function warnLog(...: any)
	warn("[StudioImport]", ...)
end

local function createFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function parseAssetId(rawId: any): number?
	if type(rawId) == "number" and rawId > 0 then
		return math.floor(rawId)
	end
	if type(rawId) ~= "string" then
		return nil
	end
	if rawId == "" or rawId == "PENDING" or string.sub(rawId, 1, 7) == "dryrun_" then
		return nil
	end
	local digits = string.match(rawId, "%d+")
	return if digits then tonumber(digits) else nil
end

function StudioImport.CreateSurfaceAppearances(): number
	log("Creating SurfaceAppearances...")
	local saFolder = createFolder(workspace, CONFIG.surfaceAppearanceFolderName)
	local created = 0

	for name, data in pairs(AssetManifest.SurfaceAppearances or {}) do
		local sa = Instance.new("SurfaceAppearance")
		sa.Name = name
		if data.colorMap and data.colorMap ~= "PENDING" then
			sa.ColorMap = "rbxassetid://" .. tostring(data.colorMap)
		end
		if data.metalnessMap and data.metalnessMap ~= "PENDING" then
			sa.MetalnessMap = "rbxassetid://" .. tostring(data.metalnessMap)
		end
		if data.roughnessMap and data.roughnessMap ~= "PENDING" then
			sa.RoughnessMap = "rbxassetid://" .. tostring(data.roughnessMap)
		end
		if data.normalMap and data.normalMap ~= "PENDING" then
			sa.NormalMap = "rbxassetid://" .. tostring(data.normalMap)
		end
		sa.Parent = saFolder
		created += 1
	end

	log(string.format("Created %d SurfaceAppearances", created))
	return created
end

local function anchorDescendants(root: Instance)
	if root:IsA("BasePart") then
		root.Anchored = true
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
end

local function getFloorY(): number
	local bp = workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") then
		return bp.Position.Y + bp.Size.Y * 0.5
	end
	return 0
end

local function placeOnFloor(item: Instance, targetX: number, targetZ: number, floorY: number): Vector3
	anchorDescendants(item)
	if item:IsA("Model") then
		local cf, size = item:GetBoundingBox()
		local pivot = item:GetPivot()
		local bottomY = cf.Position.Y - size.Y * 0.5
		local offset = Vector3.new(targetX - cf.Position.X, floorY - bottomY, targetZ - cf.Position.Z)
		item:PivotTo(pivot + offset)
		return size
	elseif item:IsA("BasePart") then
		local size = item.Size
		item.CFrame = CFrame.new(targetX, floorY + size.Y * 0.5, targetZ)
		return size
	end
	return Vector3.new(4, 4, 4)
end

local function getSortedAssetIds(): { string }
	local ids = {}
	for assetId in pairs(AssetManifest.Assets or {}) do
		table.insert(ids, assetId)
	end
	table.sort(ids)
	return ids
end

function StudioImport.ImportMeshesBatch(startIndex: number?, endIndex: number?): (number, number, number)
	local assetRoot = createFolder(workspace, CONFIG.assetFolderName)
	local meshFolder = createFolder(assetRoot, CONFIG.meshFolderName)
	local assets = AssetManifest.Assets or {}
	local sortedIds = getSortedAssetIds()
	local total = #sortedIds
	local s = math.max(1, startIndex or 1)
	local e = math.min(total, endIndex or total)
	local imported = 0
	local failed = 0

	for i = s, e do
		local assetId = sortedIds[i]
		local asset = assets[assetId]
		local numericId = parseAssetId(asset and asset.robloxAssetId)
		if not numericId then
			failed += 1
			continue
		end

		local existing = meshFolder:FindFirstChild(assetId)
		if existing then
			existing:Destroy()
		end

		local success, loaded = pcall(function()
			return InsertService:LoadAsset(numericId)
		end)

		if success and loaded then
			local children = loaded:GetChildren()
			local target: Instance
			if #children == 1 then
				target = children[1]
				target.Name = assetId
				target.Parent = meshFolder
			else
				target = loaded
				target.Name = assetId
				target.Parent = meshFolder
			end
			anchorDescendants(target)
			if loaded.Parent == nil then
				loaded:Destroy()
			end
			imported += 1
		else
			warnLog("Failed to import", assetId, ":", loaded)
			failed += 1
		end

		if i % 5 == 0 then
			task.wait()
		end
	end

	log(string.format("Batch [%d..%d/%d]: %d imported, %d failed", s, e, total, imported, failed))
	return imported, failed, total
end

function StudioImport.ArrangeShowcase(): number
	local assetRoot = workspace:FindFirstChild(CONFIG.assetFolderName)
	if not assetRoot then
		return 0
	end
	local meshFolder = assetRoot:FindFirstChild(CONFIG.meshFolderName)
	if not meshFolder then
		return 0
	end

	local floorY = getFloorY()
	local assets = AssetManifest.Assets or {}

	-- Group imported instances by category/zone
	local groups: { [string]: { Instance } } = {
		sectors = {},
		restaurants = {},
		hazards = {},
		gondolas = {},
		foods = {},
		pets = {},
		mutations = {},
		other = {},
	}

	local children = meshFolder:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)

	for _, inst in ipairs(children) do
		local meta = assets[inst.Name]
		local cat = meta and meta.category or ""
		local sub = meta and meta.subcategory or ""
		if cat == "environments" and sub == "sectors" then
			table.insert(groups.sectors, inst)
		elseif cat == "environments" and sub == "restaurants" then
			table.insert(groups.restaurants, inst)
		elseif cat == "environments" and sub == "hazards" then
			table.insert(groups.hazards, inst)
		elseif sub == "gondolas" then
			table.insert(groups.gondolas, inst)
		elseif cat == "foods" or cat == "food" then
			table.insert(groups.foods, inst)
		elseif cat == "pets" then
			table.insert(groups.pets, inst)
		elseif cat == "mutations" then
			table.insert(groups.mutations, inst)
		else
			table.insert(groups.other, inst)
		end
	end

	-- Create zone signs folder
	local signsFolder = assetRoot:FindFirstChild("ZoneSigns")
	if signsFolder then
		signsFolder:Destroy()
	end
	signsFolder = createFolder(assetRoot, "ZoneSigns")

	local function createZoneSign(title: string, x: number, z: number, color: Color3)
		local post = Instance.new("Part")
		post.Name = "Sign_" .. title
		post.Anchored = true
		post.CanCollide = false
		post.Size = Vector3.new(12, 3, 0.5)
		post.Color = color
		post.Material = Enum.Material.SmoothPlastic
		post.Position = Vector3.new(x, floorY + 7, z)
		post.Parent = signsFolder

		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.Parent = post
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = title
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Parent = gui

		local guiBack = gui:Clone()
		guiBack.Face = Enum.NormalId.Back
		guiBack.Parent = post
	end

	local function layoutGrid(list: { Instance }, startX: number, startZ: number, cols: number, spacingX: number, spacingZ: number)
		for idx, inst in ipairs(list) do
			local row = math.floor((idx - 1) / cols)
			local col = (idx - 1) % cols
			local x = startX + col * spacingX
			local z = startZ + row * spacingZ
			placeOnFloor(inst, x, z, floorY)
		end
	end

	-- Place each zone cleanly around SpawnLocation (0, 0, 0)
	-- 1) Supermarket Sectors (ahead of spawn, negative Z)
	createZoneSign("SETORES DO SUPERMERCADO (8)", 0, -32, Color3.fromRGB(37, 99, 235))
	layoutGrid(groups.sectors, -75, -55, 4, 50, -50)

	-- 2) Restaurants (right avenue, positive X)
	createZoneSign("RESTAURANTES (6)", 110, -15, Color3.fromRGB(234, 88, 12))
	layoutGrid(groups.restaurants, 100, -45, 2, 55, -55)

	-- 3) Hazards & Gondolas (left avenue, negative X)
	createZoneSign("HAZARDS & GONDOLAS (11)", -110, -15, Color3.fromRGB(220, 38, 38))
	layoutGrid(groups.hazards, -110, -40, 2, -32, -32)
	layoutGrid(groups.gondolas, -110, 25, 3, -24, 24)

	-- 4) Foods Showcase (just behind spawn, positive Z)
	createZoneSign("COMIDAS (81)", -20, 22, Color3.fromRGB(22, 163, 74))
	layoutGrid(groups.foods, -56, 32, 12, 8, 8)

	-- 5) Pets Showcase (right-back of spawn)
	createZoneSign("PETS (40)", 72, 22, Color3.fromRGB(147, 51, 234))
	layoutGrid(groups.pets, 52, 32, 8, 8, 8)

	-- 6) Mutations Showcase (further back)
	createZoneSign("MUTACOES (37)", -20, 102, Color3.fromRGB(217, 119, 6))
	layoutGrid(groups.mutations, -56, 112, 10, 9, 9)

	if #groups.other > 0 then
		layoutGrid(groups.other, 52, 112, 6, 10, 10)
	end

	-- Ensure Baseplate covers the full showcase cleanly
	local bp = workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") and (bp.Size.X < 512 or bp.Size.Z < 512) then
		bp.Size = Vector3.new(600, bp.Size.Y, 600)
	end

	log(string.format("Arranged %d models into organized 3D showcase zones!", #children))
	return #children
end

function StudioImport.ImportMeshes(): (number, number)
	log("Importing meshes...")
	local imported, failed = StudioImport.ImportMeshesBatch(1, nil)
	StudioImport.ArrangeShowcase()
	log(string.format("Imported %d meshes, %d skipped/failed", imported, failed))
	return imported, failed
end

function StudioImport.ImportAnimations(): (number, number)
	log("Importing animations...")
	local assetRoot = createFolder(workspace, CONFIG.assetFolderName)
	local animFolder = createFolder(assetRoot, CONFIG.animationFolderName)
	local assets = AssetManifest.Assets or {}
	local imported = 0
	local failed = 0

	for assetId, asset in pairs(assets) do
		if not asset.animationAssetIds then
			continue
		end
		for animName, rawAnimId in pairs(asset.animationAssetIds) do
			local numericId = parseAssetId(rawAnimId)
			if not numericId then
				continue
			end

			local fullName = assetId .. "_" .. animName
			local success, loaded = pcall(function()
				return InsertService:LoadAsset(numericId)
			end)

			if success and loaded then
				local animObj = loaded:FindFirstChildWhichIsA("Animation", true)
					or loaded:FindFirstChildWhichIsA("KeyframeSequence", true)
				if animObj then
					animObj.Name = fullName
					animObj.Parent = animFolder
					imported += 1
				else
					loaded.Name = fullName
					loaded.Parent = animFolder
					imported += 1
				end
				if loaded.Parent == nil then
					loaded:Destroy()
				end
			else
				warnLog("Failed to import animation", fullName, ":", loaded)
				failed += 1
			end

			task.wait(0.1)
		end
	end

	log(string.format("Imported %d animations, %d failed", imported, failed))
	return imported, failed
end

local function formatVec3(v: Vector3): string
	return string.format("Vector3.new(%.4f, %.4f, %.4f)", v.X, v.Y, v.Z)
end

function StudioImport.SetupFoodBuilder()
	log("Setting up FoodBuilderAssets module...")
	local existing = ReplicatedStorage:FindFirstChild("FoodBuilderAssets")
	if existing then
		existing:Destroy()
	end

	local foodBuilderAssets = Instance.new("ModuleScript")
	foodBuilderAssets.Name = "FoodBuilderAssets"

	local lines = {
		"--!strict",
		"-- Auto-generated FoodBuilder AssetIds",
		"",
		"local FoodBuilderAssets = {}",
		"",
		"FoodBuilderAssets.MeshIds = {",
	}

	for _, asset in pairs(AssetManifest.Assets or {}) do
		if asset.category == "foods" or asset.category == "food" then
			local numericId = parseAssetId(asset.robloxAssetId)
			if numericId then
				table.insert(lines, string.format('\t["%s"] = %d,', asset.name, numericId))
			end
		end
	end

	table.insert(lines, "}")
	table.insert(lines, "")
	table.insert(lines, "FoodBuilderAssets.AnimationIds = {")

	for _, asset in pairs(AssetManifest.Assets or {}) do
		if (asset.category == "foods" or asset.category == "food") and asset.animationAssetIds then
			table.insert(lines, string.format('\t["%s"] = {', asset.name))
			for animName, rawAnimId in pairs(asset.animationAssetIds) do
				local numericId = parseAssetId(rawAnimId)
				if numericId then
					table.insert(lines, string.format('\t\t["%s"] = %d,', animName, numericId))
				end
			end
			table.insert(lines, "\t},")
		end
	end

	table.insert(lines, "}")
	table.insert(lines, "")
	table.insert(lines, "FoodBuilderAssets.StackPoints = {")

	for _, asset in pairs(AssetManifest.Assets or {}) do
		if (asset.category == "foods" or asset.category == "food") and asset.stackPoints then
			table.insert(lines, string.format('\t["%s"] = {', asset.name))
			for _, sp in ipairs(asset.stackPoints) do
				table.insert(
					lines,
					string.format(
						'\t\t{ name = "%s", position = %s, rotation = %s, scale = %s },',
						sp.name,
						formatVec3(sp.position),
						formatVec3(sp.rotation),
						formatVec3(sp.scale)
					)
				)
			end
			table.insert(lines, "\t},")
		end
	end

	table.insert(lines, "}")
	table.insert(lines, "")
	table.insert(lines, "return FoodBuilderAssets")

	foodBuilderAssets.Source = table.concat(lines, "\n")
	foodBuilderAssets.Parent = ReplicatedStorage
	log("FoodBuilderAssets module created")
end

function StudioImport.SetupPetSystem()
	log("Setting up PetSystemAssets module...")
	local existing = ReplicatedStorage:FindFirstChild("PetSystemAssets")
	if existing then
		existing:Destroy()
	end

	local petAssets = Instance.new("ModuleScript")
	petAssets.Name = "PetSystemAssets"

	local lines = {
		"--!strict",
		"-- Auto-generated PetSystem AssetIds",
		"",
		"local PetSystemAssets = {}",
		"",
		"PetSystemAssets.MeshIds = {",
	}

	for _, asset in pairs(AssetManifest.Assets or {}) do
		if asset.category == "pets" then
			local numericId = parseAssetId(asset.robloxAssetId)
			if numericId then
				table.insert(lines, string.format('\t["%s"] = %d,', asset.name, numericId))
			end
		end
	end

	table.insert(lines, "}")
	table.insert(lines, "")
	table.insert(lines, "PetSystemAssets.AnimationIds = {")

	for _, asset in pairs(AssetManifest.Assets or {}) do
		if asset.category == "pets" and asset.animationAssetIds then
			table.insert(lines, string.format('\t["%s"] = {', asset.name))
			for animName, rawAnimId in pairs(asset.animationAssetIds) do
				local numericId = parseAssetId(rawAnimId)
				if numericId then
					table.insert(lines, string.format('\t\t["%s"] = %d,', animName, numericId))
				end
			end
			table.insert(lines, "\t},")
		end
	end

	table.insert(lines, "}")
	table.insert(lines, "")
	table.insert(lines, "return PetSystemAssets")

	petAssets.Source = table.concat(lines, "\n")
	petAssets.Parent = ReplicatedStorage
	log("PetSystemAssets module created")
end

function StudioImport.SetupEnvironment()
	log("Setting up Environment folders...")
	local envFolder = createFolder(workspace, "DDTF_Environment")
	for _, sector in ipairs({ "Produce", "Bakery", "Dairy", "Meat", "Frozen", "Canned", "Snacks", "Checkout" }) do
		createFolder(envFolder, sector)
	end
	createFolder(envFolder, "Restaurants")
	createFolder(envFolder, "Hazards")
	createFolder(envFolder, "Gondolas")
end

function StudioImport.RunFullImport()
	log("=== Starting Full DDTF Asset Import ===")
	local assetRoot = createFolder(workspace, CONFIG.assetFolderName)
	createFolder(assetRoot, CONFIG.meshFolderName)
	createFolder(assetRoot, CONFIG.animationFolderName)
	createFolder(assetRoot, CONFIG.surfaceAppearanceFolderName)

	StudioImport.SetupEnvironment()
	StudioImport.CreateSurfaceAppearances()
	StudioImport.ImportMeshes()
	StudioImport.ImportAnimations()
	StudioImport.SetupFoodBuilder()
	StudioImport.SetupPetSystem()
	log("=== Import Complete ===")
end

function StudioImport.ValidateManifest()
	local assets = AssetManifest.Assets or {}
	local total = 0
	local withIds = 0
	local pending = 0
	for _, asset in pairs(assets) do
		total += 1
		if parseAssetId(asset.robloxAssetId) then
			withIds += 1
		else
			pending += 1
		end
	end
	log(string.format("Manifest: %d total, %d with AssetIds, %d pending", total, withIds, pending))
	return { total = total, withIds = withIds, pending = pending }
end

return StudioImport
