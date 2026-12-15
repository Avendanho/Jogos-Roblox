--!strict
-- RestaurantUI: Restaurant tycoon management screen

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)
local RestaurantTycoon = require(ReplicatedStorage.shared.Components.RestaurantHelpers)

local RestaurantUI = {}
RestaurantUI.__index = RestaurantUI

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function RestaurantUI.new()
    local self = setmetatable({}, RestaurantUI)
    self.screenGui = nil
    self.isVisible = false
    self.currentTab = "overview"
    self.restaurantData = nil
    self.selectedSlot = nil
    return self
end

function RestaurantUI:Initialize()
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "RestaurantUI"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 15
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    self:CreateBackground()
    self:CreateHeader()
    self:CreateTabBar()
    self:CreateOverviewTab()
    self:CreateLayoutTab()
    self:CreateUpgradesTab()
    self:CreateStaffTab()
    self:CreateFinancesTab()

    RemoteGateway.OnClientEvent("RestaurantUIOpened", function()
        self:Show()
    end)

    RemoteGateway.OnClientEvent("RestaurantUIClosed", function()
        self:Hide()
    end)

    RemoteGateway.OnClientEvent("RestaurantDataUpdated", function(data: { [string]: any })
        self:UpdateRestaurantData(data)
    end)

    return self
end

function RestaurantUI:CreateBackground()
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

function RestaurantUI:CreateHeader()
    local colors = UIComponents.GetColors()

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, -40, 0, 100)
    header.Position = UDim2.new(0, 20, 0, 20)
    header.BackgroundTransparency = 1
    header.ZIndex = 20
    header.Parent = self.screenGui

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 16)
    layout.Parent = header

    -- Restaurant name and tier
    local infoFrame = Instance.new("Frame")
    infoFrame.Name = "InfoFrame"
    infoFrame.Size = UDim2.new(0, 400, 1, 0)
    infoFrame.BackgroundTransparency = 1
    infoFrame.Parent = header

    local infoLayout = Instance.new("UIListLayout")
    infoLayout.Padding = UDim.new(0, 4)
    infoLayout.Parent = infoFrame

    self.restaurantName = Instance.new("TextLabel")
    self.restaurantName.Name = "RestaurantName"
    self.restaurantName.Text = UIComponents.L("restaurant.name")
    self.restaurantName.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.restaurantName.TextSize = 28
    self.restaurantName.TextColor3 = colors.textPrimary
    self.restaurantName.BackgroundTransparency = 1
    self.restaurantName.Size = UDim2.new(1, 0, 0, 36)
    self.restaurantName.TextXAlignment = Enum.TextXAlignment.Left
    self.restaurantName.Parent = infoFrame

    self.restaurantTier = Instance.new("TextLabel")
    self.restaurantTier.Name = "RestaurantTier"
    self.restaurantTier.Text = UIComponents.L("restaurant.tier", { tier = 1, name = "Barraquinha" })
    self.restaurantTier.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.restaurantTier.TextSize = 16
    self.restaurantTier.TextColor3 = colors.primary
    self.restaurantTier.BackgroundTransparency = 1
    self.restaurantTier.Size = UDim2.new(1, 0, 0, 24)
    self.restaurantTier.TextXAlignment = Enum.TextXAlignment.Left
    self.restaurantTier.Parent = infoFrame

    -- Income rate
    self.incomeRate = Instance.new("TextLabel")
    self.incomeRate.Name = "IncomeRate"
    self.incomeRate.Text = UIComponents.L("restaurant.income_rate", { rate = "0" })
    self.incomeRate.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.incomeRate.TextSize = 18
    self.incomeRate.TextColor3 = colors.success
    self.incomeRate.BackgroundTransparency = 1
    self.incomeRate.Size = UDim2.new(1, 0, 0, 24)
    self.incomeRate.TextXAlignment = Enum.TextXAlignment.Left
    self.incomeRate.Parent = infoFrame

    -- Stats summary
    local statsFrame = Instance.new("Frame")
    statsFrame.Name = "StatsFrame"
    statsFrame.Size = UDim2.new(1, -450, 1, 0)
    statsFrame.BackgroundTransparency = 1
    statsFrame.Parent = header

    local statsLayout = Instance.new("UIListLayout")
    statsLayout.FillDirection = Enum.FillDirection.Horizontal
    statsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    statsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    statsLayout.Padding = UDim.new(0, 24)
    statsLayout.Parent = statsFrame

    -- Customers
    self.customersLabel = Instance.new("TextLabel")
    self.customersLabel.Name = "CustomersLabel"
    self.customersLabel.Text = UIComponents.L("restaurant.customers", { current = 0, max = 0 })
    self.customersLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.customersLabel.TextSize = 16
    self.customersLabel.TextColor3 = colors.textSecondary
    self.customersLabel.BackgroundTransparency = 1
    self.customersLabel.Size = UDim2.new(0, 150, 1, 0)
    self.customersLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.customersLabel.Parent = statsFrame

    -- Reputation
    self.reputationLabel = Instance.new("TextLabel")
    self.reputationLabel.Name = "ReputationLabel"
    self.reputationLabel.Text = UIComponents.L("restaurant.reputation", { value = 0 })
    self.reputationLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.reputationLabel.TextSize = 16
    self.reputationLabel.TextColor3 = colors.warning
    self.reputationLabel.BackgroundTransparency = 1
    self.reputationLabel.Size = UDim2.new(0, 150, 1, 0)
    self.reputationLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.reputationLabel.Parent = statsFrame

    -- Prestige level
    self.prestigeLabel = Instance.new("TextLabel")
    self.prestigeLabel.Name = "PrestigeLabel"
    self.prestigeLabel.Text = UIComponents.L("restaurant.prestige", { level = 0 })
    self.prestigeLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.prestigeLabel.TextSize = 16
    self.prestigeLabel.TextColor3 = colors.primary
    self.prestigeLabel.BackgroundTransparency = 1
    self.prestigeLabel.Size = UDim2.new(0, 120, 1, 0)
    self.prestigeLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.prestigeLabel.Parent = statsFrame
