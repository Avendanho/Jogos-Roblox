--!strict
-- Leaderboards: Global and friend leaderboards

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)

local Leaderboards = {}
Leaderboards.__index = Leaderboards

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function Leaderboards.new()
    local self = setmetatable({}, Leaderboards)
    self.screenGui = nil
    self.isVisible = false
    self.currentLeaderboard = "money"
    self.currentScope = "global"
    self.leaderboardData = {}
    self.myRank = nil
    return self
end

function Leaderboards:Initialize()
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "Leaderboards"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 15
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    self:CreateBackground()
    self:CreateHeader()
    self:CreateLeaderboardTabs()
    self:CreateScopeTabs()
    self:CreateLeaderboardList()
    self:CreateMyRankPanel()

    RemoteGateway.OnClientEvent("LeaderboardsOpened", function()
        self:Show()
    end)

    RemoteGateway.OnClientEvent("LeaderboardsClosed", function()
        self:Hide()
    end)

    RemoteGateway.OnClientEvent("LeaderboardDataUpdated", function(data: { [string]: any })
        self:UpdateLeaderboardData(data)
    end)

    return self
end

function Leaderboards:CreateBackground()
    local colors = UIComponents.GetColors()

    local bg = Instance.new("Frame")
    bg.Name = "Background"
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = colors.backgroundPrimary
    bg.BackgroundTransparency = 0.1
    bg.BorderSizePixel = 0
    bg.ZIndex = 15
    bg.Parent = self.screenGui

    local clickDetector = Instance.new("TextButton")
    clickDetector.Name = "ClickDetector"
    clickDetector.Size = UDim2.new(1, 0, 1, 0)
    clickDetector.BackgroundTransparency = 1
    clickDetector.Text = ""
    clickDetector.ZIndex = 15
    clickDetector.MouseButton1Click:Connect(function()
        self:Hide()
    end)
    clickDetector.Parent = bg
end

