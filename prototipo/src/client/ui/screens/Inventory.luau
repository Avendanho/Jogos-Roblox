--!strict
-- Inventory: Food and item inventory screen

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)
local MutationSystem = require(ReplicatedStorage.shared.Components.MutationSystem)

local Inventory = {}
Inventory.__index = Inventory

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function Inventory.new()
    local self = setmetatable({}, Inventory)
    self.screenGui = nil
    self.isVisible = false
    self.currentTab = "foods"
    self.foodItems = {}
    self.selectedItem = nil
    self.searchText = ""
    return self
end

function Inventory:Initialize()
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "Inventory"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 15
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    -- Background
    self:CreateBackground()
    -- Header
    self:CreateHeader()
    -- Tab bar
    self:CreateTabBar()
    -- Content area
    self:CreateContentArea()
    -- Detail panel
    self:CreateDetailPanel()

    -- Events
    RemoteGateway.OnClientEvent("InventoryOpened", function()
        self:Show()
    end)

    RemoteGateway.OnClientEvent("InventoryClosed", function()
        self:Hide()
    end)

    RemoteGateway.OnClientEvent("InventoryUpdated", function(items: { [string]: any })
        self:UpdateInventory(items)
    end)

    return self
end

function Inventory:CreateBackground()
    local colors = UIComponents.GetColors()

    local bg = Instance.new("Frame")
    bg.Name = "Background"
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = colors.backgroundPrimary
    bg.BackgroundTransparency = 0.1
    bg.BorderSizePixel = 0
    bg.ZIndex = 15
    bg.Parent = self.screenGui

    -- Close on background click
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