end

function RestaurantUI:CreateTabBar()
    local tabFrame = Instance.new("Frame")
    tabFrame.Name = "TabBar"
    tabFrame.Size = UDim2.new(1, -40, 0, 50)
    tabFrame.Position = UDim2.new(0, 20, 0, 130)
    tabFrame.BackgroundTransparency = 1
    tabFrame.ZIndex = 20
    tabFrame.Parent = self.screenGui

    local tabs = {
        { id = "overview", label = UIComponents.L("restaurant.tab_overview"), icon = "📊" },
        { id = "layout", label = UIComponents.L("restaurant.tab_layout"), icon = "🗺️" },
        { id = "upgrades", label = UIComponents.L("restaurant.tab_upgrades"), icon = "⬆️" },
        { id = "staff", label = UIComponents.L("restaurant.tab_staff"), icon = "👥" },
        { id = "finances", label = UIComponents.L("restaurant.tab_finances"), icon = "💰" },
    }

    UIComponents.CreateTabBar({
        tabs = tabs,
        selectedId = self.currentTab,
        onTabChanged = function(id)
            self.currentTab = id
            self:SwitchTab(id)
        end,
        size = UDim2.new(1, 0, 1, 0),
        parent = tabFrame,
    })
end

function RestaurantUI:CreateOverviewTab()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "OverviewTab"
    frame.Size = UDim2.new(1, -40, 1, -200)
    frame.Position = UDim2.new(0, 20, 0, 190)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = true
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    -- Income chart placeholder
    local chartFrame = Instance.new("Frame")
    chartFrame.Name = "IncomeChart"
    chartFrame.Size = UDim2.new(1, 0, 0, 200)
    chartFrame.BackgroundColor3 = colors.backgroundPrimary
    chartFrame.BackgroundTransparency = 0.5
    UIComponents.applyCorner(chartFrame, "md")
    chartFrame.Parent = frame

    local chartLabel = Instance.new("TextLabel")
    chartLabel.Text = UIComponents.L("restaurant.income_chart_placeholder")
    chartLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    chartLabel.TextSize = 16
    chartLabel.TextColor3 = colors.textTertiary
    chartLabel.BackgroundTransparency = 1
    chartLabel.Size = UDim2.new(1, 0, 1, 0)
    chartLabel.TextXAlignment = Enum.TextXAlignment.Center
    chartLabel.TextYAlignment = Enum.TextYAlignment.Center
    chartLabel.Parent = chartFrame

    -- Quick stats grid
    local statsGrid = Instance.new("Frame")
    statsGrid.Name = "StatsGrid"
    statsGrid.Size = UDim2.new(1, 0, 0, 150)
    statsGrid.Position = UDim2.new(0, 0, 0, 220)
    statsGrid.BackgroundTransparency = 1
    statsGrid.Parent = frame

    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0.25, -12, 1, 0)
    gridLayout.CellPadding = UDim2.new(0, 16, 0, 0)
    gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    gridLayout.Parent = statsGrid

    self.overviewStatCards = {}
    local statNames = {
        { key = "totalIncome", label = UIComponents.L("restaurant.total_income"), icon = "💰", color = colors.success },
        { key = "totalCustomers", label = UIComponents.L("restaurant.total_customers"), icon = "👥", color = colors.primary },
        { key = "avgRating", label = UIComponents.L("restaurant.avg_rating"), icon = "⭐", color = colors.warning },
        { key = "uptime", label = UIComponents.L("restaurant.uptime"), icon = "⏱️", color = colors.info },
    }

    for i, stat in ipairs(statNames) do
        local card = self:CreateStatCard(stat.label, "0", stat.icon, stat.color)
        card.LayoutOrder = i
        card.Parent = statsGrid
        self.overviewStatCards[stat.key] = card
    end

    -- Recent activity
    local activityFrame = Instance.new("Frame")
    activityFrame.Name = "ActivityFrame"
    activityFrame.Size = UDim2.new(1, 0, 1, -390)
    activityFrame.Position = UDim2.new(0, 0, 0, 390)
    activityFrame.BackgroundTransparency = 1
    activityFrame.Parent = frame

    local activityTitle = Instance.new("TextLabel")
    activityTitle.Text = UIComponents.L("restaurant.recent_activity")
    activityTitle.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    activityTitle.TextSize = 18
    activityTitle.TextColor3 = colors.textPrimary
    activityTitle.BackgroundTransparency = 1
    activityTitle.Size = UDim2.new(1, 0, 0, 30)
    activityTitle.TextXAlignment = Enum.TextXAlignment.Left
    activityTitle.Parent = activityFrame

    self.activityList = Instance.new("ScrollingFrame")
    self.activityList.Name = "ActivityList"
    self.activityList.Size = UDim2.new(1, 0, 1, -40)
    self.activityList.Position = UDim2.new(0, 0, 0, 40)
    self.activityList.BackgroundTransparency = 1
    self.activityList.BorderSizePixel = 0
    self.activityList.ScrollBarThickness = 6
    self.activityList.ScrollBarImageColor3 = colors.primary
    self.activityList.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.activityList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.activityList.Parent = activityFrame

    local activityLayout = Instance.new("UIListLayout")
    activityLayout.Padding = UDim.new(0, 8)
    activityLayout.Parent = self.activityList

    self.overviewTab = frame
