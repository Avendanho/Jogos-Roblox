--!strict
-- TradingUI: Player-to-player trading screen

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)

local TradingUI = {}
TradingUI.__index = TradingUI

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function TradingUI.new()
    local self = setmetatable({}, TradingUI)
    self.screenGui = nil
    self.isVisible = false
    self.tradePartner = nil
    self.tradeState = "idle" -- idle, requesting, active, confirming, completed
    self.myOffer = {}
    self.theirOffer = {}
    self.myConfirmed = false
    self.theirConfirmed = false
    return self
end

function TradingUI:Initialize()
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "TradingUI"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 20
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    self:CreateBackground()
    self:CreateTradeFrame()
    self:CreateRequestModal()

    RemoteGateway.OnClientEvent("TradeRequestReceived", function(data: { [string]: any })
        self:ShowRequestModal(data)
    end)

    RemoteGateway.OnClientEvent("TradeStarted", function(data: { [string]: any })
        self:StartTrade(data)
    end)

    RemoteGateway.OnClientEvent("TradeOfferUpdated", function(data: { [string]: any })
        self:UpdateOffer(data)
    end)

    RemoteGateway.OnClientEvent("TradeConfirmed", function(data: { [string]: any })
        self:OnConfirm(data)
    end)

    RemoteGateway.OnClientEvent("TradeCompleted", function(data: { [string]: any })
        self:OnComplete(data)
    end)

    RemoteGateway.OnClientEvent("TradeCancelled", function()
        self:CancelTrade()
    end)

    return self
end

function TradingUI:CreateBackground()
    local colors = UIComponents.GetColors()

    local bg = Instance.new("Frame")
    bg.Name = "Background"
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = colors.neutral950
    bg.BackgroundTransparency = 0.3
    bg.BorderSizePixel = 0
    bg.ZIndex = 20
    bg.Parent = self.screenGui
end

