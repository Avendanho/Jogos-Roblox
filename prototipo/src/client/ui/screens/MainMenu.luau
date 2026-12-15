--!strict
-- MainMenu: Main menu screen for DON'T DROP THE FOOD!

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)

local MainMenu = {}
MainMenu.__index = MainMenu

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function MainMenu.new()
    local self = setmetatable({}, MainMenu)
    self.screenGui = nil
    self.isVisible = false
    self.animations = {}
    return self
end

function MainMenu:Initialize()
    -- Create ScreenGui
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "MainMenu"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 10
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    -- Background
    self:CreateBackground()
    -- Logo/Title
    self:CreateTitle()
    -- Menu Buttons
    self:CreateMenuButtons()
    -- Version info
    self:CreateVersionInfo()
    -- Settings button
    self:CreateSettingsButton()

    -- Listen for open/close events
    RemoteGateway.OnClientEvent("MainMenuOpened", function()
        self:Show()
    end)

    RemoteGateway.OnClientEvent("MainMenuClosed", function()
        self:Hide()
    end)

    return self
end

function MainMenu:CreateBackground()
    local colors = UIComponents.GetColors()

    local bg = Instance.new("Frame")
    bg.Name = "Background"
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = colors.backgroundPrimary
    bg.BorderSizePixel = 0
    bg.ZIndex = 1
    bg.Parent = self.screenGui

    -- Gradient overlay
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, colors.neutral950),
        ColorSequenceKeypoint.new(0.5, colors.neutral900),
        ColorSequenceKeypoint.new(1, colors.neutral950),
    })
    gradient.Rotation = 45
    gradient.Parent = bg

    -- Animated particles/bubbles background
    self:CreateBackgroundAnimation(bg)
end

function MainMenu:CreateBackgroundAnimation(parent: Frame)
    local colors = UIComponents.GetColors()

    for i = 1, 15 do
        task.spawn(function()
            while parent and parent.Parent do
                local bubble = Instance.new("Frame")
                bubble.Name = "Bubble_" .. i
                bubble.Size = UDim2.new(0, math.random(20, 60), 0, math.random(20, 60))
                bubble.Position = UDim2.new(math.random(), 0, 1, 50)
                bubble.BackgroundColor3 = colors.primary
                bubble.BackgroundTransparency = 0.85
                bubble.BorderSizePixel = 0
                bubble.ZIndex = 2
                bubble.Parent = parent

                UIComponents.applyCorner(bubble, "full")

                local tween = TweenService:Create(bubble, TweenInfo.new(
                    math.random(8, 15),
                    Enum.EasingStyle.Linear
                ), {
                    Position = UDim2.new(math.random(), 0, -0.1, -50),
                    Size = UDim2.new(0, 0, 0, 0),
                    BackgroundTransparency = 1,
                })

                tween:Play()
                tween.Completed:Wait()
                bubble:Destroy()
                task.wait(math.random(1, 3))
            end
        end)
    end
end

function MainMenu:CreateTitle()
    local colors = UIComponents.GetColors()

    local titleFrame = Instance.new("Frame")
    titleFrame.Name = "TitleFrame"
    titleFrame.Size = UDim2.new(1, 0, 0, 200)
    titleFrame.Position = UDim2.new(0, 0, 0.15, 0)
    titleFrame.BackgroundTransparency = 1
    titleFrame.ZIndex = 10
    titleFrame.Parent = self.screenGui

    local layout = Instance.new("UIListLayout")
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 8)
    layout.Parent = titleFrame

    -- Main logo
    local logo = Instance.new("TextLabel")
    logo.Name = "Logo"
    logo.Text = "🍔 DON'T DROP THE FOOD! 🍕"
    logo.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    logo.TextSize = 48
    logo.TextColor3 = colors.textPrimary
    logo.TextStrokeTransparency = 0
    logo.TextStrokeColor3 = colors.neutral950
    logo.BackgroundTransparency = 1
    logo.Size = UDim2.new(1, -40, 0, 60)
    logo.TextWrapped = true
    logo.TextScaled = false
    logo.ZIndex = 11
    logo.Parent = titleFrame

    -- Subtitle
    local subtitle = Instance.new("TextLabel")
    subtitle.Name = "Subtitle"
    subtitle.Text = UIComponents.L("main_menu.subtitle")
    subtitle.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    subtitle.TextSize = 20
    subtitle.TextColor3 = colors.textSecondary
    subtitle.BackgroundTransparency = 1
    subtitle.Size = UDim2.new(1, -40, 0, 30)
    subtitle.ZIndex = 11
    subtitle.Parent = titleFrame

    -- Animate logo
    self:AnimateLogo(logo)
end