function Leaderboards:CreateHeader()
    local colors = UIComponents.GetColors()

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, -40, 0, 80)
    header.Position = UDim2.new(0, 20, 0, 20)
    header.BackgroundTransparency = 1
    header.ZIndex = 20
    header.Parent = self.screenGui

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 16)
    layout.Parent = header

    local title = Instance.new("TextLabel")
    title.Text = UIComponents.L("leaderboards.title")
    title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    title.TextSize = 32
    title.TextColor3 = colors.textPrimary
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(0, 300, 1, 0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- Season info
    self.seasonFrame = Instance.new("Frame")
    self.seasonFrame.Name = "SeasonFrame"
    self.seasonFrame.Size = UDim2.new(1, -350, 1, 0)
    self.seasonFrame.BackgroundTransparency = 1
    self.seasonFrame.Parent = header

    local seasonLayout = Instance.new("UIListLayout")
    seasonLayout.FillDirection = Enum.FillDirection.Horizontal
    seasonLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    seasonLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    seasonLayout.Padding = UDim.new(0, 16)
    seasonLayout.Parent = self.seasonFrame

    self.seasonLabel = Instance.new("TextLabel")
    self.seasonLabel.Name = "SeasonLabel"
    self.seasonLabel.Text = UIComponents.L("leaderboards.season", { season = 1 })
    self.seasonLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.seasonLabel.TextSize = 16
    self.seasonLabel.TextColor3 = colors.warning
    self.seasonLabel.BackgroundTransparency = 1
    self.seasonLabel.Size = UDim2.new(0, 150, 1, 0)
    self.seasonLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.seasonLabel.Parent = self.seasonFrame

    self.timeRemaining = Instance.new("TextLabel")
    self.timeRemaining.Name = "TimeRemaining"
    self.timeRemaining.Text = ""
    self.timeRemaining.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    self.timeRemaining.TextSize = 14
    self.timeRemaining.TextColor3 = colors.textSecondary
    self.timeRemaining.BackgroundTransparency = 1
    self.timeRemaining.Size = UDim2.new(0, 120, 1, 0)
    self.timeRemaining.TextXAlignment = Enum.TextXAlignment.Right
    self.timeRemaining.Parent = self.seasonFrame
end

function Leaderboards:CreateLeaderboardTabs()
    local tabFrame = Instance.new("Frame")
    tabFrame.Name = "LeaderboardTabs"
    tabFrame.Size = UDim2.new(1, -40, 0, 50)
    tabFrame.Position = UDim2.new(0, 20, 0, 110)
    tabFrame.BackgroundTransparency = 1
    tabFrame.ZIndex = 20
    tabFrame.Parent = self.screenGui

    local tabs = {
        { id = "money", label = UIComponents.L("leaderboards.tab_money"), icon = "💰" },
        { id = "level", label = UIComponents.L("leaderboards.tab_level"), icon = "⭐" },
        { id = "foods_delivered", label = UIComponents.L("leaderboards.tab_delivered"), icon = "📦" },
        { id = "pets_collected", label = UIComponents.L("leaderboards.tab_pets"), icon = "🐾" },
        { id = "restaurant_tier", label = UIComponents.L("leaderboards.tab_restaurant"), icon = "🏪" },
        { id = "streak", label = UIComponents.L("leaderboards.tab_streak"), icon = "🔥" },
    }

    UIComponents.CreateTabBar({
        tabs = tabs,
        selectedId = self.currentLeaderboard,
        onTabChanged = function(id)
            self.currentLeaderboard = id
            self:RefreshLeaderboard()
        end,
        size = UDim2.new(1, 0, 1, 0),
        parent = tabFrame,
    })
end

function Leaderboards:CreateScopeTabs()
    local scopeFrame = Instance.new("Frame")
    scopeFrame.Name = "ScopeTabs"
    scopeFrame.Size = UDim2.new(1, -40, 0, 40)
    scopeFrame.Position = UDim2.new(0, 20, 0, 170)
    scopeFrame.BackgroundTransparency = 1
    scopeFrame.ZIndex = 20
    scopeFrame.Parent = self.screenGui

    local scopes = {
        { id = "global", label = UIComponents.L("leaderboards.scope_global") },
        { id = "friends", label = UIComponents.L("leaderboards.scope_friends") },
        { id = "server", label = UIComponents.L("leaderboards.scope_server") },
    }

    UIComponents.CreateTabBar({
        tabs = scopes,
        selectedId = self.currentScope,
        onTabChanged = function(id)
            self.currentScope = id
            self:RefreshLeaderboard()
        end,
        size = UDim2.new(1, 0, 1, 0),
        parent = scopeFrame,
    })
end

function Leaderboards:CreateLeaderboardList()
    local colors = UIComponents.GetColors()

    local listFrame = Instance.new("Frame")
    listFrame.Name = "ListFrame"
    listFrame.Size = UDim2.new(1, -40, 1, -300)
    listFrame.Position = UDim2.new(0, 20, 0, 220)
    listFrame.BackgroundColor3 = colors.backgroundCard
    listFrame.BackgroundTransparency = 0.3
    listFrame.ZIndex = 18
    listFrame.Parent = self.screenGui

    UIComponents.applyCorner(listFrame, "lg")
    UIComponents.applyStroke(listFrame, colors.borderLight, 1, 0.5)

    -- Header row
    local headerRow = Instance.new("Frame")
    headerRow.Name = "HeaderRow"
    headerRow.Size = UDim2.new(1, 0, 0, 40)
    headerRow.BackgroundColor3 = colors.neutral800
    headerRow.BackgroundTransparency = 0.5
    headerRow.BorderSizePixel = 0
    headerRow.Parent = listFrame

    UIComponents.applyCorner(headerRow, "md")

    UIComponents.applyPadding(headerRow, "sm")

    local headerLayout = Instance.new("UIListLayout")
    headerLayout.FillDirection = Enum.FillDirection.Horizontal
    headerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    headerLayout.Parent = headerRow

    local headers = {
        { key = "rank", width = 0.08, label = "#" },
        { key = "player", width = 0.35, label = UIComponents.L("leaderboards.player") },
        { key = "value", width = 0.25, label = UIComponents.L("leaderboards.value") },
        { key = "level", width = 0.12, label = UIComponents.L("leaderboards.level") },
        { key = "tier", width = 0.12, label = UIComponents.L("leaderboards.tier") },
        { key = "action", width = 0.08, label = "" },
    }

    for _, h in ipairs(headers) do
        local label = Instance.new("TextLabel")
        label.Text = h.label
        label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        label.TextSize = 13
        label.TextColor3 = colors.textSecondary
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(h.width, 0, 1, 0)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = headerRow
    end

    -- Scrolling list
    self.listScroll = Instance.new("ScrollingFrame")
    self.listScroll.Name = "ListScroll"
    self.listScroll.Size = UDim2.new(1, 0, 1, -40)
    self.listScroll.Position = UDim2.new(0, 0, 0, 40)
    self.listScroll.BackgroundTransparency = 1
    self.listScroll.BorderSizePixel = 0
    self.listScroll.ScrollBarThickness = 6
    self.listScroll.ScrollBarImageColor3 = colors.primary
    self.listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.listScroll.Parent = listFrame

    UIComponents.applyPadding(self.listScroll, "md")

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 4)
    listLayout.Parent = self.listScroll
