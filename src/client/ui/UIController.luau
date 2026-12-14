--!strict
-- UIController: Main controller for all UI screens

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)

-- Screen modules
local MainMenu = require(script.Parent.screens.MainMenu)
local HUD = require(script.Parent.screens.HUD)
local Inventory = require(script.Parent.screens.Inventory)
local PetUI = require(script.Parent.screens.PetUI)
local RestaurantUI = require(script.Parent.screens.RestaurantUI)
local TradingUI = require(script.Parent.screens.TradingUI)
local Leaderboards = require(script.Parent.screens.Leaderboards)
local Shop = require(script.Parent.screens.Shop)
local Settings = require(script.Parent.screens.Settings)
local Notifications = require(script.Parent.screens.Notifications)
local Tutorial = require(script.Parent.screens.Tutorial)

local UIController = {}
UIController.__index = UIController

function UIController.new()
    local self = setmetatable({}, UIController)
    self.screens = {}
    self.activeScreen = nil
    self.hudVisible = false
    self.initialized = false
    return self
end

function UIController:Initialize()
    if self.initialized then return self end

    -- Initialize all screens
    self.screens.mainMenu = MainMenu.new():Initialize()
    self.screens.hud = HUD.new():Initialize()
    self.screens.inventory = Inventory.new():Initialize()
    self.screens.petUI = PetUI.new():Initialize()
    self.screens.restaurantUI = RestaurantUI.new():Initialize()
    self.screens.tradingUI = TradingUI.new():Initialize()
    self.screens.leaderboards = Leaderboards.new():Initialize()
    self.screens.shop = Shop.new():Initialize()
    self.screens.settings = Settings.new():Initialize()
    self.screens.notifications = Notifications.new():Initialize()
    self.screens.tutorial = Tutorial.new():Initialize()

    -- Keep default Roblox chat/topbar usable (do not nuke CoreGui)
    pcall(function()
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
    end)

    -- Bind global hotkeys
    self:BindHotkeys()

    -- Listen for screen open/close events
    self:BindRemoteEvents()

    -- Wire HUD sidebar buttons directly to UIController screens
    if self.screens.hud then
        (self.screens.hud :: any).onNavigate = function(target: string)
            self:ToggleScreen(target)
        end
    end

    -- Shared crisp glossy Close ("✕ FECHAR") overlay button so EVERY sub-screen is cleanly closable & restores HUD!
    local closeGui = Instance.new("ScreenGui")
    closeGui.Name = "DDTF_ModalCloseOverlay"
    closeGui.IgnoreGuiInset = false
    closeGui.ResetOnSpawn = false
    closeGui.DisplayOrder = 150
    closeGui.Enabled = false
    closeGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseModalBtn"
    closeBtn.AnchorPoint = Vector2.new(1, 0)
    closeBtn.Position = UDim2.new(1, -18, 0, 12)
    closeBtn.Size = UDim2.new(0, 118, 0, 44)
    closeBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
    closeBtn.Text = "✕ FECHAR"
    closeBtn.Font = Enum.Font.FredokaOne
    closeBtn.TextSize = 18
    closeBtn.TextColor3 = Color3.new(1, 1, 1)
    closeBtn.AutoButtonColor = false
    closeBtn.Parent = closeGui
    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(0, 14)
    cc.Parent = closeBtn
    local cs = Instance.new("UIStroke")
    cs.Color = Color3.fromRGB(26, 20, 42)
    cs.Thickness = 3
    cs.Parent = closeBtn
    closeBtn.MouseButton1Click:Connect(function()
        self:CloseCurrentScreen()
    end)
    self.closeOverlay = closeGui

    -- Watch for sub-screens closing themselves (e.g. background click) so HUD always reappears!
    for name, scr in pairs(self.screens) do
        if name ~= "hud" and name ~= "mainMenu" and name ~= "notifications" and scr.screenGui then
            scr.screenGui.IgnoreGuiInset = false
            scr.screenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
                if not scr.screenGui.Enabled and self.activeScreen == name then
                    self.activeScreen = nil
                    closeGui.Enabled = false
                    if not self:GetAnyScreenOpen() then
                        self:ShowHUD()
                    end
                end
            end)
        end
    end

    -- Jump straight into gameplay HUD (NO pre-game blocking MainMenu!)
    self:ShowHUD()

    self.initialized = true
    print("[UIController] All screens initialized")

    return self
end