end

function RestaurantUI:CreateStatCard(label: string, value: string, icon: string, color: Color3): Frame
    local colors = UIComponents.GetColors()

    local card = Instance.new("Frame")
    card.Size = UDim2.new(0, 150, 0, 150)
    card.BackgroundColor3 = colors.backgroundCard
    card.BackgroundTransparency = 0.5
    UIComponents.applyCorner(card, "md")
    UIComponents.applyStroke(card, color, 1, 0.3)

    UIComponents.applyPadding(card, "md")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 12)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Parent = card

    local iconLabel = Instance.new("TextLabel")
    iconLabel.Text = icon
    iconLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    iconLabel.TextSize = 32
    iconLabel.TextColor3 = color
    iconLabel.BackgroundTransparency = 1
    iconLabel.Size = UDim2.new(1, 0, 0, 40)
    iconLabel.TextXAlignment = Enum.TextXAlignment.Center
    iconLabel.Parent = card

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Name = "Value"
    valueLabel.Text = value
    valueLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    valueLabel.TextSize = 28
    valueLabel.TextColor3 = colors.textPrimary
    valueLabel.BackgroundTransparency = 1
    valueLabel.Size = UDim2.new(1, 0, 0, 36)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Center
    valueLabel.Parent = card

    local labelLabel = Instance.new("TextLabel")
    labelLabel.Text = label
    labelLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    labelLabel.TextSize = 12
    labelLabel.TextColor3 = colors.textSecondary
    labelLabel.BackgroundTransparency = 1
    labelLabel.Size = UDim2.new(1, 0, 0, 20)
    labelLabel.TextXAlignment = Enum.TextXAlignment.Center
    labelLabel.TextWrapped = true
    labelLabel.Parent = card

    return card
end

function RestaurantUI:CreateLayoutTab()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "LayoutTab"
    frame.Size = UDim2.new(1, -40, 1, -200)
    frame.Position = UDim2.new(0, 20, 0, 190)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    -- Restaurant floor plan
    self.floorPlan = Instance.new("Frame")
    self.floorPlan.Name = "FloorPlan"
    self.floorPlan.Size = UDim2.new(0.7, -20, 1, 0)
    self.floorPlan.BackgroundColor3 = colors.backgroundPrimary
    self.floorPlan.BackgroundTransparency = 0.5
    UIComponents.applyCorner(self.floorPlan, "md")
    self.floorPlan.Parent = frame

    -- Grid overlay for slots
    self.slotsGrid = Instance.new("Frame")
    self.slotsGrid.Name = "SlotsGrid"
    self.slotsGrid.Size = UDim2.new(1, 0, 1, 0)
    self.slotsGrid.BackgroundTransparency = 1
    self.slotsGrid.Parent = self.floorPlan

    -- Side panel: available items
    local sidePanel = Instance.new("Frame")
    sidePanel.Name = "SidePanel"
    sidePanel.Size = UDim2.new(0.3, 0, 1, 0)
    sidePanel.Position = UDim2.new(0.7, 20, 0, 0)
    sidePanel.BackgroundColor3 = colors.backgroundCard
    sidePanel.BackgroundTransparency = 0.5
    UIComponents.applyCorner(sidePanel, "md")
    sidePanel.Parent = frame

    UIComponents.applyPadding(sidePanel, "md")

    local sideLayout = Instance.new("UIListLayout")
    sideLayout.Padding = UDim.new(0, 16)
    sideLayout.Parent = sidePanel

    local sideTitle = Instance.new("TextLabel")
    sideTitle.Text = UIComponents.L("restaurant.available_items")
    sideTitle.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    sideTitle.TextSize = 18
    sideTitle.TextColor3 = colors.textPrimary
    sideTitle.BackgroundTransparency = 1
    sideTitle.Size = UDim2.new(1, 0, 0, 30)
    sideTitle.TextXAlignment = Enum.TextXAlignment.Left
    sideTitle.Parent = sidePanel

    -- Item categories
    self.layoutCategories = Instance.new("Frame")
    self.layoutCategories.Name = "Categories"
    self.layoutCategories.Size = UDim2.new(1, 0, 1, -50)
    self.layoutCategories.BackgroundTransparency = 1
    self.layoutCategories.Parent = sidePanel

    local catLayout = Instance.new("UIListLayout")
    catLayout.Padding = UDim.new(0, 12)
    catLayout.Parent = self.layoutCategories

    self.layoutTab = frame
