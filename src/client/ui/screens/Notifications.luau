--!strict
-- Notifications: In-game notification center and toast system

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIConfig = Config.GetUIConfig()
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)

local Notifications = {}
Notifications.__index = Notifications

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function Notifications.new()
    local self = setmetatable({}, Notifications)
    self.screenGui = nil
    self.notificationCenter = nil
    self.isCenterVisible = false
    self.notifications = {}
    self.unreadCount = 0
    self.toastQueue = {}
    self.maxToasts = 5
    return self
end

function Notifications:Initialize()
    -- Toast container (global, always on top)
    self:CreateToastContainer()

    -- Notification Center ScreenGui
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "NotificationCenter"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 25
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    self:CreateNotificationCenter()

    RemoteGateway.OnClientEvent("NotificationReceived", function(notification: { [string]: any })
        self:AddNotification(notification)
    end)

    RemoteGateway.OnClientEvent("NotificationsUpdated", function(notifications: { [string]: any })
        self:UpdateNotifications(notifications)
    end)

    RemoteGateway.OnClientEvent("NotificationCenterOpened", function()
        self:ShowCenter()
    end)

    RemoteGateway.OnClientEvent("NotificationCenterClosed", function()
        self:HideCenter()
    end)

    return self
end

function Notifications:CreateToastContainer()
    local colors = UIComponents.GetColors()

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "ToastContainer"
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 100
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    screenGui.Parent = playerGui

    local container = Instance.new("Frame")
    container.Name = "Container"
    container.Size = UDim2.new(1, -48, 1, -48)
    container.Position = UDim2.new(0, 24, 0, 24)
    container.AnchorPoint = Vector2.new(0, 0)
    container.BackgroundTransparency = 1
    container.Parent = screenGui

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, UIConfig.Spacing.sm)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = container

    self.toastContainer = container
    self.toastScreenGui = screenGui
end

