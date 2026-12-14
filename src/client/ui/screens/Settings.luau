--!strict
-- Settings: Game settings screen (graphics, audio, controls, accessibility, account)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)

local Settings = {}
Settings.__index = Settings

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function Settings.new()
    local self = setmetatable({}, Settings)
    self.screenGui = nil
    self.isVisible = false
    self.currentTab = "general"
    self.settings = {}
    return self
end

function Settings:Initialize()
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "Settings"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 15
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    self:LoadSettings()
    self:CreateBackground()
    self:CreateHeader()
    self:CreateTabBar()
    self:CreateGeneralTab()
    self:CreateGraphicsTab()
    self:CreateAudioTab()
    self:CreateControlsTab()
    self:CreateAccessibilityTab()
    self:CreateAccountTab()

    RemoteGateway.OnClientEvent("SettingsOpened", function()
        self:Show()
    end)

    RemoteGateway.OnClientEvent("SettingsClosed", function()
        self:Hide()
    end)

    return self
end

function Settings:LoadSettings()
    -- Default settings
    self.settings = {
        -- General
        language = "pt-BR",
        autoSave = true,
        showTutorialTips = true,
        chatEnabled = true,

        -- Graphics
        qualityLevel = 3, -- 1-5
        vsync = true,
        fullscreen = true,
        resolution = "1920x1080",
        fov = 70,
        particlesEnabled = true,
        shadowsEnabled = true,
        bloomEnabled = true,

        -- Audio
        masterVolume = 1.0,
        musicVolume = 0.7,
        sfxVolume = 1.0,
        voiceVolume = 0.5,
        muteOnFocusLost = true,

        -- Controls
        movementMode = "keyboard", -- keyboard, gamepad, touch
        cameraSensitivity = 1.0,
        invertCameraY = false,
        keybinds = {},

        -- Accessibility
        colorBlindMode = "none", -- none, protanopia, deuteranopia, tritanopia
        highContrast = false,
        largeText = false,
        reduceMotion = false,
        screenReaderSupport = false,
        subtitlesEnabled = true,
        subtitleSize = 1.0,

        -- Account
        dataSharing = true,
        analyticsOptIn = true,
        twoFactorEnabled = false,
    }

    -- Load from player attributes or DataStore
    for key, default in pairs(self.settings) do
        local attr = player:GetAttribute("Setting_" .. key)
        if attr ~= nil then
            self.settings[key] = attr
        end
    end
end

function Settings:SaveSettings()
    for key, value in pairs(self.settings) do
        player:SetAttribute("Setting_" .. key, value)
    end
    RemoteGateway.FireServer("SaveSettings", self.settings)
end

function Settings:CreateBackground()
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