end

function RestaurantUI:CreateUpgradesTab()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "UpgradesTab"
    frame.Size = UDim2.new(1, -40, 1, -200)
    frame.Position = UDim2.new(0, 20, 0, 190)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    -- Upgrades list
    self.upgradesScroll = Instance.new("ScrollingFrame")
    self.upgradesScroll.Name = "UpgradesScroll"
    self.upgradesScroll.Size = UDim2.new(1, 0, 1, 0)
    self.upgradesScroll.BackgroundTransparency = 1
    self.upgradesScroll.BorderSizePixel = 0
    self.upgradesScroll.ScrollBarThickness = 6
    self.upgradesScroll.ScrollBarImageColor3 = colors.primary
    self.upgradesScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.upgradesScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.upgradesScroll.Parent = frame

    UIComponents.applyPadding(self.upgradesScroll, "md")

    local upgradesLayout = Instance.new("UIListLayout")
    upgradesLayout.Padding = UDim.new(0, 12)
    upgradesLayout.Parent = self.upgradesScroll

    self.upgradesTab = frame
end

function RestaurantUI:CreateStaffTab()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "StaffTab"
    frame.Size = UDim2.new(1, -40, 1, -200)
    frame.Position = UDim2.new(0, 20, 0, 190)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    -- Staff list
    self.staffScroll = Instance.new("ScrollingFrame")
    self.staffScroll.Name = "StaffScroll"
    self.staffScroll.Size = UDim2.new(1, 0, 1, 0)
    self.staffScroll.BackgroundTransparency = 1
    self.staffScroll.BorderSizePixel = 0
    self.staffScroll.ScrollBarThickness = 6
    self.staffScroll.ScrollBarImageColor3 = colors.primary
    self.staffScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.staffScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.staffScroll.Parent = frame

    UIComponents.applyPadding(self.staffScroll, "md")

    local staffLayout = Instance.new("UIListLayout")
    staffLayout.Padding = UDim.new(0, 12)
    staffLayout.Parent = self.staffScroll

    -- Hire button
    self.hireBtn = UIComponents.CreateButton({
        text = UIComponents.L("restaurant.hire_staff"),
        variant = "primary",
        sizeVariant = "lg",
        size = UDim2.new(1, 0, 0, 50),
        onClick = function()
            self:ShowHireModal()
        end,
        parent = self.staffScroll,
    })

    self.staffTab = frame
end

function RestaurantUI:CreateFinancesTab()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "FinancesTab"
    frame.Size = UDim2.new(1, -40, 1, -200)
    frame.Position = UDim2.new(0, 20, 0, 190)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    -- Financial summary
    local summaryFrame = Instance.new("Frame")
    summaryFrame.Name = "SummaryFrame"
    summaryFrame.Size = UDim2.new(1, 0, 0, 120)
    summaryFrame.BackgroundTransparency = 1
    summaryFrame.Parent = frame

    local summaryLayout = Instance.new("UIGridLayout")
    summaryLayout.CellSize = UDim2.new(0.33, -16, 1, 0)
    summaryLayout.CellPadding = UDim2.new(0, 16, 0, 0)
    summaryLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    summaryLayout.Parent = summaryFrame

    self.financeCards = {}
    local financeStats = {
        { key = "balance", label = UIComponents.L("restaurant.balance"), icon = "💰", color = colors.success },
        { key = "dailyIncome", label = UIComponents.L("restaurant.daily_income"), icon = "📈", color = colors.primary },
        { key = "dailyExpenses", label = UIComponents.L("restaurant.daily_expenses"), icon = "📉", color = colors.error },
    }

    for i, stat in ipairs(financeStats) do
        local card = self:CreateStatCard(stat.label, "0", stat.icon, stat.color)
        card.LayoutOrder = i
        card.Parent = summaryFrame
        self.financeCards[stat.key] = card
    end

    -- Transaction history
    local historyFrame = Instance.new("Frame")
    historyFrame.Name = "HistoryFrame"
    historyFrame.Size = UDim2.new(1, 0, 1, -140)
    historyFrame.Position = UDim2.new(0, 0, 0, 140)
    historyFrame.BackgroundTransparency = 1
    historyFrame.Parent = frame

    local historyTitle = Instance.new("TextLabel")
    historyTitle.Text = UIComponents.L("restaurant.transaction_history")
    historyTitle.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    historyTitle.TextSize = 18
    historyTitle.TextColor3 = colors.textPrimary
    historyTitle.BackgroundTransparency = 1
    historyTitle.Size = UDim2.new(1, 0, 0, 30)
    historyTitle.TextXAlignment = Enum.TextXAlignment.Left
    historyTitle.Parent = historyFrame

    self.transactionList = Instance.new("ScrollingFrame")
    self.transactionList.Name = "TransactionList"
    self.transactionList.Size = UDim2.new(1, 0, 1, -40)
    self.transactionList.Position = UDim2.new(0, 0, 0, 40)
    self.transactionList.BackgroundTransparency = 1
    self.transactionList.BorderSizePixel = 0
    self.transactionList.ScrollBarThickness = 6
    self.transactionList.ScrollBarImageColor3 = colors.primary
    self.transactionList.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.transactionList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.transactionList.Parent = historyFrame

    local transLayout = Instance.new("UIListLayout")
    transLayout.Padding = UDim.new(0, 4)
    transLayout.Parent = self.transactionList

    self.financesTab = frame
