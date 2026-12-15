--!strict
-- ClientMain: Client-side entry point for DON'T DROP THE FOOD!

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Config = require(ReplicatedStorage.shared.Config.Config)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)
local UIController = require(script.Parent.ui.UIController)
local SoundManager = require(script.Parent.SoundManager)
local WeatherVisuals = require(script.Parent.WeatherVisuals)
local PortalTransformFX = require(script.Parent.PortalTransformFX)
local BaseFoodHabitat = require(script.Parent.BaseFoodHabitat)

local ClientMain = {}
ClientMain.__index = ClientMain

local player = Players.LocalPlayer

function ClientMain.new()
    local self = setmetatable({}, ClientMain)
    self.uiController = nil
    self.initialized = false
    self.connections = {}
    return self
end

function ClientMain:Initialize()
    if self.initialized then return self end

    print("[ClientMain] Initializing client...")

    -- Wait for core modules to load
    self:WaitForSharedModules()

    -- Initialize RemoteGateway (client side)
    RemoteGateway.InitializeClient()

    -- Initialize Sound Manager (long BGM & SFX), Dynamic 3D Weather, Portal FX & Free-Roaming Base Habitat
    SoundManager.Initialize()
    WeatherVisuals.Initialize()
    PortalTransformFX.Initialize()
    BaseFoodHabitat.Initialize()

    -- Initialize UI Controller
    self.uiController = UIController.GetInstance()

    -- Set up player attribute listeners
    self:SetupAttributeListeners()

    -- Handle character loading
    self:SetupCharacterHandling()

    -- Request initial data
    self:RequestInitialData()

    -- Start client loop
    self:StartClientLoop()

    self.initialized = true
    print("[ClientMain] Client initialized successfully")

    return self
end

function ClientMain:WaitForSharedModules()
    -- Wait for RemoteGateway remotes to be created (do not spin forever on optional Config.VERSION)
    if (RemoteGateway :: any).WaitForRemotes then
        (RemoteGateway :: any).WaitForRemotes(5)
    end
end

function ClientMain:SetupAttributeListeners()
    -- Listen for currency changes
    player:GetAttributeChangedSignal("Coins"):Connect(function()
        local coins = player:GetAttribute("Coins") or 0
        RemoteGateway.FireServer("CurrencyChanged", { type = "Coins", amount = coins })
    end)

    player:GetAttributeChangedSignal("Gems"):Connect(function()
        local gems = player:GetAttribute("Gems") or 0
        RemoteGateway.FireServer("CurrencyChanged", { type = "Gems", amount = gems })
    end)

    player:GetAttributeChangedSignal("Robux"):Connect(function()
        local robux = player:GetAttribute("Robux") or 0
        RemoteGateway.FireServer("CurrencyChanged", { type = "Robux", amount = robux })
    end)
end

function ClientMain:SetupCharacterHandling()
    local function onCharacterAdded(character)
        print("[ClientMain] Character added")
        -- Reset HUD visibility
        if self.uiController then
            self.uiController:ShowHUD()
        end

        -- Notify server
        RemoteGateway.FireServer("CharacterLoaded", {
            character = character,
        })
    end

    local function onCharacterRemoving(character)
        print("[ClientMain] Character removing")
        if self.uiController then
            self.uiController:HideHUD()
        end
    end

    player.CharacterAdded:Connect(onCharacterAdded)
    player.CharacterRemoving:Connect(onCharacterRemoving)

    if player.Character then
        onCharacterAdded(player.Character)
    end
end

function ClientMain:RequestInitialData()
    -- Request all initial data from server
    RemoteGateway.FireServer("RequestInitialData", {})

    -- Request specific data
    RemoteGateway.FireServer("RequestInventory")
    RemoteGateway.FireServer("RequestPets")
    RemoteGateway.FireServer("RequestRestaurantData")
    RemoteGateway.FireServer("RequestShopData")
    RemoteGateway.FireServer("RequestLeaderboard", { type = "money", scope = "global" })
    RemoteGateway.FireServer("RequestNotifications")
end

function ClientMain:StartClientLoop()
    -- Main client update loop (60 Hz)
    local lastTime = os.clock()

    RunService.Heartbeat:Connect(function(deltaTime)
        if not self.initialized then return end

        local now = os.clock()
        local dt = now - lastTime
        lastTime = now

        -- Update UI animations, etc.
        self:Update(dt)
    end)
end

function ClientMain:Update(deltaTime: number)
    -- Client-side predictions, animations, etc.
    -- This runs every frame
end

function ClientMain:OnGameStateChanged(newState: string)
    -- Handle game state transitions
    if newState == "MainMenu" then
        self.uiController:ShowScreen("mainMenu")
    elseif newState == "Gameplay" then
        self.uiController:ShowHUD()
        self.uiController:HideScreen("mainMenu")
    elseif newState == "Loading" then
        -- Show loading screen
    end
end

function ClientMain:Destroy()
    for _, conn in ipairs(self.connections) do
        conn:Disconnect()
    end
    if self.uiController then
        self.uiController:Destroy()
    end
    self.initialized = false
end

return ClientMain