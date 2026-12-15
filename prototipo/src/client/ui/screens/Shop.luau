--!strict
-- Shop: In-game shop with gamepasses, developer products, and cosmetics

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)
local MonetizationConfig = Config.GetMonetizationConfig()

local Shop = {}
Shop.__index = Shop

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function Shop.new()
    local self = setmetatable({}, Shop)
    self.screenGui = nil
    self.isVisible = false
    self.currentCategory = "featured"
    self.shopItems = {}
    self.selectedItem = nil
    return self
end

function Shop:Initialize()
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "Shop"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 15
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    self:CreateBackground()
    self:CreateHeader()
    self:CreateCategoryTabs()
    self:CreateShopGrid()
    self:CreateItemDetailModal()
    self:CreatePurchaseModal()

    RemoteGateway.OnClientEvent("ShopOpened", function()
        self:Show()
    end)

    RemoteGateway.OnClientEvent("ShopClosed", function()
        self:Hide()
    end)

    RemoteGateway.OnClientEvent("ShopItemsUpdated", function(items: { [string]: any })
        self:UpdateShopItems(items)
    end)

    RemoteGateway.OnClientEvent("PurchaseCompleted", function(data: { [string]: any })
        self:OnPurchaseComplete(data)
    end)

    -- Load shop config
    self:LoadShopConfig()

    return self
end

function Shop:LoadShopConfig()
    -- Build shop items from MonetizationConfig
    self.shopItems = {}

    -- Gamepasses
    for _, gp in ipairs(MonetizationConfig.GetGamepasses()) do
        table.insert(self.shopItems, {
            id = "gamepass_" .. gp.id,
            type = "gamepass",
            name = gp.name,
            description = gp.description,
            price = gp.price,
            currency = "Robux",
            image = gp.image,
            category = gp.category,
            gamepassId = gp.gamepassId,
        })
    end

    -- Developer Products
    for _, dp in ipairs(MonetizationConfig.GetDeveloperProducts()) do
        table.insert(self.shopItems, {
            id = "devproduct_" .. dp.id,
            type = "devproduct",
            name = dp.name,
            description = dp.description,
            price = dp.price,
            currency = "Robux",
            image = dp.image,
            category = dp.category,
            productId = dp.productId,
        })
    end

    -- In-game currency packs (coins/gems)
    local currencyPacks = MonetizationConfig.GetCurrencyPacks()
    for _, pack in ipairs(currencyPacks) do
        table.insert(self.shopItems, {
            id = "currency_" .. pack.id,
            type = "currency",
            name = pack.name,
            description = pack.description,
            price = pack.price,
            currency = "Robux",
            image = pack.image,
            category = "currency",
            currencyType = pack.currencyType,
            amount = pack.amount,
            bonus = pack.bonus,
        })
    end

    -- Cosmetics
    local cosmetics = MonetizationConfig.GetCosmetics()
    for _, cosmetic in ipairs(cosmetics) do
        table.insert(self.shopItems, {
            id = "cosmetic_" .. cosmetic.id,
            type = "cosmetic",
            name = cosmetic.name,
            description = cosmetic.description,
            price = cosmetic.price,
            currency = cosmetic.currency,
            image = cosmetic.image,
            category = "cosmetics",
            cosmeticType = cosmetic.type,
            rarity = cosmetic.rarity,
        })
    end
end

function Shop:CreateBackground()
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