end

function RestaurantUI:SwitchTab(tabId: string)
    self.overviewTab.Visible = tabId == "overview"
    self.layoutTab.Visible = tabId == "layout"
    self.upgradesTab.Visible = tabId == "upgrades"
    self.staffTab.Visible = tabId == "staff"
    self.financesTab.Visible = tabId == "finances"

    if tabId == "layout" then
        self:RefreshFloorPlan()
    elseif tabId == "upgrades" then
        self:RefreshUpgrades()
    elseif tabId == "staff" then
        self:RefreshStaff()
    elseif tabId == "finances" then
        self:RefreshFinances()
    end
end

function RestaurantUI:UpdateRestaurantData(data: { [string]: any })
    self.restaurantData = data

    self.restaurantName.Text = data.name or UIComponents.L("restaurant.name")
    self.restaurantTier.Text = UIComponents.L("restaurant.tier", { tier = data.tier or 1, name = data.tierName or "Barraquinha" })
    self.incomeRate.Text = UIComponents.L("restaurant.income_rate", { rate = UIComponents.FormatNumber(data.incomeRate or 0) })
    self.customersLabel.Text = UIComponents.L("restaurant.customers", { current = data.currentCustomers or 0, max = data.maxCustomers or 0 })
    self.reputationLabel.Text = UIComponents.L("restaurant.reputation", { value = data.reputation or 0 })
    self.prestigeLabel.Text = UIComponents.L("restaurant.prestige", { level = data.prestige or 0 })

    self:RefreshCurrentTab()
end

function RestaurantUI:RefreshCurrentTab()
    if self.currentTab == "overview" then
        self:RefreshOverview()
    elseif self.currentTab == "layout" then
        self:RefreshFloorPlan()
    elseif self.currentTab == "upgrades" then
        self:RefreshUpgrades()
    elseif self.currentTab == "staff" then
        self:RefreshStaff()
    elseif self.currentTab == "finances" then
        self:RefreshFinances()
    end
end

function RestaurantUI:RefreshOverview()
    if not self.restaurantData then return end

    local data = self.restaurantData
    self.overviewStatCards.totalIncome:FindFirstChild("Value").Text = UIComponents.FormatNumber(data.totalIncome or 0)
    self.overviewStatCards.totalCustomers:FindFirstChild("Value").Text = UIComponents.FormatNumber(data.totalCustomers or 0)
    self.overviewStatCards.avgRating:FindFirstChild("Value").Text = string.format("%.1f", data.avgRating or 0)
    self.overviewStatCards.uptime:FindFirstChild("Value").Text = string.format("%.1f%%", data.uptime or 0)

    -- Activity log
    for _, child in ipairs(self.activityList:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    for _, activity in ipairs(data.recentActivity or {}) do
        self:CreateActivityEntry(activity)
    end
end

function RestaurantUI:CreateActivityEntry(activity: { [string]: any })
    local colors = UIComponents.GetColors()

    local entry = Instance.new("Frame")
    entry.Size = UDim2.new(1, 0, 0, 40)
    entry.BackgroundColor3 = colors.backgroundCard
    entry.BackgroundTransparency = 0.5
    UIComponents.applyCorner(entry, "sm")
    entry.Parent = self.activityList

    UIComponents.applyPadding(entry, "sm")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 12)
    layout.Parent = entry

    local icon = Instance.new("TextLabel")
    icon.Text = activity.icon or "📝"
    icon.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    icon.TextSize = 20
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.new(0, 30, 1, 0)
    icon.Parent = entry

    local text = Instance.new("TextLabel")
    text.Text = activity.message
    text.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    text.TextSize = 14
    text.TextColor3 = colors.textPrimary
    text.BackgroundTransparency = 1
    text.Size = UDim2.new(1, -80, 1, 0)
    text.TextXAlignment = Enum.TextXAlignment.Left
    text.TextWrapped = true
    text.Parent = entry

    local time = Instance.new("TextLabel")
    time.Text = activity.time or ""
    time.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    time.TextSize = 12
    time.TextColor3 = colors.textTertiary
    time.BackgroundTransparency = 1
    time.Size = UDim2.new(0, 60, 1, 0)
    time.TextXAlignment = Enum.TextXAlignment.Right
    time.Parent = entry
end