function Inventory:CreateHeader()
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

    -- Title
    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Text = UIComponents.L("inventory.title")
    title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    title.TextSize = 32
    title.TextColor3 = colors.textPrimary
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(0, 200, 1, 0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- Search box
    local searchFrame = Instance.new("Frame")
    searchFrame.Name = "SearchFrame"
    searchFrame.Size = UDim2.new(0, 300, 0, 44)
    searchFrame.BackgroundTransparency = 1
    searchFrame.Parent = header

    self.searchInput = UIComponents.CreateInput({
        placeholder = UIComponents.L("inventory.search_placeholder"),
        size = UDim2.new(1, 0, 1, 0),
        onChanged = function(text)
            self.searchText = text:lower()
            self:FilterItems()
        end,
        clearOnFocus = false,
        parent = searchFrame,
    })

    -- Stats summary
    local statsFrame = Instance.new("Frame")
    statsFrame.Name = "StatsFrame"
    statsFrame.Size = UDim2.new(1, -560, 1, 0)
    statsFrame.BackgroundTransparency = 1
    statsFrame.Parent = header

    local statsLayout = Instance.new("UIListLayout")
    statsLayout.FillDirection = Enum.FillDirection.Horizontal
    statsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    statsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    statsLayout.Padding = UDim.new(0, 24)
    statsLayout.Parent = statsFrame

    -- Total value
    self.totalValueLabel = Instance.new("TextLabel")
    self.totalValueLabel.Name = "TotalValue"
    self.totalValueLabel.Text = UIComponents.L("inventory.total_value", { value = "0" })
    self.totalValueLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.totalValueLabel.TextSize = 16
    self.totalValueLabel.TextColor3 = colors.warning
    self.totalValueLabel.BackgroundTransparency = 1
    self.totalValueLabel.Size = UDim2.new(0, 150, 1, 0)
    self.totalValueLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.totalValueLabel.Parent = statsFrame

    -- Item count
    self.itemCountLabel = Instance.new("TextLabel")
    self.itemCountLabel.Name = "ItemCount"
    self.itemCountLabel.Text = UIComponents.L("inventory.item_count", { count = "0" })
    self.itemCountLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    self.itemCountLabel.TextSize = 16
    self.itemCountLabel.TextColor3 = colors.textSecondary
    self.itemCountLabel.BackgroundTransparency = 1
    self.itemCountLabel.Size = UDim2.new(0, 120, 1, 0)
    self.itemCountLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.itemCountLabel.Parent = statsFrame
end

function Inventory:CreateTabBar()
    local tabFrame = Instance.new("Frame")
    tabFrame.Name = "TabBar"
    tabFrame.Size = UDim2.new(1, -40, 0, 50)
    tabFrame.Position = UDim2.new(0, 20, 0, 110)
    tabFrame.BackgroundTransparency = 1
    tabFrame.ZIndex = 20
    tabFrame.Parent = self.screenGui

    local tabs = {
        { id = "foods", label = UIComponents.L("inventory.tab_foods"), icon = "🍔" },
        { id = "pets", label = UIComponents.L("inventory.tab_pets"), icon = "🐾" },
        { id = "materials", label = UIComponents.L("inventory.tab_materials"), icon = "📦" },
        { id = "mutations", label = UIComponents.L("inventory.tab_mutations"), icon = "✨" },
    }

    UIComponents.CreateTabBar({
        tabs = tabs,
        selectedId = self.currentTab,
        onTabChanged = function(id)
            self.currentTab = id
            self:FilterItems()
        end,
        size = UDim2.new(1, 0, 1, 0),
        parent = tabFrame,
    })
end

function Inventory:CreateContentArea()
    local colors = UIComponents.GetColors()

    local contentFrame = Instance.new("Frame")
    contentFrame.Name = "ContentArea"
    contentFrame.Size = UDim2.new(1, -40, 1, -220)
    contentFrame.Position = UDim2.new(0, 20, 0, 170)
    contentFrame.BackgroundColor3 = colors.backgroundCard
    contentFrame.BackgroundTransparency = 0.5
    contentFrame.ZIndex = 18
    contentFrame.Parent = self.screenGui

    UIComponents.applyCorner(contentFrame, "lg")
    UIComponents.applyStroke(contentFrame, colors.borderLight, 1, 0.5)

    -- Scrolling frame for items
    self.scrollFrame = Instance.new("ScrollingFrame")
    self.scrollFrame.Name = "ItemsScroll"
    self.scrollFrame.Size = UDim2.new(1, 0, 1, 0)
    self.scrollFrame.BackgroundTransparency = 1
    self.scrollFrame.BorderSizePixel = 0
    self.scrollFrame.ScrollBarThickness = 6
    self.scrollFrame.ScrollBarImageColor3 = colors.primary
    self.scrollFrame.ScrollBarImageTransparency = 0.5
    self.scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.scrollFrame.ZIndex = 19
    self.scrollFrame.Parent = contentFrame

    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 16)
    padding.PaddingBottom = UDim.new(0, 16)
    padding.PaddingLeft = UDim.new(0, 16)
    padding.PaddingRight = UDim.new(0, 16)
    padding.Parent = self.scrollFrame

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 140, 0, 180)
    layout.CellPadding = UDim2.new(0, 12, 0, 12)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = self.scrollFrame

    -- Empty state
    self.emptyLabel = Instance.new("TextLabel")
    self.emptyLabel.Name = "EmptyLabel"
    self.emptyLabel.Text = UIComponents.L("inventory.empty")
    self.emptyLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    self.emptyLabel.TextSize = 18
    self.emptyLabel.TextColor3 = colors.textTertiary
    self.emptyLabel.BackgroundTransparency = 1
    self.emptyLabel.Size = UDim2.new(1, 0, 0, 50)
    self.emptyLabel.Position = UDim2.new(0, 0, 0.5, -25)
    self.emptyLabel.TextXAlignment = Enum.TextXAlignment.Center
    self.emptyLabel.Visible = false
    self.emptyLabel.ZIndex = 20
    self.emptyLabel.Parent = contentFrame
end