function Shop:CreateHeader()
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

    local title = Instance.new("TextLabel")
    title.Text = UIComponents.L("shop.title")
    title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    title.TextSize = 32
    title.TextColor3 = colors.textPrimary
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(0, 200, 1, 0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- Currency displays
    local currencyFrame = Instance.new("Frame")
    currencyFrame.Name = "CurrencyFrame"
    currencyFrame.Size = UDim2.new(1, -250, 1, 0)
    currencyFrame.BackgroundTransparency = 1
    currencyFrame.Parent = header

    local currencyLayout = Instance.new("UIListLayout")
    currencyLayout.FillDirection = Enum.FillDirection.Horizontal
    currencyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    currencyLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    currencyLayout.Padding = UDim.new(0, 24)
    currencyLayout.Parent = currencyFrame

    -- Robux
    self.robuxLabel = Instance.new("TextLabel")
    self.robuxLabel.Name = "RobuxLabel"
    self.robuxLabel.Text = UIComponents.L("shop.robux", { amount = player:GetAttribute("Robux") or 0 })
    self.robuxLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.robuxLabel.TextSize = 18
    self.robuxLabel.TextColor3 = Color3.fromRGB(0, 170, 255)
    self.robuxLabel.BackgroundTransparency = 1
    self.robuxLabel.Size = UDim2.new(0, 120, 1, 0)
    self.robuxLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.robuxLabel.Parent = currencyFrame

    -- Coins
    self.coinsLabel = Instance.new("TextLabel")
    self.coinsLabel.Name = "CoinsLabel"
    self.coinsLabel.Text = UIComponents.L("shop.coins", { amount = UIComponents.FormatNumber(player:GetAttribute("Coins") or 0) })
    self.coinsLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.coinsLabel.TextSize = 18
    self.coinsLabel.TextColor3 = colors.warning
    self.coinsLabel.BackgroundTransparency = 1
    self.coinsLabel.Size = UDim2.new(0, 150, 1, 0)
    self.coinsLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.coinsLabel.Parent = currencyFrame

    -- Gems
    self.gemsLabel = Instance.new("TextLabel")
    self.gemsLabel.Name = "GemsLabel"
    self.gemsLabel.Text = UIComponents.L("shop.gems", { amount = UIComponents.FormatNumber(player:GetAttribute("Gems") or 0) })
    self.gemsLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.gemsLabel.TextSize = 18
    self.gemsLabel.TextColor3 = Color3.fromRGB(0, 255, 200)
    self.gemsLabel.BackgroundTransparency = 1
    self.gemsLabel.Size = UDim2.new(0, 120, 1, 0)
    self.gemsLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.gemsLabel.Parent = currencyFrame
end

function Shop:CreateCategoryTabs()
    local tabFrame = Instance.new("Frame")
    tabFrame.Name = "CategoryTabs"
    tabFrame.Size = UDim2.new(1, -40, 0, 50)
    tabFrame.Position = UDim2.new(0, 20, 0, 130)
    tabFrame.BackgroundTransparency = 1
    tabFrame.ZIndex = 20
    tabFrame.Parent = self.screenGui

    local categories = MonetizationConfig.GetCategories()
    local tabs = {}
    for _, cat in ipairs(categories) do
        table.insert(tabs, {
            id = cat.id,
            label = cat.name,
            icon = cat.icon,
        })
    end

    UIComponents.CreateTabBar({
        tabs = tabs,
        selectedId = self.currentCategory,
        onTabChanged = function(id)
            self.currentCategory = id
            self:RefreshShopGrid()
        end,
        size = UDim2.new(1, 0, 1, 0),
        parent = tabFrame,
    })
end

function Shop:CreateShopGrid()
    local colors = UIComponents.GetColors()

    local gridFrame = Instance.new("Frame")
    gridFrame.Name = "GridFrame"
    gridFrame.Size = UDim2.new(1, -40, 1, -250)
    gridFrame.Position = UDim2.new(0, 20, 0, 190)
    gridFrame.BackgroundColor3 = colors.backgroundCard
    gridFrame.BackgroundTransparency = 0.3
    gridFrame.ZIndex = 18
    gridFrame.Parent = self.screenGui

    UIComponents.applyCorner(gridFrame, "lg")
    UIComponents.applyStroke(gridFrame, colors.borderLight, 1, 0.5)

    self.gridScroll = Instance.new("ScrollingFrame")
    self.gridScroll.Name = "GridScroll"
    self.gridScroll.Size = UDim2.new(1, 0, 1, 0)
    self.gridScroll.BackgroundTransparency = 1
    self.gridScroll.BorderSizePixel = 0
    self.gridScroll.ScrollBarThickness = 6
    self.gridScroll.ScrollBarImageColor3 = colors.primary
    self.gridScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.gridScroll.Parent = gridFrame

    UIComponents.applyPadding(self.gridScroll, "md")

    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0, 200, 0, 280)
    gridLayout.CellPadding = UDim2.new(0, 16, 0, 16)
    gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.Parent = self.gridScroll

    self.gridFrame = gridFrame
end

function Shop:CreateItemDetailModal()
    -- Will be created dynamically when needed
end

function Shop:CreatePurchaseModal()
    -- Will be created dynamically when needed
end