function Settings:CreateHeader()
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
    title.Text = UIComponents.L("settings.title")
    title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    title.TextSize = 32
    title.TextColor3 = colors.textPrimary
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(0, 300, 1, 0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- Version
    local version = Instance.new("TextLabel")
    version.Text = "v" .. Config.VERSION
    version.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    version.TextSize = 14
    version.TextColor3 = colors.textTertiary
    version.BackgroundTransparency = 1
    version.Size = UDim2.new(1, -320, 1, 0)
    version.TextXAlignment = Enum.TextXAlignment.Right
    version.Parent = header
end

function Settings:CreateTabBar()
    local tabFrame = Instance.new("Frame")
    tabFrame.Name = "TabBar"
    tabFrame.Size = UDim2.new(1, -40, 0, 50)
    tabFrame.Position = UDim2.new(0, 20, 0, 110)
    tabFrame.BackgroundTransparency = 1
    tabFrame.ZIndex = 20
    tabFrame.Parent = self.screenGui

    local tabs = {
        { id = "general", label = UIComponents.L("settings.tab_general"), icon = "⚙️" },
        { id = "graphics", label = UIComponents.L("settings.tab_graphics"), icon = "🎨" },
        { id = "audio", label = UIComponents.L("settings.tab_audio"), icon = "🔊" },
        { id = "controls", label = UIComponents.L("settings.tab_controls"), icon = "🎮" },
        { id = "accessibility", label = UIComponents.L("settings.tab_accessibility"), icon = "♿" },
        { id = "account", label = UIComponents.L("settings.tab_account"), icon = "👤" },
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

function Settings:CreateTabContainer(tabId: string): ScrollingFrame
    local colors = UIComponents.GetColors()

    local frame = Instance.new("ScrollingFrame")
    frame.Name = tabId .. "Tab"
    frame.Size = UDim2.new(1, -40, 1, -180)
    frame.Position = UDim2.new(0, 20, 0, 170)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.BorderSizePixel = 0
    frame.ScrollBarThickness = 6
    frame.ScrollBarImageColor3 = colors.primary
    frame.CanvasSize = UDim2.new(0, 0, 0, 0)
    frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 24)
    layout.Parent = frame

    self[tabId .. "Tab"] = frame
    return frame
end

function Settings:SwitchTab(tabId: string)
    for _, child in ipairs(self.screenGui:GetChildren()) do
        if child.Name:match("Tab$") and child:IsA("ScrollingFrame") then
            child.Visible = child.Name == tabId .. "Tab"
        end
    end
end

function Settings:CreateSection(parent: Instance, title: string): Frame
    local colors = UIComponents.GetColors()

    local section = Instance.new("Frame")
    section.Name = "Section_" .. title:gsub("%s+", "")
    section.Size = UDim2.new(1, 0, 0, 0)
    section.AutomaticSize = Enum.AutomaticSize.Y
    section.BackgroundTransparency = 1
    section.Parent = parent

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 12)
    layout.Parent = section

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Text = title
    titleLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    titleLabel.TextSize = 18
    titleLabel.TextColor3 = colors.textPrimary
    titleLabel.BackgroundTransparency = 1
    titleLabel.Size = UDim2.new(1, 0, 0, 24)
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = section

    return section
end

function Settings:CreateToggle(parent: Instance, key: string, label: string, description: string)
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 50)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Parent = frame

    UIComponents.applyPadding(frame, "md")

    -- Label area
    local labelFrame = Instance.new("Frame")
    labelFrame.Size = UDim2.new(1, -80, 1, 0)
    labelFrame.BackgroundTransparency = 1
    labelFrame.Parent = frame

    local labelLayout = Instance.new("UIListLayout")
    labelLayout.Padding = UDim.new(0, 4)
    labelLayout.Parent = labelFrame

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Text = label
    titleLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    titleLabel.TextSize = 16
    titleLabel.TextColor3 = colors.textPrimary
    titleLabel.BackgroundTransparency = 1
    titleLabel.Size = UDim2.new(1, 0, 0, 22)
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = labelFrame

    local descLabel = Instance.new("TextLabel")
    descLabel.Text = description
    descLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    descLabel.TextSize = 12
    descLabel.TextColor3 = colors.textSecondary
    descLabel.BackgroundTransparency = 1
    descLabel.Size = UDim2.new(1, 0, 0, 16)
    descLabel.TextXAlignment = Enum.TextXAlignment.Left
    descLabel.TextWrapped = true
    descLabel.Parent = labelFrame

    -- Toggle switch
    local toggleFrame = Instance.new("Frame")
    toggleFrame.Size = UDim2.new(0, 60, 0, 32)
    toggleFrame.BackgroundColor3 = self.settings[key] and colors.success or colors.neutral700
    toggleFrame.BorderSizePixel = 0
    UIComponents.applyCorner(toggleFrame, "full")
    toggleFrame.Parent = frame

    local knob = Instance.new("Frame")
    knob.Name = "Knob"
    knob.Size = UDim2.new(0, 26, 0, 26)
    knob.Position = self.settings[key] and UDim2.new(1, -30, 0, 3) or UDim2.new(0, 4, 0, 3)
    knob.BackgroundColor3 = colors.textInverse
    knob.BorderSizePixel = 0
    UIComponents.applyCorner(knob, "full")
    knob.Parent = toggleFrame

    local clickArea = Instance.new("TextButton")
    clickArea.Size = UDim2.new(1, 0, 1, 0)
    clickArea.BackgroundTransparency = 1
    clickArea.Text = ""
    clickArea.Parent = toggleFrame

    clickArea.MouseButton1Click:Connect(function()
        self.settings[key] = not self.settings[key]
        self:UpdateToggle(toggleFrame, knob, self.settings[key])
        self:SaveSettings()
        self:OnSettingChanged(key, self.settings[key])
    end)

    return frame