function RestaurantUI:RefreshFloorPlan()
    if not self.restaurantData then return end

    -- Clear existing slots
    for _, child in ipairs(self.slotsGrid:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextButton") then child:Destroy() end
    end

    local tier = self.restaurantData.tier or 1
    local tierData = RestaurantTycoon.GetTierData(tier)
    local slots = tierData and tierData.slots or 6
    local layout = tierData and tierData.layout or "2x3"

    -- Parse layout
    local cols, rows = 2, 3
    if layout:find("x") then
        local parts = layout:split("x")
        cols = tonumber(parts[1]) or 2
        rows = tonumber(parts[2]) or 3
    end

    -- Create grid
    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(1/cols, -10, 1/rows, -10)
    gridLayout.CellPadding = UDim2.new(0, 10, 0, 10)
    gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    gridLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    gridLayout.Parent = self.slotsGrid

    UIComponents.applyPadding(self.slotsGrid, "sm")

    -- Create slot buttons
    for i = 1, slots do
        local slotData = self.restaurantData.slots and self.restaurantData.slots[i]
        self:CreateSlotButton(i, slotData)
    end

    -- Update side panel categories
    self:RefreshLayoutCategories()
end

function RestaurantUI:CreateSlotButton(index: number, slotData: { [string]: any }?)
    local colors = UIComponents.GetColors()

    local btn = Instance.new("TextButton")
    btn.Name = "Slot_" .. index
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.BackgroundColor3 = slotData and colors.success or colors.neutral700
    btn.BackgroundTransparency = 0.3
    btn.Size = UDim2.new(0, 100, 0, 100)
    UIComponents.applyCorner(btn, "md")
    UIComponents.applyStroke(btn, slotData and colors.success or colors.borderMedium, slotData and 2 or 1)
    btn.Parent = self.slotsGrid

    -- Slot number
    local num = Instance.new("TextLabel")
    num.Text = tostring(index)
    num.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    num.TextSize = 14
    num.TextColor3 = colors.textTertiary
    num.BackgroundTransparency = 1
    num.Size = UDim2.new(0, 24, 0, 24)
    num.Position = UDim2.new(0, 4, 0, 4)
    num.Parent = btn

    if slotData then
        -- Show item
        local itemImg = Instance.new("ImageLabel")
        itemImg.Image = slotData.image or "rbxassetid://0"
        itemImg.Size = UDim2.new(0, 60, 0, 60)
        itemImg.Position = UDim2.new(0.5, -30, 0.5, -20)
        itemImg.BackgroundTransparency = 1
        itemImg.ScaleType = Enum.ScaleType.Fit
        itemImg.Parent = btn

        local itemName = Instance.new("TextLabel")
        itemName.Text = slotData.name
        itemName.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        itemName.TextSize = 11
        itemName.TextColor3 = colors.textPrimary
        itemName.BackgroundTransparency = 1
        itemName.Size = UDim2.new(1, -8, 0, 20)
        itemName.Position = UDim2.new(0, 4, 1, -24)
        itemName.TextXAlignment = Enum.TextXAlignment.Center
        itemName.TextWrapped = true
        itemName.Parent = btn

        btn.MouseButton1Click:Connect(function()
            self:SelectSlot(index, slotData)
        end)
    else
        -- Empty slot
        local plus = Instance.new("TextLabel")
        plus.Text = "+"
        plus.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        plus.TextSize = 36
        plus.TextColor3 = colors.textTertiary
        plus.BackgroundTransparency = 1
        plus.Size = UDim2.new(1, 0, 1, 0)
        plus.Parent = btn

        btn.MouseButton1Click:Connect(function()
            self:SelectSlot(index, nil)
        end)
    end
end

function RestaurantUI:SelectSlot(index: number, slotData: { [string]: any }?)
    self.selectedSlot = index
    -- Show item placement modal
end

function RestaurantUI:RefreshLayoutCategories()
    for _, child in ipairs(self.layoutCategories:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    local categories = {
        { name = UIComponents.L("restaurant.cat_decor"), items = {} },
        { name = UIComponents.L("restaurant.cat_kitchen"), items = {} },
        { name = UIComponents.L("restaurant.cat_seating"), items = {} },
        { name = UIComponents.L("restaurant.cat_entertainment"), items = {} },
    }

    for _, cat in ipairs(categories) do
        local catFrame = Instance.new("Frame")
        catFrame.Size = UDim2.new(1, 0, 0, 40)
        catFrame.BackgroundTransparency = 1
        catFrame.Parent = self.layoutCategories

        local label = Instance.new("TextLabel")
        label.Text = cat.name
        label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        label.TextSize = 14
        label.TextColor3 = UIComponents.GetColors().textSecondary
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, 0, 1, 0)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = catFrame
    end
end

function RestaurantUI:RefreshUpgrades()
    if not self.restaurantData then return end

    for _, child in ipairs(self.upgradesScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    local upgrades = RestaurantTycoon.GetAvailableUpgrades(self.restaurantData.tier or 1)
    for _, upgrade in ipairs(upgrades) do
        self:CreateUpgradeCard(upgrade)
    end
end

function RestaurantUI:CreateUpgradeCard(upgrade: { [string]: any })
    local colors = UIComponents.GetColors()
    local isOwned = self.restaurantData.upgrades and self.restaurantData.upgrades[upgrade.id]
    local canAfford = (self.restaurantData.balance or 0) >= upgrade.cost
    local isUnlocked = RestaurantTycoon.IsUpgradeUnlocked(upgrade.id, self.restaurantData)

    local card = Instance.new("Frame")
    card.Name = "Upgrade_" .. upgrade.id
    card.Size = UDim2.new(1, 0, 0, 100)
    card.BackgroundColor3 = colors.backgroundCard
    card.BackgroundTransparency = isUnlocked and 0.3 or 0.7
    UIComponents.applyCorner(card, "md")
    UIComponents.applyStroke(card, isOwned and colors.success or (canAfford and colors.primary or colors.borderMedium), isOwned and 2 or 1)
    card.Parent = self.upgradesScroll

    UIComponents.applyPadding(card, "md")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 16)
    layout.Parent = card

    -- Icon
    local icon = Instance.new("TextLabel")
    icon.Text = upgrade.icon or "⬆️"
    icon.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    icon.TextSize = 36
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.new(0, 60, 0, 60)
    icon.TextTransparency = isUnlocked and 0 or 0.5
    icon.Parent = card

    -- Info
    local infoFrame = Instance.new("Frame")
    infoFrame.Size = UDim2.new(1, -180, 1, 0)
    infoFrame.BackgroundTransparency = 1
    infoFrame.Parent = card

    local infoLayout = Instance.new("UIListLayout")
    infoLayout.Padding = UDim.new(0, 4)
    infoLayout.Parent = infoFrame

    local name = Instance.new("TextLabel")
    name.Text = upgrade.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    name.TextSize = 16
    name.TextColor3 = isUnlocked and colors.textPrimary or colors.textTertiary
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 24)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = infoFrame

    local desc = Instance.new("TextLabel")
    desc.Text = upgrade.description
    desc.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    desc.TextSize = 12
    desc.TextColor3 = isUnlocked and colors.textSecondary or colors.textTertiary
    desc.BackgroundTransparency = 1
    desc.Size = UDim2.new(1, 0, 0, 18)
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.TextWrapped = true
    desc.Parent = infoFrame

    local effect = Instance.new("TextLabel")
    effect.Text = upgrade.effect
    effect.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    effect.TextSize = 12
    effect.TextColor3 = colors.success
    effect.BackgroundTransparency = 1
    effect.Size = UDim2.new(1, 0, 0, 18)
    effect.TextXAlignment = Enum.TextXAlignment.Left
    effect.Parent = infoFrame

    -- Cost/Buy button
    local buyFrame = Instance.new("Frame")
    buyFrame.Size = UDim2.new(0, 100, 1, 0)
    buyFrame.BackgroundTransparency = 1
    buyFrame.Parent = card

    if isOwned then
        local owned = Instance.new("TextLabel")
        owned.Text = UIComponents.L("restaurant.owned")
        owned.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        owned.TextSize = 14
        owned.TextColor3 = colors.success
        owned.BackgroundTransparency = 1
        owned.Size = UDim2.new(1, 0, 1, 0)
        owned.TextXAlignment = Enum.TextXAlignment.Center
        owned.Parent = buyFrame
    elseif not isUnlocked then
        local locked = Instance.new("TextLabel")
        locked.Text = UIComponents.L("restaurant.locked")
        locked.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        locked.TextSize = 14
        locked.TextColor3 = colors.textTertiary
        locked.BackgroundTransparency = 1
        locked.Size = UDim2.new(1, 0, 1, 0)
        locked.TextXAlignment = Enum.TextXAlignment.Center
        locked.Parent = buyFrame
    else
        local cost = Instance.new("TextLabel")
        cost.Text = UIComponents.FormatNumber(upgrade.cost)
        cost.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        cost.TextSize = 18
        cost.TextColor3 = canAfford and colors.warning or colors.error
        cost.BackgroundTransparency = 1
        cost.Size = UDim2.new(1, 0, 0, 30)
        cost.TextXAlignment = Enum.TextXAlignment.Center
        cost.Parent = buyFrame

        local buyBtn = UIComponents.CreateButton({
            text = UIComponents.L("restaurant.buy"),
            variant = canAfford and "success" or "outline",
            sizeVariant = "md",
            size = UDim2.new(1, 0, 0, 36),
            position = UDim2.new(0, 0, 0, 35),
            onClick = function()
                RemoteGateway.FireServer("BuyRestaurantUpgrade", upgrade.id)
            end,
            parent = buyFrame,
        })
        if not canAfford then buyBtn.Active = false end
    end