function Shop:UpdateShopItems(items: { [string]: any })
    -- Merge server data with config
    for _, item in ipairs(items) do
        for i, shopItem in ipairs(self.shopItems) do
            if shopItem.id == item.id then
                local merged = table.clone(shopItem)
                for k, v in pairs(item) do
                    merged[k] = v
                end
                self.shopItems[i] = merged
                break
            end
        end
    end
    self:RefreshShopGrid()
end

function Shop:RefreshShopGrid()
    -- Clear
    for _, child in ipairs(self.gridScroll:GetChildren()) do
        if child:IsA("Frame") or child:IsA("ImageButton") then
            child:Destroy()
        end
    end

    -- Filter by category
    local filtered = {}
    for _, item in ipairs(self.shopItems) do
        if self.currentCategory == "featured" or item.category == self.currentCategory then
            table.insert(filtered, item)
        end
    end

    -- Sort: featured first, then by price
    table.sort(filtered, function(a, b)
        if a.featured ~= b.featured then return a.featured end
        return (a.price or 0) < (b.price or 0)
    end)

    for i, item in ipairs(filtered) do
        self:CreateShopItemCard(item, i)
    end
end

function Shop:CreateShopItemCard(item: { [string]: any }, index: number)
    local colors = UIComponents.GetColors()

    local card = Instance.new("Frame")
    card.Name = "ShopItem_" .. item.id
    card.Size = UDim2.new(0, 200, 0, 280)
    card.BackgroundColor3 = colors.backgroundCard
    card.BackgroundTransparency = 0.3
    card.LayoutOrder = index
    card.ZIndex = 20
    card.Parent = self.gridScroll

    UIComponents.applyCorner(card, "md")
    UIComponents.applyStroke(card, colors.borderLight, 1, 0.5)

    -- Rarity border
    if item.rarity then
        local rarityColor = self:GetRarityColor(item.rarity)
        UIComponents.applyStroke(card, rarityColor, 2, 0.5)
    end

    -- Featured badge
    if item.featured then
        local badge = Instance.new("Frame")
        badge.Name = "FeaturedBadge"
        badge.Size = UDim2.new(0, 70, 0, 24)
        badge.Position = UDim2.new(0, 8, 0, 8)
        badge.BackgroundColor3 = colors.warning
        UIComponents.applyCorner(badge, "full")
        badge.Parent = card

        local badgeText = Instance.new("TextLabel")
        badgeText.Text = UIComponents.L("shop.featured")
        badgeText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        badgeText.TextSize = 10
        badgeText.TextColor3 = colors.neutral950
        badgeText.BackgroundTransparency = 1
        badgeText.Size = UDim2.new(1, 0, 1, 0)
        badgeText.Parent = badge
    end

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = card

    UIComponents.applyPadding(card, "md")

    -- Image
    local img = Instance.new("ImageLabel")
    img.Name = "ItemImage"
    img.Image = item.image or "rbxassetid://0"
    img.Size = UDim2.new(1, 0, 0, 140)
    img.BackgroundTransparency = 1
    img.ScaleType = Enum.ScaleType.Fit
    img.Parent = card

    -- Name
    local name = Instance.new("TextLabel")
    name.Name = "ItemName"
    name.Text = item.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    name.TextSize = 14
    name.TextColor3 = colors.textPrimary
    name.TextXAlignment = Enum.TextXAlignment.Center
    name.TextWrapped = true
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 36)
    name.Parent = card

    -- Description
    local desc = Instance.new("TextLabel")
    desc.Name = "ItemDesc"
    desc.Text = item.description
    desc.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    desc.TextSize = 11
    desc.TextColor3 = colors.textSecondary
    desc.TextXAlignment = Enum.TextXAlignment.Center
    desc.TextWrapped = true
    desc.BackgroundTransparency = 1
    desc.Size = UDim2.new(1, 0, 0, 36)
    desc.Parent = card

    -- Price
    local priceFrame = Instance.new("Frame")
    priceFrame.Name = "PriceFrame"
    priceFrame.Size = UDim2.new(1, 0, 0, 30)
    priceFrame.BackgroundTransparency = 1
    priceFrame.Parent = card

    local priceLayout = Instance.new("UIListLayout")
    priceLayout.FillDirection = Enum.FillDirection.Horizontal
    priceLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    priceLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    priceLayout.Padding = UDim.new(0, 4)
    priceLayout.Parent = priceFrame

    local priceIcon = Instance.new("TextLabel")
    priceIcon.Text = item.currency == "Robux" and "💎" or (item.currency == "Coins" and "💰" or "💎")
    priceIcon.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    priceIcon.TextSize = 16
    priceIcon.BackgroundTransparency = 1
    priceIcon.Size = UDim2.new(0, 20, 1, 0)
    priceIcon.Parent = priceFrame

    local priceText = Instance.new("TextLabel")
    priceText.Name = "PriceText"
    priceText.Text = UIComponents.FormatNumber(item.price or 0)
    priceText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    priceText.TextSize = 18
    priceText.TextColor3 = item.currency == "Robux" and Color3.fromRGB(0, 170, 255) or colors.warning
    priceText.BackgroundTransparency = 1
    priceText.Size = UDim2.new(0, 80, 1, 0)
    priceText.TextXAlignment = Enum.TextXAlignment.Left
    priceText.Parent = priceFrame

    -- Bonus badge
    if item.bonus and item.bonus > 0 then
        local bonus = Instance.new("TextLabel")
        bonus.Text = "+" .. item.bonus .. "% " .. UIComponents.L("shop.bonus")
        bonus.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        bonus.TextSize = 11
        bonus.TextColor3 = colors.success
        bonus.BackgroundTransparency = 1
        bonus.Size = UDim2.new(1, 0, 0, 18)
        bonus.TextXAlignment = Enum.TextXAlignment.Center
        bonus.Parent = card
    end

    -- Buy button
    local buyBtn = UIComponents.CreateButton({
        text = item.currency == "Robux" and UIComponents.L("shop.buy_robux") or UIComponents.L("shop.buy"),
        variant = item.currency == "Robux" and "primary" or "success",
        sizeVariant = "md",
        size = UDim2.new(1, 0, 0, 40),
        onClick = function()
            self:InitiatePurchase(item)
        end,
        parent = card,
    })

    -- Hover effect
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
        TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 0.3 }):Play()
    end)

    clickArea.MouseButton1Click:Connect(function()
        self:ShowItemDetail(item)
    end)