function TradingUI:CreateTradeFrame()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "TradeFrame"
    frame.Size = UDim2.new(0, 900, 0, 600)
    frame.Position = UDim2.new(0.5, -450, 0.5, -300)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.1
    frame.Visible = false
    frame.ZIndex = 22
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "xl")
    UIComponents.applyStroke(frame, colors.primary, 2)

    UIComponents.applyPadding(frame, "lg")

    -- Header
    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 60)
    header.BackgroundTransparency = 1
    header.Parent = frame

    local headerLayout = Instance.new("UIListLayout")
    headerLayout.FillDirection = Enum.FillDirection.Horizontal
    headerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    headerLayout.Padding = UDim.new(0, 16)
    headerLayout.Parent = header

    local title = Instance.new("TextLabel")
    title.Text = UIComponents.L("trading.title")
    title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    title.TextSize = 28
    title.TextColor3 = colors.textPrimary
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(0, 200, 1, 0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- Status indicator
    self.statusLabel = Instance.new("TextLabel")
    self.statusLabel.Name = "StatusLabel"
    self.statusLabel.Text = UIComponents.L("trading.waiting")
    self.statusLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.statusLabel.TextSize = 16
    self.statusLabel.TextColor3 = colors.warning
    self.statusLabel.BackgroundTransparency = 1
    self.statusLabel.Size = UDim2.new(1, -220, 1, 0)
    self.statusLabel.TextXAlignment = Enum.TextXAlignment.Center
    self.statusLabel.Parent = header

    -- Close button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Text = "✕"
    closeBtn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    closeBtn.TextSize = 24
    closeBtn.TextColor3 = colors.textSecondary
    closeBtn.BackgroundTransparency = 1
    closeBtn.Size = UDim2.new(0, 40, 0, 40)
    closeBtn.Parent = header

    closeBtn.MouseButton1Click:Connect(function()
        self:CancelTrade()
    end)

    -- Main trade area (two columns)
    local tradeArea = Instance.new("Frame")
    tradeArea.Name = "TradeArea"
    tradeArea.Size = UDim2.new(1, 0, 1, -140)
    tradeArea.Position = UDim2.new(0, 0, 0, 70)
    tradeArea.BackgroundTransparency = 1
    tradeArea.Parent = frame

    local tradeLayout = Instance.new("UIListLayout")
    tradeLayout.FillDirection = Enum.FillDirection.Horizontal
    tradeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    tradeLayout.VerticalAlignment = Enum.VerticalAlignment.Top
    tradeLayout.Padding = UDim.new(0, 24)
    tradeLayout.Parent = tradeArea

    -- My side
    self.mySide = self:CreateTradeSide(tradeArea, true)
    -- Their side
    self.theirSide = self:CreateTradeSide(tradeArea, false)

    -- Bottom action bar
    local actionBar = Instance.new("Frame")
    actionBar.Name = "ActionBar"
    actionBar.Size = UDim2.new(1, 0, 0, 60)
    actionBar.Position = UDim2.new(0, 0, 1, -60)
    actionBar.BackgroundTransparency = 1
    actionBar.Parent = frame

    local actionLayout = Instance.new("UIListLayout")
    actionLayout.FillDirection = Enum.FillDirection.Horizontal
    actionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    actionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    actionLayout.Padding = UDim.new(0, 16)
    actionLayout.Parent = actionBar

    -- Confirm button
    self.confirmBtn = UIComponents.CreateButton({
        text = UIComponents.L("trading.confirm"),
        variant = "success",
        sizeVariant = "lg",
        size = UDim2.new(0, 180, 0, 50),
        onClick = function()
            self:ToggleConfirm()
        end,
        parent = actionBar,
    })

    -- Cancel button
    self.cancelBtn = UIComponents.CreateButton({
        text = UIComponents.L("trading.cancel"),
        variant = "danger",
        sizeVariant = "lg",
        size = UDim2.new(0, 180, 0, 50),
        onClick = function()
            self:CancelTrade()
        end,
        parent = actionBar,
    })

    self.tradeFrame = frame
end

function TradingUI:CreateTradeSide(parent: Instance, isMe: boolean): Frame
    local colors = UIComponents.GetColors()

    local side = Instance.new("Frame")
    side.Name = isMe and "MySide" or "TheirSide"
    side.Size = UDim2.new(0.5, -12, 1, 0)
    side.BackgroundColor3 = colors.backgroundPrimary
    side.BackgroundTransparency = 0.3
    UIComponents.applyCorner(side, "lg")
    UIComponents.applyStroke(side, isMe and colors.primary or colors.secondary, 1, 0.3)
    side.Parent = parent

    UIComponents.applyPadding(side, "md")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 12)
    layout.Parent = side

    -- Player info
    local playerFrame = Instance.new("Frame")
    playerFrame.Size = UDim2.new(1, 0, 0, 60)
    playerFrame.BackgroundTransparency = 1
    playerFrame.Parent = side

    local playerLayout = Instance.new("UIListLayout")
    playerLayout.FillDirection = Enum.FillDirection.Horizontal
    playerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    playerLayout.Padding = UDim.new(0, 12)
    playerLayout.Parent = playerFrame

    local avatar = Instance.new("ImageLabel")
    avatar.Name = "Avatar"
    avatar.Size = UDim2.new(0, 50, 0, 50)
    avatar.BackgroundTransparency = 1
    UIComponents.applyCorner(avatar, "full")
    avatar.Parent = playerFrame

    local name = Instance.new("TextLabel")
    name.Name = "Name"
    name.Text = isMe and player.DisplayName or UIComponents.L("trading.waiting_player")
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    name.TextSize = 18
    name.TextColor3 = colors.textPrimary
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, -70, 1, 0)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = playerFrame

    -- Confirmed indicator
    local confirmed = Instance.new("Frame")
    confirmed.Name = "Confirmed"
    confirmed.Size = UDim2.new(1, 0, 0, 40)
    confirmed.BackgroundTransparency = 1
    confirmed.Visible = false
    confirmed.Parent = side

    local checkIcon = Instance.new("TextLabel")
    checkIcon.Text = "✅"
    checkIcon.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    checkIcon.TextSize = 24
    checkIcon.BackgroundTransparency = 1
    checkIcon.Size = UDim2.new(0, 40, 1, 0)
    checkIcon.Parent = confirmed

    local confirmedText = Instance.new("TextLabel")
    confirmedText.Name = "ConfirmedText"
    confirmedText.Text = UIComponents.L("trading.confirmed")
    confirmedText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    confirmedText.TextSize = 16
    confirmedText.TextColor3 = colors.success
    confirmedText.BackgroundTransparency = 1
    confirmedText.Size = UDim2.new(1, -50, 1, 0)
    confirmedText.Position = UDim2.new(0, 40, 0, 0)
    confirmedText.TextXAlignment = Enum.TextXAlignment.Left
    confirmedText.Parent = confirmed

    -- Offer items
    local offerFrame = Instance.new("Frame")
    offerFrame.Name = "OfferFrame"
    offerFrame.Size = UDim2.new(1, 0, 1, -120)
    offerFrame.BackgroundTransparency = 1
    offerFrame.Parent = side

    local offerTitle = Instance.new("TextLabel")
    offerTitle.Text = isMe and UIComponents.L("trading.your_offer") or UIComponents.L("trading.their_offer")
    offerTitle.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    offerTitle.TextSize = 14
    offerTitle.TextColor3 = colors.textSecondary
    offerTitle.BackgroundTransparency = 1
    offerTitle.Size = UDim2.new(1, 0, 0, 24)
    offerTitle.TextXAlignment = Enum.TextXAlignment.Left
    offerTitle.Parent = offerFrame

    local itemsScroll = Instance.new("ScrollingFrame")
    itemsScroll.Name = "ItemsScroll"
    itemsScroll.Size = UDim2.new(1, 0, 1, -30)
    itemsScroll.Position = UDim2.new(0, 0, 0, 30)
    itemsScroll.BackgroundTransparency = 1
    itemsScroll.BorderSizePixel = 0
    itemsScroll.ScrollBarThickness = 6
    itemsScroll.ScrollBarImageColor3 = colors.primary
    itemsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    itemsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    itemsScroll.Parent = offerFrame

    UIComponents.applyPadding(itemsScroll, "sm")

    local itemsLayout = Instance.new("UIListLayout")
    itemsLayout.Padding = UDim.new(0, 8)
    itemsLayout.Parent = itemsScroll

    -- Add item button (only for my side)
    if isMe then
        local addBtn = UIComponents.CreateButton({
            text = UIComponents.L("trading.add_item"),
            variant = "outline",
            sizeVariant = "md",
            size = UDim2.new(1, 0, 0, 40),
            onClick = function()
                self:ShowAddItemModal()
            end,
            parent = itemsScroll,
        })
        addBtn.LayoutOrder = 999
        self.myAddButton = addBtn
    end

    if isMe then
        self.myItemsScroll = itemsScroll
        self.myConfirmedFrame = confirmed
    else
        self.theirItemsScroll = itemsScroll
        self.theirConfirmedFrame = confirmed
    end

    side.Parent = parent
    return side