end

function Settings:UpdateToggle(toggleFrame: Frame, knob: Frame, enabled: boolean)
    local colors = UIComponents.GetColors()
    TweenService:Create(toggleFrame, TweenInfo.new(0.2), {
        BackgroundColor3 = enabled and colors.success or colors.neutral700
    }):Play()
    TweenService:Create(knob, TweenInfo.new(0.2), {
        Position = enabled and UDim2.new(1, -30, 0, 3) or UDim2.new(0, 4, 0, 3)
    }):Play()
end

function Settings:CreateSlider(parent: Instance, key: string, label: string, description: string, min: number, max: number, step: number, format: (number) -> string)
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 70)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    UIComponents.applyPadding(frame, "md")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.Parent = frame

    -- Label
    local labelFrame = Instance.new("Frame")
    labelFrame.Size = UDim2.new(1, 0, 0, 22)
    labelFrame.BackgroundTransparency = 1
    labelFrame.Parent = frame

    local labelLayout = Instance.new("UIListLayout")
    labelLayout.FillDirection = Enum.FillDirection.Horizontal
    labelLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    labelLayout.Parent = labelFrame

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Text = label
    titleLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    titleLabel.TextSize = 16
    titleLabel.TextColor3 = colors.textPrimary
    titleLabel.BackgroundTransparency = 1
    titleLabel.Size = UDim2.new(0.7, 0, 1, 0)
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = labelFrame

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Name = "ValueLabel"
    valueLabel.Text = format(self.settings[key])
    valueLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    valueLabel.TextSize = 16
    valueLabel.TextColor3 = colors.primary
    valueLabel.BackgroundTransparency = 1
    valueLabel.Size = UDim2.new(0.3, 0, 1, 0)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    valueLabel.Parent = labelFrame

    -- Slider track
    local track = Instance.new("Frame")
    track.Name = "Track"
    track.Size = UDim2.new(1, 0, 0, 8)
    track.BackgroundColor3 = colors.neutral700
    track.BorderSizePixel = 0
    UIComponents.applyCorner(track, "full")
    track.Parent = frame

    -- Fill
    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.new((self.settings[key] - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = colors.primary
    fill.BorderSizePixel = 0
    UIComponents.applyCorner(fill, "full")
    fill.Parent = track

    -- Knob
    local knob = Instance.new("Frame")
    knob.Name = "Knob"
    knob.Size = UDim2.new(0, 20, 0, 20)
    knob.Position = UDim2.new((self.settings[key] - min) / (max - min), -10, 0.5, -10)
    knob.BackgroundColor3 = colors.textInverse
    knob.BorderSizePixel = 0
    UIComponents.applyCorner(knob, "full")
    knob.Parent = track

    -- Description
    local descLabel = Instance.new("TextLabel")
    descLabel.Text = description
    descLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    descLabel.TextSize = 12
    descLabel.TextColor3 = colors.textSecondary
    descLabel.BackgroundTransparency = 1
    descLabel.Size = UDim2.new(1, 0, 0, 16)
    descLabel.TextXAlignment = Enum.TextXAlignment.Left
    descLabel.TextWrapped = true
    descLabel.Parent = frame

    -- Drag logic
    local dragging = false
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            self:UpdateSliderFromMouse(track, fill, knob, valueLabel, min, max, step, format, key, input.Position.X)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            self:UpdateSliderFromMouse(track, fill, knob, valueLabel, min, max, step, format, key, input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)

    return frame
end

function Settings:UpdateSliderFromMouse(track: Frame, fill: Frame, knob: Frame, valueLabel: TextLabel, min: number, max: number, step: number, format: (number) -> string, key: string, mouseX: number)
    local trackPos = track.AbsolutePosition.X
    local trackSize = track.AbsoluteSize.X
    local relativeX = math.clamp(mouseX - trackPos, 0, trackSize)
    local percent = relativeX / trackSize
    local value = min + (max - min) * percent
    value = math.floor(value / step + 0.5) * step
    value = math.clamp(value, min, max)

    self.settings[key] = value
    fill.Size = UDim2.new(percent, 0, 1, 0)
    knob.Position = UDim2.new(percent, -10, 0.5, -10)
    valueLabel.Text = format(value)
    self:SaveSettings()
    self:OnSettingChanged(key, value)
end

function Settings:CreateDropdown(parent: Instance, key: string, label: string, description: string, options: { { value: string, label: string } })
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 70)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    UIComponents.applyPadding(frame, "md")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.Parent = frame

    -- Label
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Text = label
    titleLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    titleLabel.TextSize = 16
    titleLabel.TextColor3 = colors.textPrimary
    titleLabel.BackgroundTransparency = 1
    titleLabel.Size = UDim2.new(1, 0, 0, 22)
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = frame

    -- Dropdown
    local dropdown = UIComponents.CreateDropdown({
        options = options,
        selectedValue = self.settings[key],
        placeholder = options[1] and options[1].label or "",
        onChanged = function(value)
            self.settings[key] = value
            self:SaveSettings()
            self:OnSettingChanged(key, value)
        end,
        size = UDim2.new(1, 0, 0, 40),
        parent = frame,
    })

    -- Description
    local descLabel = Instance.new("TextLabel")
    descLabel.Text = description
    descLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    descLabel.TextSize = 12
    descLabel.TextColor3 = colors.textSecondary
    descLabel.BackgroundTransparency = 1
    descLabel.Size = UDim2.new(1, 0, 0, 16)
    descLabel.TextXAlignment = Enum.TextXAlignment.Left
    descLabel.TextWrapped = true
    descLabel.Parent = frame

    return frame
end

function Settings:CreateButton(parent: Instance, text: string, variant: string, callback: () -> ())
    local btn = UIComponents.CreateButton({
        text = text,
        variant = variant,
        sizeVariant = "md",
        size = UDim2.new(1, 0, 0, 44),
        onClick = callback,
        parent = parent,
    })
    return btn
end

-- =============================================================================
-- TAB CONTENT
-- =============================================================================

function Settings:CreateGeneralTab()
    local tab = self:CreateTabContainer("general")

    -- Language
    local langSection = self:CreateSection(tab, UIComponents.L("settings.language"))
    self:CreateDropdown(langSection, "language", UIComponents.L("settings.language_label"), UIComponents.L("settings.language_desc"), {
        { value = "pt-BR", label = "Português (Brasil)" },
        { value = "en", label = "English" },
    })

    -- Gameplay
    local gameplaySection = self:CreateSection(tab, UIComponents.L("settings.gameplay"))
    self:CreateToggle(gameplaySection, "autoSave", UIComponents.L("settings.auto_save"), UIComponents.L("settings.auto_save_desc"))
    self:CreateToggle(gameplaySection, "showTutorialTips", UIComponents.L("settings.show_tips"), UIComponents.L("settings.show_tips_desc"))
    self:CreateToggle(gameplaySection, "chatEnabled", UIComponents.L("settings.chat_enabled"), UIComponents.L("settings.chat_enabled_desc"))
end

function Settings:CreateGraphicsTab()
    local tab = self:CreateTabContainer("graphics")

    -- Quality
    local qualitySection = self:CreateSection(tab, UIComponents.L("settings.quality"))
    self:CreateDropdown(qualitySection, "qualityLevel", UIComponents.L("settings.quality_level"), UIComponents.L("settings.quality_level_desc"), {
        { value = "1", label = UIComponents.L("settings.quality_very_low") },
        { value = "2", label = UIComponents.L("settings.quality_low") },
        { value = "3", label = UIComponents.L("settings.quality_medium") },
        { value = "4", label = UIComponents.L("settings.quality_high") },
        { value = "5", label = UIComponents.L("settings.quality_very_high") },
    })

    -- Display
    local displaySection = self:CreateSection(tab, UIComponents.L("settings.display"))
    self:CreateToggle(displaySection, "vsync", UIComponents.L("settings.vsync"), UIComponents.L("settings.vsync_desc"))
    self:CreateToggle(displaySection, "fullscreen", UIComponents.L("settings.fullscreen"), UIComponents.L("settings.fullscreen_desc"))
    self:CreateDropdown(displaySection, "resolution", UIComponents.L("settings.resolution"), UIComponents.L("settings.resolution_desc"), {
        { value = "1280x720", label = "1280x720 (HD)" },
        { value = "1600x900", label = "1600x900 (HD+)" },
        { value = "1920x1080", label = "1920x1080 (FHD)" },
        { value = "2560x1440", label = "2560x1440 (QHD)" },
        { value = "3840x2160", label = "3840x2160 (4K)" },
    })

    -- Effects
    local effectsSection = self:CreateSection(tab, UIComponents.L("settings.effects"))
    self:CreateToggle(effectsSection, "particlesEnabled", UIComponents.L("settings.particles"), UIComponents.L("settings.particles_desc"))
    self:CreateToggle(effectsSection, "shadowsEnabled", UIComponents.L("settings.shadows"), UIComponents.L("settings.shadows_desc"))
    self:CreateToggle(effectsSection, "bloomEnabled", UIComponents.L("settings.bloom"), UIComponents.L("settings.bloom_desc"))

    -- FOV
    local fovSection = self:CreateSection(tab, UIComponents.L("settings.camera"))
    self:CreateSlider(fovSection, "fov", UIComponents.L("settings.fov"), UIComponents.L("settings.fov_desc"), 50, 100, 1, function(v) return v .. "°" end)
end

function Settings:CreateAudioTab()
    local tab = self:CreateTabContainer("audio")

    local audioSection = self:CreateSection(tab, UIComponents.L("settings.audio_levels"))
    self:CreateSlider(audioSection, "masterVolume", UIComponents.L("settings.master_volume"), UIComponents.L("settings.master_volume_desc"), 0, 1, 0.05, function(v) return math.floor(v * 100) .. "%" end)
    self:CreateSlider(audioSection, "musicVolume", UIComponents.L("settings.music_volume"), UIComponents.L("settings.music_volume_desc"), 0, 1, 0.05, function(v) return math.floor(v * 100) .. "%" end)
    self:CreateSlider(audioSection, "sfxVolume", UIComponents.L("settings.sfx_volume"), UIComponents.L("settings.sfx_volume_desc"), 0, 1, 0.05, function(v) return math.floor(v * 100) .. "%" end)
    self:CreateSlider(audioSection, "voiceVolume", UIComponents.L("settings.voice_volume"), UIComponents.L("settings.voice_volume_desc"), 0, 1, 0.05, function(v) return math.floor(v * 100) .. "%" end)

    local behaviorSection = self:CreateSection(tab, UIComponents.L("settings.audio_behavior"))
    self:CreateToggle(behaviorSection, "muteOnFocusLost", UIComponents.L("settings.mute_focus"), UIComponents.L("settings.mute_focus_desc"))
end

function Settings:CreateControlsTab()
    local tab = self:CreateTabContainer("controls")

    local movementSection = self:CreateSection(tab, UIComponents.L("settings.movement"))
    self:CreateDropdown(movementSection, "movementMode", UIComponents.L("settings.movement_mode"), UIComponents.L("settings.movement_mode_desc"), {
        { value = "keyboard", label = UIComponents.L("settings.mode_keyboard") },
        { value = "gamepad", label = UIComponents.L("settings.mode_gamepad") },
        { value = "touch", label = UIComponents.L("settings.mode_touch") },
    })

    local cameraSection = self:CreateSection(tab, UIComponents.L("settings.camera_controls"))
    self:CreateSlider(cameraSection, "cameraSensitivity", UIComponents.L("settings.camera_sensitivity"), UIComponents.L("settings.camera_sensitivity_desc"), 0.1, 3.0, 0.1, function(v) return string.format("%.1f", v) end)
    self:CreateToggle(cameraSection, "invertCameraY", UIComponents.L("settings.invert_y"), UIComponents.L("settings.invert_y_desc"))

    local keybindsSection = self:CreateSection(tab, UIComponents.L("settings.keybinds"))
    self:CreateButton(keybindsSection, UIComponents.L("settings.customize_keybinds"), "secondary", function()
        self:ShowKeybindModal()
    end)
end

function Settings:CreateAccessibilityTab()
    local tab = self:CreateTabContainer("accessibility")

    local visualSection = self:CreateSection(tab, UIComponents.L("settings.visual"))
    self:CreateDropdown(visualSection, "colorBlindMode", UIComponents.L("settings.color_blind"), UIComponents.L("settings.color_blind_desc"), {
        { value = "none", label = UIComponents.L("settings.cb_none") },
        { value = "protanopia", label = UIComponents.L("settings.cb_protanopia") },
        { value = "deuteranopia", label = UIComponents.L("settings.cb_deuteranopia") },
        { value = "tritanopia", label = UIComponents.L("settings.cb_tritanopia") },
    })
    self:CreateToggle(visualSection, "highContrast", UIComponents.L("settings.high_contrast"), UIComponents.L("settings.high_contrast_desc"))
    self:CreateToggle(visualSection, "largeText", UIComponents.L("settings.large_text"), UIComponents.L("settings.large_text_desc"))
    self:CreateToggle(visualSection, "reduceMotion", UIComponents.L("settings.reduce_motion"), UIComponents.L("settings.reduce_motion_desc"))

    local uiSection = self:CreateSection(tab, UIComponents.L("settings.ui"))
    self:CreateToggle(uiSection, "screenReaderSupport", UIComponents.L("settings.screen_reader"), UIComponents.L("settings.screen_reader_desc"))
    self:CreateToggle(uiSection, "subtitlesEnabled", UIComponents.L("settings.subtitles"), UIComponents.L("settings.subtitles_desc"))
    self:CreateSlider(uiSection, "subtitleSize", UIComponents.L("settings.subtitle_size"), UIComponents.L("settings.subtitle_size_desc"), 0.8, 2.0, 0.1, function(v) return string.format("%.0f%%", v * 100) end)
end

function Settings:CreateAccountTab()
    local tab = self:CreateTabContainer("account")

    local dataSection = self:CreateSection(tab, UIComponents.L("settings.data_privacy"))
    self:CreateToggle(dataSection, "dataSharing", UIComponents.L("settings.data_sharing"), UIComponents.L("settings.data_sharing_desc"))
    self:CreateToggle(dataSection, "analyticsOptIn", UIComponents.L("settings.analytics"), UIComponents.L("settings.analytics_desc"))

    local securitySection = self:CreateSection(tab, UIComponents.L("settings.security"))
    self:CreateToggle(securitySection, "twoFactorEnabled", UIComponents.L("settings.two_factor"), UIComponents.L("settings.two_factor_desc"))

    local actionsSection = self:CreateSection(tab, UIComponents.L("settings.account_actions"))
    self:CreateButton(actionsSection, UIComponents.L("settings.change_password"), "outline", function()
        UIComponents.ShowToast({ message = UIComponents.L("settings.password_soon"), type = "info" })
    end)
    self:CreateButton(actionsSection, UIComponents.L("settings.export_data"), "outline", function()
        RemoteGateway.FireServer("RequestDataExport")
    end)
    self:CreateButton(actionsSection, UIComponents.L("settings.delete_account"), "danger", function()
        self:ShowDeleteConfirmation()
    end)
end

function Settings:ShowKeybindModal()
    UIComponents.ShowToast({ message = UIComponents.L("settings.keybinds_soon"), type = "info" })
end

function Settings:ShowDeleteConfirmation()
    local modal = UIComponents.CreateModal({
        title = UIComponents.L("settings.delete_confirm_title"),
        size = UDim2.new(0, 400, 0, 200),
        showCloseButton = true,
    })

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, 0, 1, 0)
    content.BackgroundTransparency = 1
    content.Parent = modal.frame:FindFirstChild("ModalFrame"):FindFirstChild("Content")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 16)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Parent = content

    UIComponents.applyPadding(content, "md")

    local warning = Instance.new("TextLabel")
    warning.Text = UIComponents.L("settings.delete_confirm_text")
    warning.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    warning.TextSize = 16
    warning.TextColor3 = UIComponents.GetColors().textSecondary
    warning.TextWrapped = true
    warning.TextXAlignment = Enum.TextXAlignment.Center
    warning.BackgroundTransparency = 1
    warning.Size = UDim2.new(1, 0, 0, 60)
    warning.Parent = content

    local btnFrame = Instance.new("Frame")
    btnFrame.Size = UDim2.new(1, 0, 0, 50)
    btnFrame.BackgroundTransparency = 1
    btnFrame.Parent = content

    local btnLayout = Instance.new("UIListLayout")
    btnLayout.FillDirection = Enum.FillDirection.Horizontal
    btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    btnLayout.Padding = UDim.new(0, 16)
    btnLayout.Parent = btnFrame

    UIComponents.CreateButton({
        text = UIComponents.L("settings.cancel"),
        variant = "outline",
        sizeVariant = "md",
        size = UDim2.new(0, 140, 0, 50),
        onClick = function() modal.close() end,
        parent = btnFrame,
    })

    UIComponents.CreateButton({
        text = UIComponents.L("settings.delete_account"),
        variant = "danger",
        sizeVariant = "md",
        size = UDim2.new(0, 140, 0, 50),
        onClick = function()
            RemoteGateway.FireServer("DeleteAccount")
            modal.close()
        end,
        parent = btnFrame,
    })

    modal.frame.Parent = playerGui