function MainMenu:AnimateLogo(logo: TextLabel)
    local colors = UIComponents.GetColors()

    -- Floating animation
    local floatTween = TweenService:Create(logo, TweenInfo.new(
        3,
        Enum.EasingStyle.Sine,
        Enum.EasingDirection.InOut,
        -1,
        true
    ), {
        Position = UDim2.new(0, 0, 0, -10),
    })
    floatTween:Play()

    -- Color pulse
    local colorTween = TweenService:Create(logo, TweenInfo.new(
        4,
        Enum.EasingStyle.Sine,
        Enum.EasingDirection.InOut,
        -1,
        true
    ), {
        TextColor3 = colors.primary,
    })
    colorTween:Play()

    table.insert(self.animations, floatTween)
    table.insert(self.animations, colorTween)
end

function MainMenu:CreateMenuButtons()
    local colors = UIComponents.GetColors()

    local buttonFrame = Instance.new("Frame")
    buttonFrame.Name = "ButtonFrame"
    buttonFrame.Size = UDim2.new(1, -80, 0, 350)
    buttonFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    buttonFrame.AnchorPoint = Vector2.new(0.5, 0)
    buttonFrame.BackgroundTransparency = 1
    buttonFrame.ZIndex = 10
    buttonFrame.Parent = self.screenGui

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 16)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = buttonFrame

    -- Play Button
    local playBtn = UIComponents.CreateButton({
        text = UIComponents.L("main_menu.play"),
        size = UDim2.new(0, 320, 0, 60),
        variant = "primary",
        sizeVariant = "xl",
        onClick = function()
            self:OnPlayClicked()
        end,
        parent = buttonFrame,
    })

    -- Inventory Button
    local inventoryBtn = UIComponents.CreateButton({
        text = UIComponents.L("main_menu.inventory"),
        size = UDim2.new(0, 320, 0, 52),
        variant = "secondary",
        sizeVariant = "lg",
        onClick = function()
            self:OnInventoryClicked()
        end,
        parent = buttonFrame,
    })

    -- Restaurant Button
    local restaurantBtn = UIComponents.CreateButton({
        text = UIComponents.L("main_menu.restaurant"),
        size = UDim2.new(0, 320, 0, 52),
        variant = "outline",
        sizeVariant = "lg",
        onClick = function()
            self:OnRestaurantClicked()
        end,
        parent = buttonFrame,
    })

    -- Pets Button
    local petsBtn = UIComponents.CreateButton({
        text = UIComponents.L("main_menu.pets"),
        size = UDim2.new(0, 320, 0, 52),
        variant = "outline",
        sizeVariant = "lg",
        onClick = function()
            self:OnPetsClicked()
        end,
        parent = buttonFrame,
    })

    -- Shop Button
    local shopBtn = UIComponents.CreateButton({
        text = UIComponents.L("main_menu.shop"),
        size = UDim2.new(0, 320, 0, 52),
        variant = "ghost",
        sizeVariant = "lg",
        onClick = function()
            self:OnShopClicked()
        end,
        parent = buttonFrame,
    })

    -- Leaderboard Button
    local leaderboardBtn = UIComponents.CreateButton({
        text = UIComponents.L("main_menu.leaderboard"),
        size = UDim2.new(0, 320, 0, 52),
        variant = "ghost",
        sizeVariant = "lg",
        onClick = function()
            self:OnLeaderboardClicked()
        end,
        parent = buttonFrame,
    })

    -- Animate buttons in sequence
    self:AnimateButtonsIn(buttonFrame)
end

function MainMenu:AnimateButtonsIn(buttonFrame: Frame)
    local buttons: { GuiButton } = {}
    for _, child in ipairs(buttonFrame:GetChildren()) do
        if child:IsA("GuiButton") then
            table.insert(buttons, child)
        end
    end
    table.sort(buttons, function(a, b) return a.LayoutOrder < b.LayoutOrder end)

    for i, child in ipairs(buttons) do
        local origBgTrans = child.BackgroundTransparency
        local targetWidth = child.Size.X.Offset > 0 and child.Size.X.Offset or 320
        child.Size = UDim2.new(0, 0, 0, child.Size.Y.Offset)
        child.BackgroundTransparency = 1
        child.TextTransparency = 1

        task.delay(i * 0.08, function()
            if not child.Parent then return end
            TweenService:Create(child, TweenInfo.new(
                0.5,
                Enum.EasingStyle.Back,
                Enum.EasingDirection.Out
            ), {
                Size = UDim2.new(0, targetWidth, 0, child.Size.Y.Offset),
                BackgroundTransparency = origBgTrans,
                TextTransparency = 0,
            }):Play()
        end)
    end
end