end

function TradingUI:CreateRequestModal()
    local modal = UIComponents.CreateModal({
        title = UIComponents.L("trading.request_title"),
        size = UDim2.new(0, 400, 0, 250),
        showCloseButton = true,
        closeOnBackdrop = true,
    })

    local colors = UIComponents.GetColors()
    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, 0, 1, 0)
    content.BackgroundTransparency = 1
    content.Parent = modal.frame:FindFirstChild("ModalFrame"):FindFirstChild("Content")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 16)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Parent = content

    -- Requester info
    self.requesterFrame = Instance.new("Frame")
    self.requesterFrame.Size = UDim2.new(1, 0, 0, 80)
    self.requesterFrame.BackgroundTransparency = 1
    self.requesterFrame.Parent = content

    local reqLayout = Instance.new("UIListLayout")
    reqLayout.FillDirection = Enum.FillDirection.Horizontal
    reqLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    reqLayout.Padding = UDim.new(0, 16)
    reqLayout.Parent = self.requesterFrame

    self.requesterAvatar = Instance.new("ImageLabel")
    self.requesterAvatar.Size = UDim2.new(0, 60, 0, 60)
    self.requesterAvatar.BackgroundTransparency = 1
    UIComponents.applyCorner(self.requesterAvatar, "full")
    self.requesterAvatar.Parent = self.requesterFrame

    self.requesterName = Instance.new("TextLabel")
    self.requesterName.Text = ""
    self.requesterName.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.requesterName.TextSize = 20
    self.requesterName.TextColor3 = colors.textPrimary
    self.requesterName.BackgroundTransparency = 1
    self.requesterName.Size = UDim2.new(1, -80, 1, 0)
    self.requesterName.TextXAlignment = Enum.TextXAlignment.Left
    self.requesterName.Parent = self.requesterFrame

    -- Message
    self.requestMessage = Instance.new("TextLabel")
    self.requestMessage.Text = UIComponents.L("trading.request_message")
    self.requestMessage.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    self.requestMessage.TextSize = 16
    self.requestMessage.TextColor3 = colors.textSecondary
    self.requestMessage.BackgroundTransparency = 1
    self.requestMessage.Size = UDim2.new(1, 0, 0, 40)
    self.requestMessage.TextXAlignment = Enum.TextXAlignment.Center
    self.requestMessage.TextWrapped = true
    self.requestMessage.Parent = content

    -- Buttons
    local btnFrame = Instance.new("Frame")
    btnFrame.Size = UDim2.new(1, 0, 0, 50)
    btnFrame.BackgroundTransparency = 1
    btnFrame.Parent = content

    local btnLayout = Instance.new("UIListLayout")
    btnLayout.FillDirection = Enum.FillDirection.Horizontal
    btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    btnLayout.Padding = UDim.new(0, 16)
    btnLayout.Parent = btnFrame

    self.acceptBtn = UIComponents.CreateButton({
        text = UIComponents.L("trading.accept"),
        variant = "success",
        sizeVariant = "lg",
        size = UDim2.new(0, 140, 0, 50),
        onClick = function()
            RemoteGateway.FireServer("AcceptTradeRequest")
            modal.close()
        end,
        parent = btnFrame,
    })

    self.declineBtn = UIComponents.CreateButton({
        text = UIComponents.L("trading.decline"),
        variant = "danger",
        sizeVariant = "lg",
        size = UDim2.new(0, 140, 0, 50),
        onClick = function()
            RemoteGateway.FireServer("DeclineTradeRequest")
            modal.close()
        end,
        parent = btnFrame,
    })

    self.requestModal = modal