end

function Settings:OnSettingChanged(key: string, value: any)
    -- Apply setting immediately
    if key == "qualityLevel" then
        self:ApplyQualityLevel(value)
    elseif key == "masterVolume" then
        self:ApplyMasterVolume(value)
    elseif key == "musicVolume" then
        self:ApplyMusicVolume(value)
    elseif key == "sfxVolume" then
        self:ApplySFXVolume(value)
    elseif key == "fullscreen" then
        self:ApplyFullscreen(value)
    elseif key == "language" then
        UIComponents.SetLocale(value)
    end
end

function Settings:ApplyQualityLevel(level: number)
    -- Roblox doesn't expose quality level directly, but we can adjust lighting/rendering
    local qualitySettings = {
        [1] = { shadows = false, bloom = false, particles = false },
        [2] = { shadows = false, bloom = true, particles = true },
        [3] = { shadows = true, bloom = true, particles = true },
        [4] = { shadows = true, bloom = true, particles = true },
        [5] = { shadows = true, bloom = true, particles = true },
    }
    local q = qualitySettings[level] or qualitySettings[3]
    Lighting.GlobalShadows = q.shadows and self.settings.shadowsEnabled
    local bloomFx = Lighting:FindFirstChild("DDTF_Bloom") or Lighting:FindFirstChildOfClass("BloomEffect")
    if bloomFx and bloomFx:IsA("BloomEffect") then
        bloomFx.Enabled = q.bloom and self.settings.bloomEnabled
    end