function Inventory:CreateDetailPanel()
    local colors = UIComponents.GetColors()

    local detailFrame = Instance.new("Frame")
    detailFrame.Name = "DetailPanel"
    detailFrame.Size = UDim2.new(0, 350, 1, -220)
    detailFrame.Position = UDim2.new(1, -370, 0, 170)
    detailFrame.BackgroundColor3 = colors.backgroundCard
    detailFrame.BackgroundTransparency = 0.3
    detailFrame.Visible = false
    detailFrame.ZIndex = 18
    detailFrame.Parent = self.screenGui

    UIComponents.applyCorner(detailFrame, "lg")
    UIComponents.applyStroke(detailFrame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(detailFrame, "lg")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 16)
    layout.Parent = detailFrame

    -- Item image
    self.detailImage = Instance.new("ImageLabel")
    self.detailImage.Name = "DetailImage"
    self.detailImage.Size = UDim2.new(1, 0, 0, 180)
    self.detailImage.BackgroundTransparency = 1
    self.detailImage.ScaleType = Enum.ScaleType.Fit
    self.detailImage.Parent = detailFrame

    -- Item name
    self.detailName = Instance.new("TextLabel")
    self.detailName.Name = "DetailName"
    self.detailName.Text = ""
    self.detailName.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.detailName.TextSize = 22
    self.detailName.TextColor3 = colors.textPrimary
    self.detailName.BackgroundTransparency = 1
    self.detailName.Size = UDim2.new(1, 0, 0, 30)
    self.detailName.TextXAlignment = Enum.TextXAlignment.Center
    self.detailName.TextWrapped = true
    self.detailName.Parent = detailFrame

    -- Mutation badge
    self.detailMutation = Instance.new("TextLabel")
    self.detailMutation.Name = "DetailMutation"
    self.detailMutation.Text = ""
    self.detailMutation.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.detailMutation.TextSize = 14
    self.detailMutation.BackgroundTransparency = 1
    self.detailMutation.Size = UDim2.new(1, 0, 0, 24)
    self.detailMutation.TextXAlignment = Enum.TextXAlignment.Center
    self.detailMutation.Parent = detailFrame

    -- Stats
    self.detailStats = Instance.new("Frame")
    self.detailStats.Name = "DetailStats"
    self.detailStats.Size = UDim2.new(1, 0, 0, 100)
    self.detailStats.BackgroundTransparency = 1
    self.detailStats.Parent = detailFrame

    local statsLayout = Instance.new("UIListLayout")
    statsLayout.Padding = UDim.new(0, 8)
    statsLayout.Parent = self.detailStats

    -- Actions
    self.detailActions = Instance.new("Frame")
    self.detailActions.Name = "DetailActions"
    self.detailActions.Size = UDim2.new(1, 0, 0, 100)
    self.detailActions.BackgroundTransparency = 1
    self.detailActions.Parent = detailFrame

    local actionsLayout = Instance.new("UIListLayout")
    actionsLayout.FillDirection = Enum.FillDirection.Vertical
    actionsLayout.Padding = UDim.new(0, 8)
    actionsLayout.Parent = self.detailActions

    self.detailPanel = detailFrame
end

function Inventory:UpdateInventory(items: { [string]: any })
    self.foodItems = items
    self:FilterItems()
end