end

function TradingUI:ShowRequestModal(data: { [string]: any })
    self.tradePartner = data.requesterId
    self.requesterName.Text = data.requesterName
    self.requesterAvatar.Image = data.requesterAvatar or "rbxassetid://0"

    self.requestModal.frame.Parent = playerGui
end

function TradingUI:StartTrade(data: { [string]: any })
    self.tradePartner = data.partnerId
    self.tradeState = "active"
    self.myOffer = {}
    self.theirOffer = {}
    self.myConfirmed = false
    self.theirConfirmed = false

    -- Update partner info
    local theirName = self.theirSide:FindFirstChild("Name", true)
    if theirName then
        theirName.Text = data.partnerName
    end
    local theirAvatar = self.theirSide:FindFirstChild("Avatar", true)
    if theirAvatar then
        theirAvatar.Image = data.partnerAvatar or "rbxassetid://0"
    end

    -- Update my info
    local myName = self.mySide:FindFirstChild("Name", true)
    if myName then
        myName.Text = player.DisplayName
    end
    local myAvatar = self.mySide:FindFirstChild("Avatar", true)
    if myAvatar then
        myAvatar.Image = player:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
    end

    self:UpdateStatus(UIComponents.L("trading.trade_active"))
    self:UpdateConfirmButton()
    self:UpdateConfirmedIndicators()

    self.tradeFrame.Visible = true
    self.tradeFrame.Parent = self.screenGui
    self.screenGui.Enabled = true

    -- Animate in
    self.tradeFrame.Size = UDim2.new(0, 0, 0, 0)
    TweenService:Create(self.tradeFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 900, 0, 600)
    }):Play()