end

function Shop:GetRarityColor(rarity: string): Color3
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

function Shop:ShowItemDetail(item: { [string]: any })
    local colors = UIComponents.GetColors()

    local modal = UIComponents.CreateModal({
        title = item.name,
        size = UDim2.new(0, 500, 0, 500),
        showCloseButton = true,
    })

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, 0, 1, 0)
    content.BackgroundTransparency = 1
    content.Parent = modal.frame:FindFirstChild("ModalFrame"):FindFirstChild("Content")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 16)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = content

    UIComponents.applyPadding(content, "md")

    -- Large image
    local img = Instance.new("ImageLabel")
    img.Image = item.image or "rbxassetid://0"
    img.Size = UDim2.new(0, 200, 0, 200)
    img.BackgroundTransparency = 1
    img.ScaleType = Enum.ScaleType.Fit
    img.Parent = content

    -- Description
    local desc = Instance.new("TextLabel")
    desc.Text = item.description
    desc.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    desc.TextSize = 16
    desc.TextColor3 = colors.textSecondary
    desc.TextWrapped = true
    desc.TextXAlignment = Enum.TextXAlignment.Center
    desc.BackgroundTransparency = 1
    desc.Size = UDim2.new(1, 0, 0, 60)
    desc.Parent = content

    -- Details
    local detailsFrame = Instance.new("Frame")
    detailsFrame.Size = UDim2.new(1, 0, 0, 80)
    detailsFrame.BackgroundTransparency = 1
    detailsFrame.Parent = content

    local detailsLayout = Instance.new("UIListLayout")
    detailsLayout.FillDirection = Enum.FillDirection.Horizontal
    detailsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    detailsLayout.Padding = UDim.new(0, 24)
    detailsLayout.Parent = detailsFrame

    local details = {
        { label = UIComponents.L("shop.type"), value = item.type },
        { label = UIComponents.L("shop.category"), value = item.category },
        { label = UIComponents.L("shop.currency"), value = item.currency },
    }

    for _, d in ipairs(details) do
        local dFrame = Instance.new("Frame")
        dFrame.Size = UDim2.new(0, 120, 1, 0)
        dFrame.BackgroundTransparency = 1
        dFrame.Parent = detailsFrame

        local dLayout = Instance.new("UIListLayout")
        dLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        dLayout.Padding = UDim.new(0, 4)
        dLayout.Parent = dFrame

        local dLabel = Instance.new("TextLabel")
        dLabel.Text = d.label
        dLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        dLabel.TextSize = 12
        dLabel.TextColor3 = colors.textTertiary
        dLabel.BackgroundTransparency = 1
        dLabel.Size = UDim2.new(1, 0, 0, 16)
        dLabel.TextXAlignment = Enum.TextXAlignment.Center
        dLabel.Parent = dFrame

        local dValue = Instance.new("TextLabel")
        dValue.Text = d.value
        dValue.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        dValue.TextSize = 14
        dValue.TextColor3 = colors.textPrimary
        dValue.BackgroundTransparency = 1
        dValue.Size = UDim2.new(1, 0, 0, 20)
        dValue.TextXAlignment = Enum.TextXAlignment.Center
        dValue.Parent = dFrame
    end

    -- Price and buy
    local buyFrame = Instance.new("Frame")
    buyFrame.Size = UDim2.new(1, 0, 0, 60)
    buyFrame.BackgroundTransparency = 1
    buyFrame.Parent = content

    local buyLayout = Instance.new("UIListLayout")
    buyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    buyLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    buyLayout.Padding = UDim.new(0, 12)
    buyLayout.Parent = buyFrame

    local priceLabel = Instance.new("TextLabel")
    priceLabel.Text = UIComponents.L("shop.price", { amount = UIComponents.FormatNumber(item.price), currency = item.currency })
    priceLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    priceLabel.TextSize = 24
    priceLabel.TextColor3 = item.currency == "Robux" and Color3.fromRGB(0, 170, 255) or colors.warning
    priceLabel.BackgroundTransparency = 1
    priceLabel.Size = UDim2.new(1, 0, 0, 30)
    priceLabel.TextXAlignment = Enum.TextXAlignment.Center
    priceLabel.Parent = buyFrame

    local buyBtn = UIComponents.CreateButton({
        text = item.currency == "Robux" and UIComponents.L("shop.buy_robux") or UIComponents.L("shop.buy"),
        variant = item.currency == "Robux" and "primary" or "success",
        sizeVariant = "lg",
        size = UDim2.new(0, 200, 0, 50),
        onClick = function()
            modal.close()
            self:InitiatePurchase(item)
        end,
        parent = buyFrame,
    })

    modal.frame.Parent = playerGui