function Notifications:CreateNotificationCenter()
    local colors = UIComponents.GetColors()

    -- Background
    local bg = Instance.new("Frame")
    bg.Name = "Background"
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = colors.neutral950
    bg.BackgroundTransparency = 0.3
    bg.BorderSizePixel = 0
    bg.ZIndex = 25
    bg.Parent = self.screenGui

    local clickDetector = Instance.new("TextButton")
    clickDetector.Name = "ClickDetector"
    clickDetector.Size = UDim2.new(1, 0, 1, 0)
    clickDetector.BackgroundTransparency = 1
    clickDetector.Text = ""
    clickDetector.ZIndex = 25
    clickDetector.MouseButton1Click:Connect(function()
        self:HideCenter()
    end)
    clickDetector.Parent = bg

    -- Center panel
    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Size = UDim2.new(0, 480, 0, 600)
    panel.Position = UDim2.new(1, -500, 0.5, -300)
    panel.AnchorPoint = Vector2.new(0, 0.5)
    panel.BackgroundColor3 = colors.backgroundCard
    panel.BackgroundTransparency = 0.1
    panel.ZIndex = 26
    panel.Parent = self.screenGui

    UIComponents.applyCorner(panel, "xl")
    UIComponents.applyStroke(panel, colors.primary, 1, 0.3)

    UIComponents.applyPadding(panel, "lg")

    -- Header
    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 50)
    header.BackgroundTransparency = 1
    header.Parent = panel

    local headerLayout = Instance.new("UIListLayout")
    headerLayout.FillDirection = Enum.FillDirection.Horizontal
    headerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    headerLayout.Padding = UDim.new(0, 16)
    headerLayout.Parent = header

    local title = Instance.new("TextLabel")
    title.Text = UIComponents.L("notifications.title")
    title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    title.TextSize = 24
    title.TextColor3 = colors.textPrimary
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -100, 1, 0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- Unread badge
    self.unreadBadge = Instance.new("Frame")
    self.unreadBadge.Name = "UnreadBadge"
    self.unreadBadge.Size = UDim2.new(0, 28, 0, 28)
    self.unreadBadge.BackgroundColor3 = colors.error
    UIComponents.applyCorner(self.unreadBadge, "full")
    self.unreadBadge.Visible = false
    self.unreadBadge.Parent = header

    local badgeText = Instance.new("TextLabel")
    badgeText.Name = "BadgeText"
    badgeText.Text = "0"
    badgeText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    badgeText.TextSize = 12
    badgeText.TextColor3 = colors.textInverse
    badgeText.BackgroundTransparency = 1
    badgeText.Size = UDim2.new(1, 0, 1, 0)
    badgeText.Parent = self.unreadBadge

    -- Mark all read
    self.markAllReadBtn = UIComponents.CreateButton({
        text = UIComponents.L("notifications.mark_all_read"),
        variant = "ghost",
        sizeVariant = "sm",
        size = UDim2.new(0, 120, 0, 32),
        onClick = function()
            self:MarkAllRead()
        end,
        parent = header,
    })

    -- Filter tabs
    local filterFrame = Instance.new("Frame")
    filterFrame.Name = "FilterFrame"
    filterFrame.Size = UDim2.new(1, 0, 0, 40)
    filterFrame.BackgroundTransparency = 1
    filterFrame.Parent = panel

    local filterTabs = {
        { id = "all", label = UIComponents.L("notifications.filter_all") },
        { id = "unread", label = UIComponents.L("notifications.filter_unread") },
        { id = "system", label = UIComponents.L("notifications.filter_system") },
        { id = "social", label = UIComponents.L("notifications.filter_social") },
        { id = "rewards", label = UIComponents.L("notifications.filter_rewards") },
    }

    UIComponents.CreateTabBar({
        tabs = filterTabs,
        selectedId = "all",
        onTabChanged = function(id)
            self.currentFilter = id
            self:RenderNotifications()
        end,
        size = UDim2.new(1, 0, 1, 0),
        parent = filterFrame,
    })

    -- Notification list
    self.listScroll = Instance.new("ScrollingFrame")
    self.listScroll.Name = "ListScroll"
    self.listScroll.Size = UDim2.new(1, 0, 1, -110)
    self.listScroll.Position = UDim2.new(0, 0, 0, 110)
    self.listScroll.BackgroundTransparency = 1
    self.listScroll.BorderSizePixel = 0
    self.listScroll.ScrollBarThickness = 6
    self.listScroll.ScrollBarImageColor3 = colors.primary
    self.listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.listScroll.Parent = panel

    UIComponents.applyPadding(self.listScroll, "md")

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 8)
    listLayout.Parent = self.listScroll

    -- Empty state
    self.emptyLabel = Instance.new("TextLabel")
    self.emptyLabel.Name = "EmptyLabel"
    self.emptyLabel.Text = UIComponents.L("notifications.empty")
    self.emptyLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    self.emptyLabel.TextSize = 16
    self.emptyLabel.TextColor3 = colors.textTertiary
    self.emptyLabel.BackgroundTransparency = 1
    self.emptyLabel.Size = UDim2.new(1, 0, 0, 50)
    self.emptyLabel.Position = UDim2.new(0, 0, 0.5, -25)
    self.emptyLabel.TextXAlignment = Enum.TextXAlignment.Center
    self.emptyLabel.Visible = false
    self.emptyLabel.Parent = panel

    self.notificationCenter = panel
end

function Notifications:AddNotification(notification: { [string]: any })
    -- Add to list
    table.insert(self.notifications, 1, {
        id = notification.id or game:GetService("HttpService"):GenerateGUID(false),
        type = notification.type or "system",
        title = notification.title or "",
        message = notification.message or "",
        icon = notification.icon,
        timestamp = notification.timestamp or os.time(),
        read = false,
        data = notification.data,
        action = notification.action, -- { label, callback }
    })

    -- Limit to 100 notifications
    if #self.notifications > 100 then
        table.remove(self.notifications, 101)
    end

    self:UpdateUnreadCount()
    self:RenderNotifications()

    -- Show toast for important notifications
    if notification.priority == "high" or notification.priority == "critical" then
        self:ShowToast(notification)
    end

    -- Play sound
    self:PlayNotificationSound(notification.type)
end

function Notifications:UpdateNotifications(notifications: { [string]: any })
    self.notifications = notifications
    self:UpdateUnreadCount()
    self:RenderNotifications()
end

function Notifications:UpdateUnreadCount()
    self.unreadCount = 0
    for _, notif in ipairs(self.notifications) do
        if not notif.read then
            self.unreadCount = self.unreadCount + 1
        end
    end

    self.unreadBadge.Visible = self.unreadCount > 0
    self.unreadBadge:FindFirstChild("BadgeText").Text = self.unreadCount > 99 and "99+" or tostring(self.unreadCount)
end