function MainMenu:CreateVersionInfo()
    local colors = UIComponents.GetColors()

    local versionFrame = Instance.new("Frame")
    versionFrame.Name = "VersionInfo"
    versionFrame.Size = UDim2.new(1, -40, 0, 30)
    versionFrame.Position = UDim2.new(0, 20, 1, -50)
    versionFrame.BackgroundTransparency = 1
    versionFrame.ZIndex = 10
    versionFrame.Parent = self.screenGui

    local versionText = Instance.new("TextLabel")
    versionText.Name = "VersionText"
    versionText.Text = string.format("v%s | %s", tostring((Config :: any).VERSION or "1.0.0"), UIComponents.L("main_menu.version"))
    versionText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    versionText.TextSize = 14
    versionText.TextColor3 = colors.textTertiary
    versionText.TextXAlignment = Enum.TextXAlignment.Left
    versionText.BackgroundTransparency = 1
    versionText.Size = UDim2.new(1, 0, 1, 0)
    versionText.Parent = versionFrame
end

function MainMenu:CreateSettingsButton()
    local colors = UIComponents.GetColors()

    local settingsBtn = Instance.new("TextButton")
    settingsBtn.Name = "SettingsButton"
    settingsBtn.Text = "⚙"
    settingsBtn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    settingsBtn.TextSize = 28
    settingsBtn.TextColor3 = colors.textSecondary
    settingsBtn.BackgroundTransparency = 1
    settingsBtn.Size = UDim2.new(0, 56, 0, 56)
    settingsBtn.Position = UDim2.new(1, -70, 1, -70)
    settingsBtn.AnchorPoint = Vector2.new(1, 1)
    settingsBtn.ZIndex = 10
    settingsBtn.Parent = self.screenGui

    settingsBtn.MouseEnter:Connect(function()
        TweenService:Create(settingsBtn, TweenInfo.new(0.2), { TextColor3 = colors.primary }):Play()
    end)
    settingsBtn.MouseLeave:Connect(function()
        TweenService:Create(settingsBtn, TweenInfo.new(0.2), { TextColor3 = colors.textSecondary }):Play()
    end)

    settingsBtn.MouseButton1Click:Connect(function()
        self:OnSettingsClicked()
    end)
end

-- =============================================================================
-- EVENT HANDLERS
-- =============================================================================

function MainMenu:OnPlayClicked()
    RemoteGateway.FireServer("RequestTeleport", "Gameplay")
    if (self :: any).onNavigate then
        (self :: any).onNavigate("play")
    else
        self:Hide()
    end
end

function MainMenu:OnInventoryClicked()
    RemoteGateway.FireServer("OpenInventory")
    if (self :: any).onNavigate then
        (self :: any).onNavigate("inventory")
    else
        self:Hide()
    end
end

function MainMenu:OnRestaurantClicked()
    RemoteGateway.FireServer("OpenRestaurant")
    if (self :: any).onNavigate then
        (self :: any).onNavigate("restaurantUI")
    else
        self:Hide()
    end
end

function MainMenu:OnPetsClicked()
    RemoteGateway.FireServer("OpenPets")
    if (self :: any).onNavigate then
        (self :: any).onNavigate("petUI")
    else
        self:Hide()
    end
end

function MainMenu:OnShopClicked()
    RemoteGateway.FireServer("OpenShop")
    if (self :: any).onNavigate then
        (self :: any).onNavigate("shop")
    else
        self:Hide()
    end
end

function MainMenu:OnLeaderboardClicked()
    RemoteGateway.FireServer("OpenLeaderboard")
    if (self :: any).onNavigate then
        (self :: any).onNavigate("leaderboards")
    else
        self:Hide()
    end
end

function MainMenu:OnSettingsClicked()
    RemoteGateway.FireServer("OpenSettings")
    if (self :: any).onNavigate then
        (self :: any).onNavigate("settings")
    else
        self:Hide()
    end
end

-- =============================================================================
-- SHOW/HIDE
-- =============================================================================

function MainMenu:Show()
    if self.isVisible then return end
    self.isVisible = true
    self.screenGui.Enabled = true

    -- Fade in
    local bg = self.screenGui:FindFirstChild("Background")
    if bg then
        bg.BackgroundTransparency = 1
        TweenService:Create(bg, TweenInfo.new(0.5), { BackgroundTransparency = 0 }):Play()
    end

    RemoteGateway.FireServer("MainMenuShown")
end

function MainMenu:Hide()
    if not self.isVisible then return end
    self.isVisible = false

    -- Fade out
    local bg = self.screenGui:FindFirstChild("Background")
    if bg then
        local tween = TweenService:Create(bg, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
        tween:Play()
        tween.Completed:Wait()
    end

    self.screenGui.Enabled = false
    RemoteGateway.FireServer("MainMenuHidden")
end

function MainMenu:Destroy()
    for _, anim in ipairs(self.animations) do
        anim:Cancel()
    end
    if self.screenGui then
        self.screenGui:Destroy()
    end
end

return MainMenu