end

function RestaurantUI:RefreshStaff()
    if not self.restaurantData then return end

    for _, child in ipairs(self.staffScroll:GetChildren()) do
        if child:IsA("Frame") and child.Name ~= "HireButton" then child:Destroy() end
    end

    local staff = self.restaurantData.staff or {}
    for _, member in ipairs(staff) do
        self:CreateStaffCard(member)
    end

    -- Move hire button to end
    self.hireBtn.LayoutOrder = 999
end

function RestaurantUI:CreateStaffCard(member: { [string]: any })
    local colors = UIComponents.GetColors()

    local card = Instance.new("Frame")
    card.Name = "Staff_" .. member.id
    card.Size = UDim2.new(1, 0, 0, 90)
    card.BackgroundColor3 = colors.backgroundCard
    card.BackgroundTransparency = 0.3
    UIComponents.applyCorner(card, "md")
    UIComponents.applyStroke(card, colors.borderLight, 1, 0.5)
    card.Parent = self.staffScroll

    UIComponents.applyPadding(card, "md")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 16)
    layout.Parent = card

    -- Avatar
    local avatar = Instance.new("ImageLabel")
    avatar.Image = member.image or "rbxassetid://0"
    avatar.Size = UDim2.new(0, 60, 0, 60)
    avatar.BackgroundTransparency = 1
    avatar.ScaleType = Enum.ScaleType.Fit
    UIComponents.applyCorner(avatar, "full")
    avatar.Parent = card

    -- Info
    local infoFrame = Instance.new("Frame")
    infoFrame.Size = UDim2.new(1, -180, 1, 0)
    infoFrame.BackgroundTransparency = 1
    infoFrame.Parent = card

    local infoLayout = Instance.new("UIListLayout")
    infoLayout.Padding = UDim.new(0, 4)
    infoLayout.Parent = infoFrame

    local name = Instance.new("TextLabel")
    name.Text = member.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    name.TextSize = 16
    name.TextColor3 = colors.textPrimary
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 24)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = infoFrame

    local role = Instance.new("TextLabel")
    role.Text = member.role
    role.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    role.TextSize = 13
    role.TextColor3 = colors.textSecondary
    role.BackgroundTransparency = 1
    role.Size = UDim2.new(1, 0, 0, 18)
    role.TextXAlignment = Enum.TextXAlignment.Left
    role.Parent = infoFrame

    local stats = Instance.new("TextLabel")
    stats.Text = UIComponents.L("restaurant.staff_stats", { efficiency = member.efficiency, salary = UIComponents.FormatNumber(member.salary) })
    stats.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    stats.TextSize = 12
    stats.TextColor3 = colors.primary
    stats.BackgroundTransparency = 1
    stats.Size = UDim2.new(1, 0, 0, 18)
    stats.TextXAlignment = Enum.TextXAlignment.Left
    stats.Parent = infoFrame

    -- Actions
    local actionFrame = Instance.new("Frame")
    actionFrame.Size = UDim2.new(0, 100, 1, 0)
    actionFrame.BackgroundTransparency = 1
    actionFrame.Parent = card

    local fireBtn = UIComponents.CreateButton({
        text = UIComponents.L("restaurant.fire"),
        variant = "danger",
        sizeVariant = "sm",
        size = UDim2.new(1, 0, 0, 32),
        onClick = function()
            RemoteGateway.FireServer("FireStaff", member.id)
        end,
        parent = actionFrame,
    })

    local trainBtn = UIComponents.CreateButton({
        text = UIComponents.L("restaurant.train"),
        variant = "outline",
        sizeVariant = "sm",
        size = UDim2.new(1, 0, 0, 32),
        position = UDim2.new(0, 0, 0, 40),
        onClick = function()
            RemoteGateway.FireServer("TrainStaff", member.id)
        end,
        parent = actionFrame,
    })