function Inventory:FilterItems()
    -- Clear existing
    for _, child in ipairs(self.scrollFrame:GetChildren()) do
        if child:IsA("Frame") or child:IsA("ImageButton") then
            child:Destroy()
        end
    end

    local filtered = {}
    for _, item in ipairs(self.foodItems) do
        if self.currentTab == "foods" and item.type == "food" then
            if self.searchText == "" or item.name:lower():find(self.searchText) then
                table.insert(filtered, item)
            end
        elseif self.currentTab == "pets" and item.type == "pet" then
            if self.searchText == "" or item.name:lower():find(self.searchText) then
                table.insert(filtered, item)
            end
        elseif self.currentTab == "materials" and item.type == "material" then
            if self.searchText == "" or item.name:lower():find(self.searchText) then
                table.insert(filtered, item)
            end
        elseif self.currentTab == "mutations" and item.mutation and item.mutation ~= "Normal" then
            if self.searchText == "" or item.mutation:lower():find(self.searchText) then
                table.insert(filtered, item)
            end
        end
    end

    -- Sort: mutation tier, then value
    table.sort(filtered, function(a, b)
        local aTier = MutationSystem.GetMutationTier(a.mutation or "Normal")
        local bTier = MutationSystem.GetMutationTier(b.mutation or "Normal")
        if aTier ~= bTier then return aTier > bTier end
        return (a.value or 0) > (b.value or 0)
    end)

    -- Update empty state
    self.emptyLabel.Visible = #filtered == 0

    -- Create items
    for i, item in ipairs(filtered) do
        self:CreateItemCard(item, i)
    end

    -- Update stats
    local totalValue = 0
    for _, item in ipairs(self.foodItems) do
        totalValue = totalValue + (item.value or 0)
    end

    self.totalValueLabel.Text = UIComponents.L("inventory.total_value", { value = UIComponents.FormatNumber(totalValue) })
    self.itemCountLabel.Text = UIComponents.L("inventory.item_count", { count = tostring(#self.foodItems) })
end

function Inventory:CreateItemCard(item: { [string]: any }, index: number)
    local colors = UIComponents.GetColors()

    local card = Instance.new("Frame")
    card.Name = "ItemCard_" .. item.id
    card.Size = UDim2.new(0, 140, 0, 180)
    card.BackgroundColor3 = colors.backgroundCard
    card.BackgroundTransparency = 0.3
    card.LayoutOrder = index
    card.ZIndex = 20
    card.Parent = self.scrollFrame

    UIComponents.applyCorner(card, "md")
    UIComponents.applyStroke(card, colors.borderLight, 1, 0.5)

    -- Mutation glow border
    if item.mutation and item.mutation ~= "Normal" then
        local mutationColor = self:GetMutationColor(item.mutation)
        UIComponents.applyStroke(card, mutationColor, 2, 0.3)

        -- Animated glow
        local glow = Instance.new("ImageLabel")
        glow.Name = "Glow"
        glow.Image = "rbxassetid://3926305904"
        glow.ImageColor3 = mutationColor
        glow.ImageTransparency = 0.7
        glow.Size = UDim2.new(1.2, 0, 1.2, 0)
        glow.Position = UDim2.new(-0.1, 0, -0.1, 0)
        glow.BackgroundTransparency = 1
        glow.ZIndex = 19
        glow.Parent = card

        TweenService:Create(glow, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
            ImageTransparency = 0.9,
            Size = UDim2.new(1.4, 0, 1.4, 0),
            Position = UDim2.new(-0.2, 0, -0.2, 0),
        }):Play()
    end

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = card

    UIComponents.applyPadding(card, "sm")

    -- Image
    local image = Instance.new("ImageLabel")
    image.Name = "ItemImage"
    image.Image = item.image or "rbxassetid://0"
    image.Size = UDim2.new(0, 100, 0, 100)
    image.BackgroundTransparency = 1
    image.ScaleType = Enum.ScaleType.Fit
    image.Parent = card

    -- Name
    local name = Instance.new("TextLabel")
    name.Name = "ItemName"
    name.Text = item.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    name.TextSize = 13
    name.TextColor3 = colors.textPrimary
    name.TextXAlignment = Enum.TextXAlignment.Center
    name.TextWrapped = true
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 30)
    name.Parent = card

    -- Value
    local value = Instance.new("TextLabel")
    value.Name = "ItemValue"
    value.Text = UIComponents.L("inventory.value", { value = UIComponents.FormatNumber(item.value or 0) })
    value.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    value.TextSize = 14
    value.TextColor3 = colors.warning
    value.BackgroundTransparency = 1
    value.Size = UDim2.new(1, 0, 0, 20)
    value.TextXAlignment = Enum.TextXAlignment.Center
    value.Parent = card

    -- Click to select
    local clickArea = Instance.new("TextButton")
    clickArea.Name = "ClickArea"
    clickArea.Size = UDim2.new(1, 0, 1, 0)
    clickArea.BackgroundTransparency = 1
    clickArea.Text = ""
    clickArea.ZIndex = 21
    clickArea.Parent = card

    clickArea.MouseEnter:Connect(function()
        TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 0 }):Play()
    end)

    clickArea.MouseLeave:Connect(function()
        if self.selectedItem ~= item.id then
            TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 0.3 }):Play()
        end
    end)

    clickArea.MouseButton1Click:Connect(function()
        self:SelectItem(item)
    end)
end