function UIController:BindHotkeys()
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end

        -- Toggle HUD
        if input.KeyCode == Enum.KeyCode.F1 then
            self:ToggleHUD()
        end

        -- Open Inventory
        if input.KeyCode == Enum.KeyCode.I then
            self:ToggleScreen("inventory")
        end

        -- Open Settings
        if input.KeyCode == Enum.KeyCode.Escape then
            if self.activeScreen and self.activeScreen ~= "hud" then
                self:CloseCurrentScreen()
            else
                self:ToggleScreen("settings")
            end
        end

        -- Open Shop
        if input.KeyCode == Enum.KeyCode.M then
            self:ToggleScreen("shop")
        end

        -- Open Leaderboards
        if input.KeyCode == Enum.KeyCode.L then
            self:ToggleScreen("leaderboards")
        end

        -- Open Notifications
        if input.KeyCode == Enum.KeyCode.N then
            self:ToggleScreen("notifications")
        end
    end)
end

function UIController:BindRemoteEvents()
    RemoteGateway.OnClientEvent("ShowScreen", function(screenName: string)
        self:ShowScreen(screenName)
    end)

    RemoteGateway.OnClientEvent("HideScreen", function(screenName: string)
        self:HideScreen(screenName)
    end)

    RemoteGateway.OnClientEvent("ToggleScreen", function(screenName: string)
        self:ToggleScreen(screenName)
    end)

    RemoteGateway.OnClientEvent("ShowHUD", function()
        self:ShowHUD()
    end)

    RemoteGateway.OnClientEvent("HideHUD", function()
        self:HideHUD()
    end)
end

function UIController:ShowScreen(screenName: string)
    local screen = self.screens[screenName]
    if not screen then
        warn("[UIController] Screen not found: " .. screenName)
        return
    end

    -- Close current screen if different
    if self.activeScreen and self.activeScreen ~= screenName and self.activeScreen ~= "hud" then
        self:HideScreen(self.activeScreen)
    end

    screen:Show()
    self.activeScreen = screenName

    -- Hide HUD when opening full-screen UIs (except hud itself)
    if screenName ~= "hud" and screenName ~= "mainMenu" then
        self:HideHUD()
        if self.closeOverlay then
            self.closeOverlay.Enabled = true
        end
    end
end

function UIController:HideScreen(screenName: string)
    local screen = self.screens[screenName]
    if not screen then return end

    screen:Hide()

    if self.activeScreen == screenName then
        self.activeScreen = nil
        if self.closeOverlay then
            self.closeOverlay.Enabled = false
        end
        -- Show HUD again if no other screen is open
        if not self:GetAnyScreenOpen() then
            self:ShowHUD()
        end
    end
end

function UIController:ToggleScreen(screenName: string)
    local screen = self.screens[screenName]
    if not screen then return end

    if screen.isVisible then
        self:HideScreen(screenName)
    else
        self:ShowScreen(screenName)
    end
end

function UIController:CloseCurrentScreen()
    if self.activeScreen and self.activeScreen ~= "hud" then
        self:HideScreen(self.activeScreen)
    end
end

function UIController:GetAnyScreenOpen(): boolean
    for name, screen in pairs(self.screens) do
        if name ~= "hud" and screen.isVisible then
            return true
        end
    end
    return false
end

function UIController:ShowHUD()
    if not self.hudVisible then
        self.hudVisible = true
        self.screens.hud:Show()
    end
end

function UIController:HideHUD()
    if self.hudVisible then
        self.hudVisible = false
        self.screens.hud:Hide()
    end
end

function UIController:ToggleHUD()
    if self.hudVisible then
        self:HideHUD()
    else
        self:ShowHUD()
    end
end

function UIController:SetTheme(theme: "light" | "dark")
    UIComponents.SetTheme(theme)
    -- Refresh all visible screens
    for _, screen in pairs(self.screens) do
        if screen.isVisible and screen.OnThemeChanged then
            screen:OnThemeChanged(theme)
        end
    end
end

function UIController:SetLocale(locale: "pt-BR" | "en")
    UIComponents.SetLocale(locale)
    -- Refresh all visible screens
    for _, screen in pairs(self.screens) do
        if screen.isVisible and screen.OnLocaleChanged then
            screen:OnLocaleChanged(locale)
        end
    end
end

function UIController:GetScreen(screenName: string)
    return self.screens[screenName]
end

function UIController:Destroy()
    for _, screen in pairs(self.screens) do
        if screen.Destroy then
            screen:Destroy()
        end
    end
    self.screens = {}
    self.initialized = false
end

-- Singleton instance
local instance = nil

function UIController.GetInstance()
    if not instance then
        instance = UIController.new():Initialize()
    end
    return instance
end

return UIController