end

function Leaderboards:CreateMyRankPanel()
    local colors = UIComponents.GetColors()

    local panel = Instance.new("Frame")
    panel.Name = "MyRankPanel"
    panel.Size = UDim2.new(1, -40, 0, 80)
    panel.Position = UDim2.new(0, 20, 1, -100)
    panel.BackgroundColor3 = colors.primary
    panel.BackgroundTransparency = 0.1
    panel.ZIndex = 18
    panel.Parent = self.screenGui

    UIComponents.applyCorner(panel, "lg")
    UIComponents.applyStroke(panel, colors.primary, 2)

    UIComponents.applyPadding(panel, "md")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 24)
    layout.Parent = panel

    -- My rank
    local rankFrame = Instance.new("Frame")
    rankFrame.Size = UDim2.new(0, 100, 1, 0)
    rankFrame.BackgroundTransparency = 1
    rankFrame.Parent = panel

    local rankLayout = Instance.new("UIListLayout")
    rankLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    rankLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    rankLayout.Parent = rankFrame

    self.myRankLabel = Instance.new("TextLabel")
    self.myRankLabel.Name = "MyRank"
    self.myRankLabel.Text = "#--"
    self.myRankLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.myRankLabel.TextSize = 36
    self.myRankLabel.TextColor3 = colors.textInverse
    self.myRankLabel.BackgroundTransparency = 1
    self.myRankLabel.Size = UDim2.new(1, 0, 0, 44)
    self.myRankLabel.TextXAlignment = Enum.TextXAlignment.Center
    self.myRankLabel.Parent = rankFrame

    local rankText = Instance.new("TextLabel")
    rankText.Text = UIComponents.L("leaderboards.your_rank")
    rankText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    rankText.TextSize = 12
    rankText.TextColor3 = colors.textInverse
    rankText.BackgroundTransparency = 1
    rankText.Size = UDim2.new(1, 0, 0, 16)
    rankText.TextXAlignment = Enum.TextXAlignment.Center
    rankText.Parent = rankFrame

    -- Divider
    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(0, 1, 0, 50)
    divider.BackgroundColor3 = colors.textInverse
    divider.BackgroundTransparency = 0.5
    divider.BorderSizePixel = 0
    divider.Parent = panel

    -- My stats
    local statsFrame = Instance.new("Frame")
    statsFrame.Size = UDim2.new(1, -150, 1, 0)
    statsFrame.BackgroundTransparency = 1
    statsFrame.Parent = panel

    local statsLayout = Instance.new("UIListLayout")
    statsLayout.FillDirection = Enum.FillDirection.Horizontal
    statsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    statsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    statsLayout.Padding = UDim.new(0, 32)
    statsLayout.Parent = statsFrame

    self.myStatLabels = {}
    local statKeys = { "value", "level", "tier", "streak" }
    for _, key in ipairs(statKeys) do
        local statFrame = Instance.new("Frame")
        statFrame.Size = UDim2.new(0, 80, 1, 0)
        statFrame.BackgroundTransparency = 1
        statFrame.Parent = statsFrame

        local sLayout = Instance.new("UIListLayout")
        sLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        sLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        sLayout.Padding = UDim.new(0, 4)
        sLayout.Parent = statFrame

        local value = Instance.new("TextLabel")
        value.Name = "Value"
        value.Text = "--"
        value.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        value.TextSize = 20
        value.TextColor3 = colors.textInverse
        value.BackgroundTransparency = 1
        value.Size = UDim2.new(1, 0, 0, 28)
        value.TextXAlignment = Enum.TextXAlignment.Center
        value.Parent = statFrame

        local label = Instance.new("TextLabel")
        label.Text = UIComponents.L("leaderboards.my_" .. key)
        label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        label.TextSize = 11
        label.TextColor3 = colors.textInverse
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, 0, 0, 14)
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.Parent = statFrame

        self.myStatLabels[key] = value
    end