function Inventory:GetMutationColor(mutation: string): Color3
    local colors = {
        Dourada = Color3.fromRGB(255, 215, 0),
        Diamante = Color3.fromRGB(0, 191, 255),
        Arcoiris = Color3.fromRGB(255, 0, 255),
        Radioativa = Color3.fromRGB(0, 255, 0),
    }
    return colors[mutation] or Color3.fromRGB(255, 255, 255)
end

function Inventory:SelectItem(item: { [string]: any })
    -- Deselect previous
    if self.selectedItem then
        local prevCard = self.scrollFrame:FindFirstChild("ItemCard_" .. self.selectedItem)
        if prevCard then
            local colors = UIComponents.GetColors()
            TweenService:Create(prevCard, TweenInfo.new(0.2), { BackgroundTransparency = 0.3 }):Play()
        end
    end

    -- Select new
    self.selectedItem = item.id
    local card = self.scrollFrame:FindFirstChild("ItemCard_" .. item.id)
    if card then
        local colors = UIComponents.GetColors()
        TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 0, BackgroundColor3 = colors.primary }):Play()
    end

    -- Show detail panel
    self:ShowDetailPanel(item)
end

function Inventory:ShowDetailPanel(item: { [string]: any })
    local colors = UIComponents.GetColors()

    self.detailImage.Image = item.image or "rbxassetid://0"
    self.detailName.Text = item.name

    -- Mutation
    if item.mutation and item.mutation ~= "Normal" then
        self.detailMutation.Text = "✨ " .. item.mutation
        self.detailMutation.TextColor3 = self:GetMutationColor(item.mutation)
    else
        self.detailMutation.Text = ""
    end

    -- Clear stats
    for _, child in ipairs(self.detailStats:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    -- Add stats
    local stats = {
        { label = UIComponents.L("inventory.value"), value = UIComponents.FormatNumber(item.value or 0), color = colors.warning },
        { label = UIComponents.L("inventory.tier"), value = item.tier or 1, color = colors.primary },
        { label = UIComponents.L("inventory.rarity"), value = item.rarity or "Common", color = self:GetRarityColor(item.rarity or "Common") },
        { label = UIComponents.L("inventory.weight"), value = string.format("%.1fkg", item.weight or 0), color = colors.textSecondary },
    }

    for _, stat in ipairs(stats) do
        local statFrame = Instance.new("Frame")
        statFrame.Size = UDim2.new(1, 0, 0, 24)
        statFrame.BackgroundTransparency = 1
        statFrame.Parent = self.detailStats

        local layout = Instance.new("UIListLayout")
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.Padding = UDim.new(0, 12)
        layout.Parent = statFrame

        local label = Instance.new("TextLabel")
        label.Text = stat.label .. ":"
        label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        label.TextSize = 14
        label.TextColor3 = colors.textSecondary
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(0, 80, 1, 0)
        label.TextXAlignment = Enum.TextXAlignment.Right
        label.Parent = statFrame

        local value = Instance.new("TextLabel")
        value.Text = tostring(stat.value)
        value.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        value.TextSize = 14
        value.TextColor3 = stat.color
        value.BackgroundTransparency = 1
        value.Size = UDim2.new(0, 150, 1, 0)
        value.TextXAlignment = Enum.TextXAlignment.Left
        value.Parent = statFrame
    end

    -- Clear actions
    for _, child in ipairs(self.detailActions:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("Frame") then child:Destroy() end
    end

    -- Actions based on item type
    if item.type == "food" then
        -- Sell button
        local sellBtn = UIComponents.CreateButton({
            text = UIComponents.L("inventory.sell", { price = UIComponents.FormatNumber(math.floor((item.value or 0) * 0.5)) }),
            variant = "success",
            sizeVariant = "md",
            onClick = function()
                RemoteGateway.FireServer("SellFood", item.id)
                self:HideDetailPanel()
            end,
            parent = self.detailActions,
        })

        -- Drop button
        local dropBtn = UIComponents.CreateButton({
            text = UIComponents.L("inventory.drop"),
            variant = "outline",
            sizeVariant = "md",
            onClick = function()
                RemoteGateway.FireServer("DropFoodFromInventory", item.id)
                self:HideDetailPanel()
            end,
            parent = self.detailActions,
        })

        -- Feed pet button (if has pets)
        if self:HasPets() then
            local feedBtn = UIComponents.CreateButton({
                text = UIComponents.L("inventory.feed_pet"),
                variant = "secondary",
                sizeVariant = "md",
                onClick = function()
                    self:ShowPetSelector(item)
                end,
                parent = self.detailActions,
            })
        end
    end

    self.detailPanel.Visible = true
    -- Animate in
    self.detailPanel.Position = UDim2.new(1, 20, 0, 170)
    TweenService:Create(self.detailPanel, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(1, -370, 0, 170)
    }):Play()
end

function Inventory:GetRarityColor(rarity: string): Color3
    local colors = {
        Common = Color3.fromRGB(180, 180, 180),
        Uncommon = Color3.fromRGB(30, 255, 0),
        Rare = Color3.fromRGB(0, 112, 221),
        Epic = Color3.fromRGB(163, 53, 238),
        Legendary = Color3.fromRGB(255, 128, 0),
        Mythic = Color3.fromRGB(255, 0, 191),
    }
    return colors[rarity] or Color3.fromRGB(255, 255, 255)
end

function Inventory:HasPets(): boolean
    -- Check if player has any pets
    return true -- Placeholder
end

function Inventory:ShowPetSelector(foodItem: { [string]: any })
    -- Show modal with pet list
    UIComponents.ShowToast({
        message = UIComponents.L("inventory.feed_pet_toast"),
        type = "info",
        duration = 2,
    })
end

function Inventory:HideDetailPanel()
    if self.detailPanel.Visible then
        TweenService:Create(self.detailPanel, TweenInfo.new(0.2), { Position = UDim2.new(1, 20, 0, 170) }):Play()
        task.wait(0.2)
        self.detailPanel.Visible = false
    end

    if self.selectedItem then
        local card = self.scrollFrame:FindFirstChild("ItemCard_" .. self.selectedItem)
        if card then
            local colors = UIComponents.GetColors()
            TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 0.3, BackgroundColor3 = colors.backgroundCard }):Play()
        end
        self.selectedItem = nil
    end
