--!strict
-- Leaderboard3D: Drives the Giant Visual 3D Leaderboard Wall & Top-3 Avatar Podiums
-- directly inside the Giant Kitchen Lobby (zero floor circles needed!).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ProfileStoreCore = require(script.Parent.ProfileStoreCore)
local BaseManager = require(script.Parent.BaseManager)

local Leaderboard3D = {}

local initialized = false
local lastStatueUserIds: { [number]: number } = {}

type RankEntry = {
	userId: number,
	name: string,
	value: number,
	display: string,
}

local function formatMoney(n: number): string
	if n >= 1e9 then
		return string.format("$%.1fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("$%.1fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("$%.1fK", n / 1e3)
	end
	return string.format("$%d", math.floor(n))
end

local function updateBoardRows(boardPart: BasePart?, entries: { RankEntry })
	if not boardPart then return end
	local gui = boardPart:FindFirstChild("BoardGui")
	if not gui then return end
	local list = gui:FindFirstChild("Rows", true)
	if not list then return end

	for rank = 1, 5 do
		local row = list:FindFirstChild("Row_" .. tostring(rank))
		if row then
			local nameLbl = row:FindFirstChild("PlayerName")
			local valLbl = row:FindFirstChild("Value")
			local entry = entries[rank]
			if entry then
				if nameLbl and nameLbl:IsA("TextLabel") then
					nameLbl.Text = string.format("#%d  %s", rank, entry.name)
				end
				if valLbl and valLbl:IsA("TextLabel") then
					valLbl.Text = entry.display
				end
			else
				if nameLbl and nameLbl:IsA("TextLabel") then
					nameLbl.Text = string.format("#%d  ---", rank)
				end
				if valLbl and valLbl:IsA("TextLabel") then
					valLbl.Text = "--"
				end
			end
		end
	end
end

local function updatePodiumStatue(podiumFolder: Instance, rank: number, entry: RankEntry?)
	local anchor = podiumFolder:FindFirstChild("StatueAnchor_" .. tostring(rank))
	if not anchor or not anchor:IsA("BasePart") then return end

	local nameplate = podiumFolder:FindFirstChild("PodiumLabel_" .. tostring(rank))
	if nameplate then
		local title = nameplate:FindFirstChild("Title", true)
		local sub = nameplate:FindFirstChild("Subtitle", true)
		if title and title:IsA("TextLabel") then
			title.Text = if entry then string.format("#%d %s", rank, entry.name) else string.format("#%d VAGA LIVRE", rank)
		end
		if sub and sub:IsA("TextLabel") then
			sub.Text = if entry then entry.display else "Jogue para liderar!"
		end
	end

	local targetUid = if entry then entry.userId else 0
	if lastStatueUserIds[rank] == targetUid then
		return
	end
	lastStatueUserIds[rank] = targetUid

	local oldStatue = podiumFolder:FindFirstChild("AvatarStatue_" .. tostring(rank))
	if oldStatue then
		oldStatue:Destroy()
	end

	if targetUid <= 0 then
		return
	end

	task.spawn(function()
		local ok, model = pcall(function()
			return Players:CreateHumanoidModelFromUserId(targetUid)
		end)
		if not ok or not model then
			return
		end
		if lastStatueUserIds[rank] ~= targetUid then
			model:Destroy()
			return
		end
		model.Name = "AvatarStatue_" .. tostring(rank)
		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("LuaSourceContainer") then
				desc:Destroy()
			elseif desc:IsA("BasePart") then
				desc.Anchored = true
				desc.CanCollide = false
			end
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		local scale = if rank == 1 then 1.45 elseif rank == 2 then 1.25 else 1.15
		pcall(function()
			model:ScaleTo(scale)
		end)
		model.Parent = podiumFolder
		local bboxCF, bboxSz = model:GetBoundingBox()
		local pivotToCenter = model:GetPivot():ToObjectSpace(bboxCF)
		local bottomOffset = Vector3.new(pivotToCenter.Position.X, pivotToCenter.Position.Y - bboxSz.Y * 0.5, pivotToCenter.Position.Z)
		model:PivotTo(anchor.CFrame * CFrame.new(-bottomOffset))
	end)
end

function Leaderboard3D.Refresh()
	local hub = workspace:FindFirstChild("DDTF_Hub")
	local lbModel = hub and hub:FindFirstChild("LeaderboardWall")
	if not lbModel then return end

	local richest: { RankEntry } = {}
	local topIncome: { RankEntry } = {}
	local topRebirth: { RankEntry } = {}

	for _, player in ipairs(Players:GetPlayers()) do
		local profile = ProfileStoreCore.GetProfile(player.UserId)
		local plot = BaseManager.GetPlayerPlot(player)
		local money = if profile then profile.money else (player:GetAttribute("Coins") or 0)
		local income = if plot then plot.incomePerSec else 0
		local rebirths = if profile then profile.rebirths else 0

		table.insert(richest, { userId = player.UserId, name = player.DisplayName, value = money, display = formatMoney(money) })
		table.insert(topIncome, { userId = player.UserId, name = player.DisplayName, value = income, display = formatMoney(income) .. "/s" })
		table.insert(topRebirth, { userId = player.UserId, name = player.DisplayName, value = rebirths, display = string.format("⭐ R%d", rebirths) })
	end

	local function sortDesc(a: RankEntry, b: RankEntry): boolean
		return a.value > b.value
	end
	table.sort(richest, sortDesc)
	table.sort(topIncome, sortDesc)
	table.sort(topRebirth, sortDesc)

	updateBoardRows(lbModel:FindFirstChild("Board_Richest") :: BasePart?, richest)
	updateBoardRows(lbModel:FindFirstChild("Board_Income") :: BasePart?, topIncome)
	updateBoardRows(lbModel:FindFirstChild("Board_Rebirths") :: BasePart?, topRebirth)

	local podiums = lbModel:FindFirstChild("Top3Podiums")
	if podiums then
		for rank = 1, 3 do
			updatePodiumStatue(podiums, rank, richest[rank])
		end
	end
end

function Leaderboard3D.Initialize()
	if initialized then return end
	initialized = true

	Leaderboard3D.Refresh()

	Players.PlayerAdded:Connect(function()
		task.delay(1.5, Leaderboard3D.Refresh)
	end)
	Players.PlayerRemoving:Connect(function()
		task.delay(0.5, Leaderboard3D.Refresh)
	end)

	if RunService:IsRunning() then
		task.spawn(function()
			while initialized do
				task.wait(5)
				Leaderboard3D.Refresh()
			end
		end)
	end

	print("[Leaderboard3D] Visual 3D Leaderboard & Top-3 Podiums initialized")
end

return Leaderboard3D