end

function Leaderboards:UpdateLeaderboardData(data: { [string]: any })
    self.leaderboardData = data.entries or {}
    self.myRank = data.myRank
    self:RenderLeaderboard()
    self:UpdateMyRank()
end

function Leaderboards:RefreshLeaderboard()
    RemoteGateway.FireServer("RequestLeaderboard", {
        type = self.currentLeaderboard,
        scope = self.currentScope,
    })
end

function Leaderboards:RenderLeaderboard()
    -- Clear
    for _, child in ipairs(self.listScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    local colors = UIComponents.GetColors()

    for i, entry in ipairs(self.leaderboardData) do
        local row = self:CreateLeaderboardRow(entry, i)
        row.Parent = self.listScroll
    end
end

function Leaderboards:CreateLeaderboardRow(entry: { [string]: any }, rank: number): Frame
    local colors = UIComponents.GetColors()
    local isMe = entry.userId == player.UserId

    local row = Instance.new("Frame")
    row.Name = "Row_" .. rank
    row.Size = UDim2.new(1, 0, 0, 50)
    row.BackgroundColor3 = isMe and colors.primary or colors.backgroundCard
    row.BackgroundTransparency = isMe and 0.2 or 0.5
    UIComponents.applyCorner(row, "md")
    UIComponents.applyStroke(row, isMe and colors.primary or colors.borderLight, isMe and 2 or 1, 0.5)

    UIComponents.applyPadding(row, "sm")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Parent = row

    -- Rank
    local rankLabel = Instance.new("TextLabel")
    rankLabel.Text = self:GetRankDisplay(rank)
    rankLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    rankLabel.TextSize = 18
    rankLabel.TextColor3 = isMe and colors.textInverse or (rank <= 3 and self:GetRankColor(rank) or colors.textPrimary)
    rankLabel.BackgroundTransparency = 1
    rankLabel.Size = UDim2.new(0.08, 0, 1, 0)
    rankLabel.TextXAlignment = Enum.TextXAlignment.Center
    rankLabel.Parent = row

    -- Player
    local playerFrame = Instance.new("Frame")
    playerFrame.Size = UDim2.new(0.35, 0, 1, 0)
    playerFrame.BackgroundTransparency = 1
    playerFrame.Parent = row

    local pLayout = Instance.new("UIListLayout")
    pLayout.FillDirection = Enum.FillDirection.Horizontal
    pLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    pLayout.Padding = UDim.new(0, 8)
    pLayout.Parent = playerFrame

    local avatar = Instance.new("ImageLabel")
    avatar.Image = entry.avatar or "rbxassetid://0"
    avatar.Size = UDim2.new(0, 32, 0, 32)
    avatar.BackgroundTransparency = 1
    UIComponents.applyCorner(avatar, "full")
    avatar.Parent = playerFrame

    local name = Instance.new("TextLabel")
    name.Text = entry.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    name.TextSize = 14
    name.TextColor3 = isMe and colors.textInverse or colors.textPrimary
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, -45, 1, 0)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextTruncate = Enum.TextTruncate.AtEnd
    name.Parent = playerFrame

    -- Value
    local value = Instance.new("TextLabel")
    value.Text = self:FormatLeaderboardValue(entry.value)
    value.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    value.TextSize = 14
    value.TextColor3 = isMe and colors.textInverse or colors.textPrimary
    value.BackgroundTransparency = 1
    value.Size = UDim2.new(0.25, 0, 1, 0)
    value.TextXAlignment = Enum.TextXAlignment.Left
    value.Parent = row

    -- Level
    local level = Instance.new("TextLabel")
    level.Text = "Lv." .. (entry.level or 1)
    level.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    level.TextSize = 13
    level.TextColor3 = isMe and colors.textInverse or colors.textSecondary
    level.BackgroundTransparency = 1
    level.Size = UDim2.new(0.12, 0, 1, 0)
    level.TextXAlignment = Enum.TextXAlignment.Center
    level.Parent = row

    -- Tier
    local tier = Instance.new("TextLabel")
    tier.Text = entry.tierName or "—"
    tier.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    tier.TextSize = 12
    tier.TextColor3 = isMe and colors.textInverse or colors.warning
    tier.BackgroundTransparency = 1
    tier.Size = UDim2.new(0.12, 0, 1, 0)
    tier.TextXAlignment = Enum.TextXAlignment.Center
    tier.Parent = row

    -- Action (view profile)
    local actionBtn = Instance.new("TextButton")
    actionBtn.Text = "👁"
    actionBtn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    actionBtn.TextSize = 16
    actionBtn.TextColor3 = isMe and colors.textInverse or colors.textSecondary
    actionBtn.BackgroundTransparency = 1
    actionBtn.Size = UDim2.new(0.08, 0, 1, 0)
    actionBtn.Parent = row

    actionBtn.MouseButton1Click:Connect(function()
        RemoteGateway.FireServer("ViewProfile", entry.userId)
    end)

    return row