function Notifications:RenderNotifications()
    if not self.listScroll then return end

    -- Clear
    for _, child in ipairs(self.listScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    local filtered = {}
    for _, notif in ipairs(self.notifications) do
        if self.currentFilter == "all" or
           (self.currentFilter == "unread" and not notif.read) or
           (self.currentFilter == notif.type) then
            table.insert(filtered, notif)
        end
    end

    self.emptyLabel.Visible = #filtered == 0

    for _, notif in ipairs(filtered) do
        self:CreateNotificationEntry(notif)
    end
end

function Notifications:CreateNotificationEntry(notif: { [string]: any })
    local colors = UIComponents.GetColors()

    local entry = Instance.new("Frame")
    entry.Name = "Notification_" .. notif.id
    entry.Size = UDim2.new(1, 0, 0, 80)
    entry.BackgroundColor3 = notif.read and colors.backgroundCard or colors.primary
    entry.BackgroundTransparency = notif.read and 0.5 or 0.1
    UIComponents.applyCorner(entry, "md")
    UIComponents.applyStroke(entry, notif.read and colors.borderLight or colors.primary, notif.read and 1 or 2, 0.5)
    entry.Parent = self.listScroll

    UIComponents.applyPadding(entry, "md")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
    layout.Padding = UDim.new(0, 12)
    layout.Parent = entry

    -- Icon
    local iconFrame = Instance.new("Frame")
    iconFrame.Size = UDim2.new(0, 44, 0, 44)
    iconFrame.BackgroundColor3 = self:GetTypeColor(notif.type)
    UIComponents.applyCorner(iconFrame, "full")
    iconFrame.Parent = entry

    local icon = Instance.new("TextLabel")
    icon.Text = notif.icon or self:GetTypeIcon(notif.type)
    icon.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    icon.TextSize = 20
    icon.TextColor3 = colors.textInverse
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.new(1, 0, 1, 0)
    icon.Parent = iconFrame

    -- Content
    local contentFrame = Instance.new("Frame")
    contentFrame.Size = UDim2.new(1, -60, 1, 0)
    contentFrame.BackgroundTransparency = 1
    contentFrame.Parent = entry

    local contentLayout = Instance.new("UIListLayout")
    contentLayout.Padding = UDim.new(0, 4)
    contentLayout.Parent = contentFrame

    -- Title row
    local titleRow = Instance.new("Frame")
    titleRow.Size = UDim2.new(1, 0, 0, 22)
    titleRow.BackgroundTransparency = 1
    titleRow.Parent = contentFrame

    local titleLayout = Instance.new("UIListLayout")
    titleLayout.FillDirection = Enum.FillDirection.Horizontal
    titleLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    titleLayout.Parent = titleRow

    local title = Instance.new("TextLabel")
    title.Text = notif.title
    title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    title.TextSize = 14
    title.TextColor3 = notif.read and colors.textPrimary or colors.textInverse
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -60, 1, 0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Parent = titleRow

    local timeLabel = Instance.new("TextLabel")
    timeLabel.Text = self:FormatTime(notif.timestamp)
    timeLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    timeLabel.TextSize = 11
    timeLabel.TextColor3 = notif.read and colors.textTertiary or colors.textInverse
    timeLabel.BackgroundTransparency = 1
    timeLabel.Size = UDim2.new(0, 60, 1, 0)
    timeLabel.TextXAlignment = Enum.TextXAlignment.Right
    timeLabel.Parent = titleRow

    -- Message
    local message = Instance.new("TextLabel")
    message.Text = notif.message
    message.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    message.TextSize = 13
    message.TextColor3 = notif.read and colors.textSecondary or colors.textInverse
    message.BackgroundTransparency = 1
    message.Size = UDim2.new(1, 0, 0, 34)
    message.TextXAlignment = Enum.TextXAlignment.Left
    message.TextWrapped = true
    message.TextTruncate = Enum.TextTruncate.AtEnd
    message.Parent = contentFrame

    -- Action button
    if notif.action then
        local actionBtn = UIComponents.CreateButton({
            text = notif.action.label,
            variant = "ghost",
            sizeVariant = "sm",
            size = UDim2.new(0, 100, 0, 30),
            position = UDim2.new(1, -100, 1, -30),
            anchorPoint = Vector2.new(1, 1),
            onClick = function()
                if notif.action.callback then
                    notif.action.callback(notif.data)
                end
                self:MarkRead(notif.id)
            end,
            parent = entry,
        })
    end

    -- Mark as read on click
    if not notif.read then
        local clickArea = Instance.new("TextButton")
        clickArea.Size = UDim2.new(1, 0, 1, 0)
        clickArea.BackgroundTransparency = 1
        clickArea.Text = ""
        clickArea.ZIndex = 27
        clickArea.Parent = entry

        clickArea.MouseButton1Click:Connect(function()
            self:MarkRead(notif.id)
        end)
    end
end

function Notifications:GetTypeColor(type: string): Color3
    local colors = {
        system = Color3.fromRGB(100, 150, 255),
        social = Color3.fromRGB(255, 100, 200),
        rewards = Color3.fromRGB(255, 200, 50),
        trading = Color3.fromRGB(100, 255, 150),
        event = Color3.fromRGB(200, 100, 255),
        warning = Color3.fromRGB(255, 150, 50),
        error = Color3.fromRGB(255, 80, 80),
    }
    return colors[type] or colors.system
end

function Notifications:GetTypeIcon(type: string): string
    local icons = {
        system = "⚙️",
        social = "💬",
        rewards = "🎁",
        trading = "🔄",
        event = "🎉",
        warning = "⚠️",
        error = "❌",
    }
    return icons[type] or "📢"
end

function Notifications:FormatTime(timestamp: number): string
    local diff = os.time() - timestamp
    if diff < 60 then return UIComponents.L("notifications.just_now") end
    if diff < 3600 then return UIComponents.L("notifications.minutes_ago", { count = math.floor(diff / 60) }) end
    if diff < 86400 then return UIComponents.L("notifications.hours_ago", { count = math.floor(diff / 3600) }) end
    return UIComponents.L("notifications.days_ago", { count = math.floor(diff / 86400) })
end

function Notifications:MarkRead(id: string)
    for _, notif in ipairs(self.notifications) do
        if notif.id == id then
            notif.read = true
            break
        end
    end
    self:UpdateUnreadCount()
    self:RenderNotifications()
    RemoteGateway.FireServer("MarkNotificationRead", id)
end

function Notifications:MarkAllRead()
    for _, notif in ipairs(self.notifications) do
        notif.read = true
    end
    self:UpdateUnreadCount()
    self:RenderNotifications()
    RemoteGateway.FireServer("MarkAllNotificationsRead")
end

function Notifications:ShowToast(notification: { [string]: any })
    -- Limit concurrent toasts
    while #self.toastQueue >= self.maxToasts do
        local oldest = table.remove(self.toastQueue, 1)
        if oldest.frame and oldest.frame.Parent then
            oldest.frame:Destroy()
        end
    end

    -- Route cleanly through unified compact top-center toast pill (ZERO stretched black bar!)
    local msgText = if notification.title and #notification.title > 0
        then string.format("%s: %s", tostring(notification.title), tostring(notification.message or ""))
        else tostring(notification.message or "")
    local mappedType: "info" | "success" | "warning" | "error" = "info"
    if notification.type == "success" or notification.type == "reward" or notification.type == "achievement" then
        mappedType = "success"
    elseif notification.type == "warning" then
        mappedType = "warning"
    elseif notification.type == "error" then
        mappedType = "error"
    end
    UIComponents.ShowToast({
        message = msgText,
        type = mappedType,
        duration = if notification.priority == "critical" then 4.5 else 3.0,
    })
end

function Notifications:DismissToast(toastData: { [string]: any })
    for i, td in ipairs(self.toastQueue) do
        if td == toastData then
            table.remove(self.toastQueue, i)
            break
        end
    end
    if toastData.frame and toastData.frame.Parent then
        toastData.frame:Destroy()
    end
end

function Notifications:PlayNotificationSound(notifType: string)
    local ok, SoundManager = pcall(require, script.Parent.Parent.Parent.SoundManager)
    if ok and SoundManager then
        SoundManager.PlaySFX(if notifType == "error" then "DropBoing" else "OvenChime")
    end
end

function Notifications:ShowCenter()
    if self.isCenterVisible then return end
    self.isCenterVisible = true
    self.screenGui.Enabled = true

    -- Animate in
    self.notificationCenter.Position = UDim2.new(1, 50, 0.5, -300)
    TweenService:Create(self.notificationCenter, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(1, -500, 0.5, -300)
    }):Play()

    RemoteGateway.FireServer("RequestNotifications")
end

function Notifications:HideCenter()
    if not self.isCenterVisible then return end
    self.isCenterVisible = false

    TweenService:Create(self.notificationCenter, TweenInfo.new(0.2), {
        Position = UDim2.new(1, 50, 0.5, -300)
    }):Play()
    task.wait(0.2)
    self.screenGui.Enabled = false
end

function Notifications:Show()
    self:ShowCenter()
end

function Notifications:Hide()
    self:HideCenter()
end

function Notifications:Destroy()
    if self.screenGui then
        self.screenGui:Destroy()
    end
    if self.toastScreenGui then
        self.toastScreenGui:Destroy()
    end
end

return Notifications