end

function TradingUI:UpdateOffer(data: { [string]: any })
    if data.playerId == player.UserId then
        self.myOffer = data.offer
        self:RenderOffer(self.mySide, self.myOffer, true)
    else
        self.theirOffer = data.offer
        self:RenderOffer(self.theirSide, self.theirOffer, false)
    end

    -- Reset confirmations on offer change
    if self.tradeState == "confirming" then
        self.tradeState = "active"
        self.myConfirmed = false
        self.theirConfirmed = false
        self:UpdateConfirmButton()
        self:UpdateConfirmedIndicators()
    end
end

function TradingUI:RenderOffer(side: Frame, offer: { [string]: any }, isMe: boolean)
    local itemsScroll = side:FindFirstChild("ItemsScroll", true)
    if not itemsScroll then return end

    -- Clear existing items (keep add button)
    for _, child in ipairs(itemsScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    for _, item in ipairs(offer) do
        self:CreateOfferItem(item, itemsScroll, isMe)
    end
end

function TradingUI:CreateOfferItem(item: { [string]: any }, parent: ScrollingFrame, isMe: boolean)
    local colors = UIComponents.GetColors()

    local itemFrame = Instance.new("Frame")
    itemFrame.Name = "OfferItem_" .. item.id
    itemFrame.Size = UDim2.new(1, 0, 0, 60)
    itemFrame.BackgroundColor3 = colors.backgroundCard
    itemFrame.BackgroundTransparency = 0.5
    UIComponents.applyCorner(itemFrame, "md")
    itemFrame.Parent = parent

    UIComponents.applyPadding(itemFrame, "sm")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 12)
    layout.Parent = itemFrame

    -- Image
    local img = Instance.new("ImageLabel")
    img.Image = item.image or "rbxassetid://0"
    img.Size = UDim2.new(0, 44, 0, 44)
    img.BackgroundTransparency = 1
    img.ScaleType = Enum.ScaleType.Fit
    UIComponents.applyCorner(img, "sm")
    img.Parent = itemFrame

    -- Info
    local infoFrame = Instance.new("Frame")
    infoFrame.Size = UDim2.new(1, -100, 1, 0)
    infoFrame.BackgroundTransparency = 1
    infoFrame.Parent = itemFrame

    local infoLayout = Instance.new("UIListLayout")
    infoLayout.Padding = UDim.new(0, 2)
    infoLayout.Parent = infoFrame

    local name = Instance.new("TextLabel")
    name.Text = item.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    name.TextSize = 14
    name.TextColor3 = colors.textPrimary
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 20)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextTruncate = Enum.TextTruncate.AtEnd
    name.Parent = infoFrame

    local details = Instance.new("TextLabel")
    details.Text = string.format("%s • %s", item.type, UIComponents.FormatNumber(item.value or 0))
    details.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    details.TextSize = 12
    details.TextColor3 = colors.textSecondary
    details.BackgroundTransparency = 1
    details.Size = UDim2.new(1, 0, 0, 16)
    details.TextXAlignment = Enum.TextXAlignment.Left
    details.Parent = infoFrame

    -- Quantity
    local qty = Instance.new("TextLabel")
    qty.Text = "x" .. (item.quantity or 1)
    qty.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    qty.TextSize = 14
    qty.TextColor3 = colors.primary
    qty.BackgroundTransparency = 1
    qty.Size = UDim2.new(0, 40, 1, 0)
    qty.TextXAlignment = Enum.TextXAlignment.Center
    qty.Parent = itemFrame

    -- Remove button (my items only)
    if isMe then
        local removeBtn = Instance.new("TextButton")
        removeBtn.Text = "✕"
        removeBtn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        removeBtn.TextSize = 16
        removeBtn.TextColor3 = colors.error
        removeBtn.BackgroundTransparency = 1
        removeBtn.Size = UDim2.new(0, 32, 0, 32)
        removeBtn.Parent = itemFrame

        removeBtn.MouseButton1Click:Connect(function()
            RemoteGateway.FireServer("RemoveTradeItem", item.id)
        end)
    end