end

function RestaurantUI:ShowHireModal()
    UIComponents.ShowToast({
        message = UIComponents.L("restaurant.hire_modal_soon"),
        type = "info",
        duration = 2,
    })
end

function RestaurantUI:RefreshFinances()
    if not self.restaurantData then return end

    self.financeCards.balance:FindFirstChild("Value").Text = UIComponents.FormatNumber(self.restaurantData.balance or 0)
    self.financeCards.dailyIncome:FindFirstChild("Value").Text = UIComponents.FormatNumber(self.restaurantData.dailyIncome or 0)
    self.financeCards.dailyExpenses:FindFirstChild("Value").Text = UIComponents.FormatNumber(self.restaurantData.dailyExpenses or 0)

    -- Transactions
    for _, child in ipairs(self.transactionList:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    for _, trans in ipairs(self.restaurantData.transactions or {}) do
        self:CreateTransactionEntry(trans)
    end
end

function RestaurantUI:CreateTransactionEntry(trans: { [string]: any })
    local colors = UIComponents.GetColors()

    local entry = Instance.new("Frame")
    entry.Size = UDim2.new(1, 0, 0, 36)
    entry.BackgroundColor3 = colors.backgroundCard
    entry.BackgroundTransparency = 0.5
    UIComponents.applyCorner(entry, "sm")
    entry.Parent = self.transactionList

    UIComponents.applyPadding(entry, "sm")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 12)
    layout.Parent = entry

    local typeLabel = Instance.new("TextLabel")
    typeLabel.Text = trans.type == "income" and "💰" or "💸"
    typeLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    typeLabel.TextSize = 18
    typeLabel.BackgroundTransparency = 1
    typeLabel.Size = UDim2.new(0, 30, 1, 0)
    typeLabel.Parent = entry

    local desc = Instance.new("TextLabel")
    desc.Text = trans.description
    desc.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    desc.TextSize = 13
    desc.TextColor3 = colors.textPrimary
    desc.BackgroundTransparency = 1
    desc.Size = UDim2.new(1, -120, 1, 0)
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.TextWrapped = true
    desc.Parent = entry

    local amount = Instance.new("TextLabel")
    amount.Text = (trans.type == "income" and "+" or "-") .. UIComponents.FormatNumber(trans.amount)
    amount.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    amount.TextSize = 14
    amount.TextColor3 = trans.type == "income" and colors.success or colors.error
    amount.BackgroundTransparency = 1
    amount.Size = UDim2.new(0, 80, 1, 0)
    amount.TextXAlignment = Enum.TextXAlignment.Right
    amount.Parent = entry
end

function RestaurantUI:Show()
    if self.isVisible then return end
    self.isVisible = true
    self.screenGui.Enabled = true

    RemoteGateway.FireServer("RequestRestaurantData")
end

function RestaurantUI:Hide()
    if not self.isVisible then return end
    self.isVisible = false
    self.screenGui.Enabled = false
end

function RestaurantUI:Destroy()
    if self.screenGui then
        self.screenGui:Destroy()
    end
end

return RestaurantUI