end

function Leaderboards:GetRankDisplay(rank: number): string
    if rank == 1 then return "🥇"
    elseif rank == 2 then return "🥈"
    elseif rank == 3 then return "🥉"
    else return "#" .. rank end
end

function Leaderboards:GetRankColor(rank: number): Color3
    local colors = {
        [1] = Color3.fromRGB(255, 215, 0),   -- Gold
        [2] = Color3.fromRGB(192, 192, 192), -- Silver
        [3] = Color3.fromRGB(205, 127, 50),  -- Bronze
    }
    return colors[rank] or Color3.fromRGB(255, 255, 255)
end

function Leaderboards:FormatLeaderboardValue(value: number): string
    if self.currentLeaderboard == "money" then
        return UIComponents.FormatNumber(value) .. " 💰"
    elseif self.currentLeaderboard == "level" then
        return "Lv." .. value
    elseif self.currentLeaderboard == "streak" then
        return value .. " 🔥"
    else
        return UIComponents.FormatNumber(value)
    end
end

function Leaderboards:UpdateMyRank()
    if not self.myRank then return end

    self.myRankLabel.Text = self:GetRankDisplay(self.myRank.rank)

    for key, label in pairs(self.myStatLabels) do
        if self.myRank[key] then
            label.Text = self:FormatLeaderboardValue(self.myRank[key])
        end
    end
end

function Leaderboards:Show()
    if self.isVisible then return end
    self.isVisible = true
    self.screenGui.Enabled = true

    self:RefreshLeaderboard()
end

function Leaderboards:Hide()
    if not self.isVisible then return end
    self.isVisible = false
    self.screenGui.Enabled = false
end

function Leaderboards:Destroy()
    if self.screenGui then
        self.screenGui:Destroy()
    end
end

return Leaderboards