end

function TradingUI:ShowAddItemModal()
    UIComponents.ShowToast({
        message = UIComponents.L("trading.add_item_soon"),
        type = "info",
        duration = 2,
    })
end

function TradingUI:OnConfirm(data: { [string]: any })
    if data.playerId == player.UserId then
        self.myConfirmed = data.confirmed
    else
        self.theirConfirmed = data.confirmed
    end

    if self.myConfirmed and self.theirConfirmed then
        self.tradeState = "confirming"
        self:UpdateStatus(UIComponents.L("trading.both_confirmed"))
    else
        self.tradeState = "active"
        self:UpdateStatus(UIComponents.L("trading.waiting_confirm"))
    end

    self:UpdateConfirmButton()
    self:UpdateConfirmedIndicators()
end

function TradingUI:UpdateConfirmButton()
    if self.tradeState == "confirming" then
        self.confirmBtn.Text = UIComponents.L("trading.finalize")
        self.confirmBtn.BackgroundColor3 = UIComponents.GetColors().primary
    else
        self.confirmBtn.Text = self.myConfirmed and UIComponents.L("trading.unconfirm") or UIComponents.L("trading.confirm")
        self.confirmBtn.BackgroundColor3 = self.myConfirmed and UIComponents.GetColors().warning or UIComponents.GetColors().success
    end
end

function TradingUI:UpdateConfirmedIndicators()
    if self.myConfirmedFrame then
        self.myConfirmedFrame.Visible = self.myConfirmed
    end
    if self.theirConfirmedFrame then
        self.theirConfirmedFrame.Visible = self.theirConfirmed
    end
end

function TradingUI:ToggleConfirm()
    if self.tradeState == "confirming" then
        RemoteGateway.FireServer("FinalizeTrade")
    else
        RemoteGateway.FireServer("ConfirmTrade", not self.myConfirmed)
    end
end

function TradingUI:OnComplete(data: { [string]: any })
    self:UpdateStatus(UIComponents.L("trading.completed"))

    UIComponents.ShowToast({
        message = UIComponents.L("trading.trade_complete"),
        type = "success",
        duration = 3,
    })

    task.wait(2)
    self:CloseTrade()
end

function TradingUI:CancelTrade()
    if self.tradeState ~= "idle" then
        RemoteGateway.FireServer("CancelTrade")
    end
    self:CloseTrade()
end

function TradingUI:CloseTrade()
    self.tradeState = "idle"
    self.tradePartner = nil
    self.myOffer = {}
    self.theirOffer = {}
    self.myConfirmed = false
    self.theirConfirmed = false

    if self.tradeFrame then
        TweenService:Create(self.tradeFrame, TweenInfo.new(0.2), { Size = UDim2.new(0, 0, 0, 0) }):Play()
        task.wait(0.2)
        self.tradeFrame.Visible = false
    end

    self.screenGui.Enabled = false
end

function TradingUI:UpdateStatus(text: string)
    self.statusLabel.Text = text
end

function TradingUI:Show()
    -- Trading UI is shown via events
end

function TradingUI:Hide()
    self:CloseTrade()
end

function TradingUI:Destroy()
    if self.screenGui then
        self.screenGui:Destroy()
    end
    if self.requestModal and self.requestModal.frame then
        self.requestModal.frame:Destroy()
    end
end

return TradingUI