end

function Inventory:Show()
    if self.isVisible then return end
    self.isVisible = true
    self.screenGui.Enabled = true

    -- Request inventory data
    RemoteGateway.FireServer("RequestInventory")

    -- Animate in
    local header = self.screenGui:FindFirstChild("Header")
    local tabBar = self.screenGui:FindFirstChild("TabBar")
    local content = self.screenGui:FindFirstChild("ContentArea")

    for _, frame in ipairs({header, tabBar, content}) do
        if frame then
            frame.Position = UDim2.new(frame.Position.X.Scale, frame.Position.X.Offset, frame.Position.Y.Scale, frame.Position.Y.Offset - 50)
            frame.BackgroundTransparency = 1
            TweenService:Create(frame, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Position = UDim2.new(frame.Position.X.Scale, frame.Position.X.Offset, frame.Position.Y.Scale, frame.Position.Y.Offset + 50),
                BackgroundTransparency = frame.BackgroundTransparency,
            }):Play()
        end
    end
end

function Inventory:Hide()
    if not self.isVisible then return end
    self.isVisible = false

    self:HideDetailPanel()

    -- Animate out
    local header = self.screenGui:FindFirstChild("Header")
    local tabBar = self.screenGui:FindFirstChild("TabBar")
    local content = self.screenGui:FindFirstChild("ContentArea")

    for _, frame in ipairs({header, tabBar, content}) do
        if frame then
            TweenService:Create(frame, TweenInfo.new(0.2), {
                Position = UDim2.new(frame.Position.X.Scale, frame.Position.X.Offset, frame.Position.Y.Scale, frame.Position.Y.Offset - 50),
                BackgroundTransparency = 1,
            }):Play()
        end
    end

    task.wait(0.2)
    self.screenGui.Enabled = false
end

function Inventory:Destroy()
    if self.screenGui then
        self.screenGui:Destroy()
    end
end

return Inventory