end

function Shop:InitiatePurchase(item: { [string]: any })
    if item.currency == "Robux" then
        if item.type == "gamepass" then
            MarketplaceService:PromptGamePassPurchase(player, item.gamepassId)
        elseif item.type == "devproduct" or item.type == "currency" then
            MarketplaceService:PromptProductPurchase(player, item.productId)
        end
    else
        -- In-game currency purchase
        RemoteGateway.FireServer("PurchaseWithCurrency", {
            itemId = item.id,
            currency = item.currency,
        })
    end
end

function Shop:OnPurchaseComplete(data: { [string]: any })
    UIComponents.ShowToast({
        message = UIComponents.L("shop.purchase_success", { item = data.itemName }),
        type = "success",
        duration = 3,
    })

    -- Refresh currencies
    self:UpdateCurrencyDisplay()
end

function Shop:UpdateCurrencyDisplay()
    self.robuxLabel.Text = UIComponents.L("shop.robux", { amount = player:GetAttribute("Robux") or 0 })
    self.coinsLabel.Text = UIComponents.L("shop.coins", { amount = UIComponents.FormatNumber(player:GetAttribute("Coins") or 0) })
    self.gemsLabel.Text = UIComponents.L("shop.gems", { amount = UIComponents.FormatNumber(player:GetAttribute("Gems") or 0) })
end

function Shop:Show()
    if self.isVisible then return end
    self.isVisible = true
    self.screenGui.Enabled = true

    self:UpdateCurrencyDisplay()
    self:RefreshShopGrid()

    RemoteGateway.FireServer("RequestShopData")
end

function Shop:Hide()
    if not self.isVisible then return end
    self.isVisible = false
    self.screenGui.Enabled = false
end

function Shop:Destroy()
    if self.screenGui then
        self.screenGui:Destroy()
    end
end

return Shop