end

function Settings:ApplyMasterVolume(volume: number)
    local ok, sm = pcall(require, script.Parent.Parent.Parent.SoundManager)
    if ok and sm then sm.SetVolumes(volume, nil, nil) end
end

function Settings:ApplyMusicVolume(volume: number)
    local ok, sm = pcall(require, script.Parent.Parent.Parent.SoundManager)
    if ok and sm then sm.SetVolumes(nil, volume, nil) end
end

function Settings:ApplySFXVolume(volume: number)
    local ok, sm = pcall(require, script.Parent.Parent.Parent.SoundManager)
    if ok and sm then sm.SetVolumes(nil, nil, volume) end
end

function Settings:ApplyFullscreen(fullscreen: boolean)
    -- Roblox handles fullscreen via user settings
end

function Settings:Show()
    if self.isVisible then return end
    self.isVisible = true
    self.screenGui.Enabled = true

    -- Apply current settings to UI
    self:UpdateUIFromSettings()
end

function Settings:UpdateUIFromSettings()
    -- Update all toggles, sliders, dropdowns
    for _, child in ipairs(self.screenGui:GetDescendants()) do
        if child.Name == "Track" and child:IsA("Frame") then
            -- Find slider and update
        end
    end
end

function Settings:Hide()
    if not self.isVisible then return end
    self.isVisible = false
    self.screenGui.Enabled = false
end

function Settings:Destroy()
    if self.screenGui then
        self.screenGui:Destroy()
    end
end

return Settings