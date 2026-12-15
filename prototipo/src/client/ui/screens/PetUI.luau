--!strict
-- PetUI: Pet management screen (collection, evolution, skills, mutation)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)
local PetSystem = require(ReplicatedStorage.shared.Components.PetHelpers)
local MutationSystem = require(ReplicatedStorage.shared.Components.MutationSystem)

local PetUI = {}
PetUI.__index = PetUI

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function PetUI.new()
    local self = setmetatable({}, PetUI)
    self.screenGui = nil
    self.isVisible = false
    self.currentTab = "collection"
    self.pets = {}
    self.selectedPet = nil
    self.currentPetIndex = 1
    return self
end

function PetUI:Initialize()
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "PetUI"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 15
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    self:CreateBackground()
    self:CreateHeader()
    self:CreateTabBar()
    self:CreateCollectionView()
    self:CreateEvolutionView()
    self:CreateSkillsView()
    self:CreateMutationView()
    self:CreatePetDetailPanel()

    RemoteGateway.OnClientEvent("PetUIOpened", function()
        self:Show()
    end)

    RemoteGateway.OnClientEvent("PetUIClosed", function()
        self:Hide()
    end)

    RemoteGateway.OnClientEvent("PetsUpdated", function(pets: { [string]: any })
        self:UpdatePets(pets)
    end)

    return self
end

function PetUI:CreateBackground()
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

function PetUI:CreateHeader()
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
    title.Name = "Title"
    title.Text = UIComponents.L("pets.title")
    title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    title.TextSize = 32
    title.TextColor3 = colors.textPrimary
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(0, 200, 1, 0)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- Active pet indicator
    self.activePetFrame = Instance.new("Frame")
    self.activePetFrame.Name = "ActivePetFrame"
    self.activePetFrame.Size = UDim2.new(0, 200, 1, 0)
    self.activePetFrame.BackgroundTransparency = 1
    self.activePetFrame.Parent = header

    local activeLayout = Instance.new("UIListLayout")
    activeLayout.FillDirection = Enum.FillDirection.Horizontal
    activeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    activeLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    activeLayout.Padding = UDim.new(0, 12)
    activeLayout.Parent = self.activePetFrame

    local activeIcon = Instance.new("TextLabel")
    activeIcon.Text = "🐾"
    activeIcon.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    activeIcon.TextSize = 24
    activeIcon.BackgroundTransparency = 1
    activeIcon.Size = UDim2.new(0, 32, 0, 32)
    activeIcon.Parent = self.activePetFrame

    self.activePetLabel = Instance.new("TextLabel")
    self.activePetLabel.Name = "ActivePetLabel"
    self.activePetLabel.Text = UIComponents.L("pets.no_active")
    self.activePetLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.activePetLabel.TextSize = 16
    self.activePetLabel.TextColor3 = colors.textSecondary
    self.activePetLabel.BackgroundTransparency = 1
    self.activePetLabel.Size = UDim2.new(0, 150, 1, 0)
    self.activePetLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.activePetLabel.Parent = self.activePetFrame

    -- Pet slots indicator
    self.slotsFrame = Instance.new("Frame")
    self.slotsFrame.Name = "SlotsFrame"
    self.slotsFrame.Size = UDim2.new(1, -450, 1, 0)
    self.slotsFrame.BackgroundTransparency = 1
    self.slotsFrame.Parent = header

    local slotsLayout = Instance.new("UIListLayout")
    slotsLayout.FillDirection = Enum.FillDirection.Horizontal
    slotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    slotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    slotsLayout.Padding = UDim.new(0, 8)
    slotsLayout.Parent = self.slotsFrame

    self.slotsLabel = Instance.new("TextLabel")
    self.slotsLabel.Name = "SlotsLabel"
    self.slotsLabel.Text = "0/3"
    self.slotsLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.slotsLabel.TextSize = 18
    self.slotsLabel.TextColor3 = colors.primary
    self.slotsLabel.BackgroundTransparency = 1
    self.slotsLabel.Size = UDim2.new(0, 80, 1, 0)
    self.slotsLabel.TextXAlignment = Enum.TextXAlignment.Right
    self.slotsLabel.Parent = self.slotsFrame
end

function PetUI:CreateTabBar()
    local tabFrame = Instance.new("Frame")
    tabFrame.Name = "TabBar"
    tabFrame.Size = UDim2.new(1, -40, 0, 50)
    tabFrame.Position = UDim2.new(0, 20, 0, 110)
    tabFrame.BackgroundTransparency = 1
    tabFrame.ZIndex = 20
    tabFrame.Parent = self.screenGui

    local tabs = {
        { id = "collection", label = UIComponents.L("pets.tab_collection"), icon = "📋" },
        { id = "evolution", label = UIComponents.L("pets.tab_evolution"), icon = "🔮" },
        { id = "skills", label = UIComponents.L("pets.tab_skills"), icon = "⚡" },
        { id = "mutation", label = UIComponents.L("pets.tab_mutation"), icon = "✨" },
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

function PetUI:CreateCollectionView()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "CollectionView"
    frame.Size = UDim2.new(1, -40, 1, -220)
    frame.Position = UDim2.new(0, 20, 0, 170)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = true
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    -- Scrolling grid
    self.collectionScroll = Instance.new("ScrollingFrame")
    self.collectionScroll.Name = "CollectionScroll"
    self.collectionScroll.Size = UDim2.new(1, 0, 1, 0)
    self.collectionScroll.BackgroundTransparency = 1
    self.collectionScroll.BorderSizePixel = 0
    self.collectionScroll.ScrollBarThickness = 6
    self.collectionScroll.ScrollBarImageColor3 = colors.primary
    self.collectionScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.collectionScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.collectionScroll.ZIndex = 19
    self.collectionScroll.Parent = frame

    UIComponents.applyPadding(self.collectionScroll, "md")

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 160, 0, 200)
    layout.CellPadding = UDim2.new(0, 16, 0, 16)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = self.collectionScroll

    -- Empty state
    self.collectionEmpty = Instance.new("TextLabel")
    self.collectionEmpty.Name = "EmptyLabel"
    self.collectionEmpty.Text = UIComponents.L("pets.empty_collection")
    self.collectionEmpty.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    self.collectionEmpty.TextSize = 18
    self.collectionEmpty.TextColor3 = colors.textTertiary
    self.collectionEmpty.BackgroundTransparency = 1
    self.collectionEmpty.Size = UDim2.new(1, 0, 0, 50)
    self.collectionEmpty.Position = UDim2.new(0, 0, 0.5, -25)
    self.collectionEmpty.TextXAlignment = Enum.TextXAlignment.Center
    self.collectionEmpty.Visible = false
    self.collectionEmpty.ZIndex = 20
    self.collectionEmpty.Parent = frame

    self.collectionView = frame
end

function PetUI:CreateEvolutionView()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "EvolutionView"
    frame.Size = UDim2.new(1, -40, 1, -220)
    frame.Position = UDim2.new(0, 20, 0, 170)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    -- Pet selector at top
    local selectorFrame = Instance.new("Frame")
    selectorFrame.Name = "PetSelector"
    selectorFrame.Size = UDim2.new(1, 0, 0, 100)
    selectorFrame.BackgroundTransparency = 1
    selectorFrame.Parent = frame

    local selectorLayout = Instance.new("UIListLayout")
    selectorLayout.FillDirection = Enum.FillDirection.Horizontal
    selectorLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    selectorLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    selectorLayout.Padding = UDim.new(0, 16)
    selectorLayout.Parent = selectorFrame

    -- Previous pet button
    self.evoPrevBtn = UIComponents.CreateButton({
        text = "◀",
        size = UDim2.new(0, 50, 0, 50),
        variant = "outline",
        sizeVariant = "lg",
        onClick = function() self:SelectEvoPet(-1) end,
        parent = selectorFrame,
    })

    -- Current pet display
    self.evoPetFrame = Instance.new("Frame")
    self.evoPetFrame.Name = "EvoPetFrame"
    self.evoPetFrame.Size = UDim2.new(0, 150, 0, 150)
    self.evoPetFrame.BackgroundTransparency = 1
    self.evoPetFrame.Parent = selectorFrame

    self.evoPetImage = Instance.new("ImageLabel")
    self.evoPetImage.Name = "EvoPetImage"
    self.evoPetImage.Size = UDim2.new(1, 0, 1, 0)
    self.evoPetImage.BackgroundTransparency = 1
    self.evoPetImage.ScaleType = Enum.ScaleType.Fit
    self.evoPetImage.Parent = self.evoPetFrame

    -- Next pet button
    self.evoNextBtn = UIComponents.CreateButton({
        text = "▶",
        size = UDim2.new(0, 50, 0, 50),
        variant = "outline",
        sizeVariant = "lg",
        onClick = function() self:SelectEvoPet(1) end,
        parent = selectorFrame,
    })

    -- Evolution path
    self.evoPathFrame = Instance.new("Frame")
    self.evoPathFrame.Name = "EvoPathFrame"
    self.evoPathFrame.Size = UDim2.new(1, 0, 1, -120)
    self.evoPathFrame.Position = UDim2.new(0, 0, 0, 120)
    self.evoPathFrame.BackgroundTransparency = 1
    self.evoPathFrame.Parent = frame

    local pathLayout = Instance.new("UIListLayout")
    pathLayout.FillDirection = Enum.FillDirection.Horizontal
    pathLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    pathLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    pathLayout.Padding = UDim.new(0, 20)
    pathLayout.Parent = self.evoPathFrame

    -- Requirements
    self.evoRequirements = Instance.new("Frame")
    self.evoRequirements.Name = "EvoRequirements"
    self.evoRequirements.Size = UDim2.new(1, 0, 0, 120)
    self.evoRequirements.Position = UDim2.new(0, 0, 1, -120)
    self.evoRequirements.BackgroundTransparency = 1
    self.evoRequirements.Parent = frame

    self.evolutionView = frame
end

function PetUI:CreateSkillsView()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "SkillsView"
    frame.Size = UDim2.new(1, -40, 1, -220)
    frame.Position = UDim2.new(0, 20, 0, 170)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    -- Pet selector
    local selectorFrame = Instance.new("Frame")
    selectorFrame.Name = "SkillPetSelector"
    selectorFrame.Size = UDim2.new(1, 0, 0, 80)
    selectorFrame.BackgroundTransparency = 1
    selectorFrame.Parent = frame

    local selectorLayout = Instance.new("UIListLayout")
    selectorLayout.FillDirection = Enum.FillDirection.Horizontal
    selectorLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    selectorLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    selectorLayout.Padding = UDim.new(0, 16)
    selectorLayout.Parent = selectorFrame

    self.skillPrevBtn = UIComponents.CreateButton({
        text = "◀",
        size = UDim2.new(0, 50, 0, 50),
        variant = "outline",
        sizeVariant = "lg",
        onClick = function() self:SelectSkillPet(-1) end,
        parent = selectorFrame,
    })

    self.skillPetLabel = Instance.new("TextLabel")
    self.skillPetLabel.Name = "SkillPetLabel"
    self.skillPetLabel.Text = "Select a pet"
    self.skillPetLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.skillPetLabel.TextSize = 20
    self.skillPetLabel.TextColor3 = colors.textPrimary
    self.skillPetLabel.BackgroundTransparency = 1
    self.skillPetLabel.Size = UDim2.new(0, 300, 1, 0)
    self.skillPetLabel.TextXAlignment = Enum.TextXAlignment.Center
    self.skillPetLabel.Parent = selectorFrame

    self.skillNextBtn = UIComponents.CreateButton({
        text = "▶",
        size = UDim2.new(0, 50, 0, 50),
        variant = "outline",
        sizeVariant = "lg",
        onClick = function() self:SelectSkillPet(1) end,
        parent = selectorFrame,
    })

    -- Skills list
    self.skillsScroll = Instance.new("ScrollingFrame")
    self.skillsScroll.Name = "SkillsScroll"
    self.skillsScroll.Size = UDim2.new(1, 0, 1, -100)
    self.skillsScroll.Position = UDim2.new(0, 0, 0, 100)
    self.skillsScroll.BackgroundTransparency = 1
    self.skillsScroll.BorderSizePixel = 0
    self.skillsScroll.ScrollBarThickness = 6
    self.skillsScroll.ScrollBarImageColor3 = colors.primary
    self.skillsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    self.skillsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.skillsScroll.ZIndex = 19
    self.skillsScroll.Parent = frame

    UIComponents.applyPadding(self.skillsScroll, "md")

    local skillsLayout = Instance.new("UIListLayout")
    skillsLayout.Padding = UDim.new(0, 12)
    skillsLayout.Parent = self.skillsScroll

    self.skillsView = frame
end

function PetUI:CreateMutationView()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "MutationView"
    frame.Size = UDim2.new(1, -40, 1, -220)
    frame.Position = UDim2.new(0, 20, 0, 170)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    -- Info text
    local info = Instance.new("TextLabel")
    info.Name = "MutationInfo"
    info.Text = UIComponents.L("pets.mutation_info")
    info.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    info.TextSize = 16
    info.TextColor3 = colors.textSecondary
    info.TextWrapped = true
    info.BackgroundTransparency = 1
    info.Size = UDim2.new(1, 0, 0, 60)
    info.TextXAlignment = Enum.TextXAlignment.Center
    info.Parent = frame

    -- Mutation tiers
    self.mutationTiersFrame = Instance.new("Frame")
    self.mutationTiersFrame.Name = "MutationTiers"
    self.mutationTiersFrame.Size = UDim2.new(1, 0, 1, -80)
    self.mutationTiersFrame.Position = UDim2.new(0, 0, 0, 80)
    self.mutationTiersFrame.BackgroundTransparency = 1
    self.mutationTiersFrame.Parent = frame

    local tiersLayout = Instance.new("UIListLayout")
    tiersLayout.FillDirection = Enum.FillDirection.Vertical
    tiersLayout.Padding = UDim.new(0, 16)
    tiersLayout.Parent = self.mutationTiersFrame

    -- Create tier cards
    local tiers = MutationSystem.GetAllTiers()
    for _, tier in ipairs(tiers) do
        self:CreateMutationTierCard(tier)
    end

    self.mutationView = frame
end

function PetUI:CreateMutationTierCard(tier: { [string]: any })
    local colors = UIComponents.GetColors()

    local card = Instance.new("Frame")
    card.Name = "Tier_" .. tier.name
    card.Size = UDim2.new(1, 0, 0, 100)
    card.BackgroundColor3 = colors.backgroundCard
    card.BackgroundTransparency = 0.5
    UIComponents.applyCorner(card, "md")
    UIComponents.applyStroke(card, tier.color, 1, 0.5)
    card.Parent = self.mutationTiersFrame

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 16)
    layout.Parent = card

    UIComponents.applyPadding(card, "md")

    -- Tier icon/color
    local icon = Instance.new("Frame")
    icon.Name = "TierIcon"
    icon.Size = UDim2.new(0, 60, 0, 60)
    icon.BackgroundColor3 = tier.color
    UIComponents.applyCorner(icon, "full")
    icon.Parent = card

    local iconLabel = Instance.new("TextLabel")
    iconLabel.Text = tier.icon or "✨"
    iconLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    iconLabel.TextSize = 28
    iconLabel.TextColor3 = colors.textInverse
    iconLabel.BackgroundTransparency = 1
    iconLabel.Size = UDim2.new(1, 0, 1, 0)
    iconLabel.Parent = icon

    -- Tier info
    local infoFrame = Instance.new("Frame")
    infoFrame.Name = "TierInfo"
    infoFrame.Size = UDim2.new(1, -100, 1, 0)
    infoFrame.BackgroundTransparency = 1
    infoFrame.Parent = card

    local infoLayout = Instance.new("UIListLayout")
    infoLayout.Padding = UDim.new(0, 4)
    infoLayout.Parent = infoFrame

    local name = Instance.new("TextLabel")
    name.Text = tier.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    name.TextSize = 20
    name.TextColor3 = tier.color
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 28)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = infoFrame

    local desc = Instance.new("TextLabel")
    desc.Text = tier.description
    desc.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    desc.TextSize = 14
    desc.TextColor3 = colors.textSecondary
    desc.BackgroundTransparency = 1
    desc.Size = UDim2.new(1, 0, 0, 20)
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.TextWrapped = true
    desc.Parent = infoFrame

    local chance = Instance.new("TextLabel")
    chance.Text = UIComponents.L("pets.mutation_chance", { chance = string.format("%.2f%%", tier.chance * 100) })
    chance.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    chance.TextSize = 14
    chance.TextColor3 = colors.warning
    chance.BackgroundTransparency = 1
    chance.Size = UDim2.new(1, 0, 0, 20)
    chance.TextXAlignment = Enum.TextXAlignment.Left
    chance.Parent = infoFrame

    -- Mutations in this tier
    local mutationsFrame = Instance.new("Frame")
    mutationsFrame.Name = "Mutations"
    mutationsFrame.Size = UDim2.new(0, 200, 1, 0)
    mutationsFrame.BackgroundTransparency = 1
    mutationsFrame.Parent = card

    local mutLayout = Instance.new("UIListLayout")
    mutLayout.FillDirection = Enum.FillDirection.Horizontal
    mutLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    mutLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    mutLayout.Padding = UDim.new(0, 8)
    mutLayout.Parent = mutationsFrame

    for _, mutName in ipairs(tier.mutations or {}) do
        local mutBtn = Instance.new("TextButton")
        mutBtn.Text = mutName
        mutBtn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        mutBtn.TextSize = 12
        mutBtn.TextColor3 = colors.textSecondary
        mutBtn.AutoButtonColor = false
        mutBtn.BackgroundColor3 = tier.color
        mutBtn.BackgroundTransparency = 0.8
        mutBtn.Size = UDim2.new(0, 80, 0, 30)
        UIComponents.applyCorner(mutBtn, "full")
        mutBtn.Parent = mutationsFrame
    end
end

function PetUI:CreatePetDetailPanel()
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "PetDetailPanel"
    frame.Size = UDim2.new(0, 350, 1, -220)
    frame.Position = UDim2.new(1, -370, 0, 170)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.3
    frame.Visible = false
    frame.ZIndex = 18
    frame.Parent = self.screenGui

    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.borderLight, 1, 0.5)

    UIComponents.applyPadding(frame, "lg")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 16)
    layout.Parent = frame

    -- Pet image
    self.detailPetImage = Instance.new("ImageLabel")
    self.detailPetImage.Name = "DetailPetImage"
    self.detailPetImage.Size = UDim2.new(1, 0, 0, 180)
    self.detailPetImage.BackgroundTransparency = 1
    self.detailPetImage.ScaleType = Enum.ScaleType.Fit
    self.detailPetImage.Parent = frame

    -- Name and level
    self.detailPetName = Instance.new("TextLabel")
    self.detailPetName.Name = "DetailPetName"
    self.detailPetName.Text = ""
    self.detailPetName.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.detailPetName.TextSize = 22
    self.detailPetName.TextColor3 = colors.textPrimary
    self.detailPetName.BackgroundTransparency = 1
    self.detailPetName.Size = UDim2.new(1, 0, 0, 30)
    self.detailPetName.TextXAlignment = Enum.TextXAlignment.Center
    self.detailPetName.TextWrapped = true
    self.detailPetName.Parent = frame

    -- Archetype badge
    self.detailArchetype = Instance.new("TextLabel")
    self.detailArchetype.Name = "DetailArchetype"
    self.detailArchetype.Text = ""
    self.detailArchetype.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.detailArchetype.TextSize = 14
    self.detailArchetype.BackgroundTransparency = 1
    self.detailArchetype.Size = UDim2.new(1, 0, 0, 24)
    self.detailArchetype.TextXAlignment = Enum.TextXAlignment.Center
    self.detailArchetype.Parent = frame

    -- Stats
    self.detailPetStats = Instance.new("Frame")
    self.detailPetStats.Name = "DetailPetStats"
    self.detailPetStats.Size = UDim2.new(1, 0, 0, 120)
    self.detailPetStats.BackgroundTransparency = 1
    self.detailPetStats.Parent = frame

    -- Actions
    self.detailPetActions = Instance.new("Frame")
    self.detailPetActions.Name = "DetailPetActions"
    self.detailPetActions.Size = UDim2.new(1, 0, 0, 100)
    self.detailPetActions.BackgroundTransparency = 1
    self.detailPetActions.Parent = frame

    local actionsLayout = Instance.new("UIListLayout")
    actionsLayout.FillDirection = Enum.FillDirection.Vertical
    actionsLayout.Padding = UDim.new(0, 8)
    actionsLayout.Parent = self.detailPetActions

    self.detailPanel = frame
end

function PetUI:UpdatePets(pets: { [string]: any })
    self.pets = pets
    self:RefreshCurrentView()
    self:UpdateHeaderStats()
end

function PetUI:UpdateHeaderStats()
    local count = 0
    local active = nil
    for _, pet in pairs(self.pets) do
        count = count + 1
        if pet.isActive then active = pet end
    end

    self.slotsLabel.Text = string.format("%d/3", count)

    if active then
        self.activePetLabel.Text = active.name .. " (Lv." .. active.level .. ")"
        self.activePetLabel.TextColor3 = UIComponents.GetColors().textPrimary
    else
        self.activePetLabel.Text = UIComponents.L("pets.no_active")
        self.activePetLabel.TextColor3 = UIComponents.GetColors().textSecondary
    end
end

function PetUI:SwitchTab(tabId: string)
    self.collectionView.Visible = tabId == "collection"
    self.evolutionView.Visible = tabId == "evolution"
    self.skillsView.Visible = tabId == "skills"
    self.mutationView.Visible = tabId == "mutation"

    self:RefreshCurrentView()
end

function PetUI:RefreshCurrentView()
    if self.currentTab == "collection" then
        self:RefreshCollection()
    elseif self.currentTab == "evolution" then
        self:RefreshEvolution()
    elseif self.currentTab == "skills" then
        self:RefreshSkills()
    elseif self.currentTab == "mutation" then
        -- Static content
    end
end

function PetUI:RefreshCollection()
    -- Clear
    for _, child in ipairs(self.collectionScroll:GetChildren()) do
        if child:IsA("Frame") or child:IsA("ImageButton") then
            child:Destroy()
        end
    end

    -- Filter owned pets
    local ownedPets = {}
    for _, pet in pairs(self.pets) do
        table.insert(ownedPets, pet)
    end

    table.sort(ownedPets, function(a, b)
        if a.isActive ~= b.isActive then return a.isActive end
        return (a.level or 1) > (b.level or 1)
    end)

    self.collectionEmpty.Visible = #ownedPets == 0

    for i, pet in ipairs(ownedPets) do
        self:CreatePetCard(pet, i)
    end
end

function PetUI:CreatePetCard(pet: { [string]: any }, index: number)
    local colors = UIComponents.GetColors()

    local card = Instance.new("Frame")
    card.Name = "PetCard_" .. pet.id
    card.Size = UDim2.new(0, 160, 0, 200)
    card.BackgroundColor3 = colors.backgroundCard
    card.BackgroundTransparency = 0.3
    card.LayoutOrder = index
    card.ZIndex = 20
    card.Parent = self.collectionScroll

    UIComponents.applyCorner(card, "md")
    UIComponents.applyStroke(card, colors.borderLight, 1, 0.5)

    -- Active indicator
    if pet.isActive then
        UIComponents.applyStroke(card, colors.success, 2, 0.3)
    end

    -- Mutation glow
    if pet.mutation and pet.mutation ~= "Normal" then
        local mutColor = self:GetMutationColor(pet.mutation)
        UIComponents.applyStroke(card, mutColor, 2, 0.5)
    end

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = card

    UIComponents.applyPadding(card, "sm")

    -- Image
    local image = Instance.new("ImageLabel")
    image.Name = "PetImage"
    image.Image = pet.image or "rbxassetid://0"
    image.Size = UDim2.new(0, 120, 0, 120)
    image.BackgroundTransparency = 1
    image.ScaleType = Enum.ScaleType.Fit
    image.Parent = card

    -- Name
    local name = Instance.new("TextLabel")
    name.Name = "PetName"
    name.Text = pet.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    name.TextSize = 14
    name.TextColor3 = colors.textPrimary
    name.TextXAlignment = Enum.TextXAlignment.Center
    name.TextWrapped = true
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 20)
    name.Parent = card

    -- Level
    local level = Instance.new("TextLabel")
    level.Name = "PetLevel"
    level.Text = UIComponents.L("pets.level", { level = pet.level or 1 })
    level.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    level.TextSize = 12
    level.TextColor3 = colors.primary
    level.BackgroundTransparency = 1
    level.Size = UDim2.new(1, 0, 0, 18)
    level.TextXAlignment = Enum.TextXAlignment.Center
    level.Parent = card

    -- Archetype
    local archetype = Instance.new("TextLabel")
    archetype.Name = "PetArchetype"
    archetype.Text = pet.archetype or "Unknown"
    archetype.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    archetype.TextSize = 11
    archetype.TextColor3 = colors.textSecondary
    archetype.BackgroundTransparency = 1
    archetype.Size = UDim2.new(1, 0, 0, 16)
    archetype.TextXAlignment = Enum.TextXAlignment.Center
    archetype.Parent = card

    -- Click
    local clickArea = Instance.new("TextButton")
    clickArea.Name = "ClickArea"
    clickArea.Size = UDim2.new(1, 0, 1, 0)
    clickArea.BackgroundTransparency = 1
    clickArea.Text = ""
    clickArea.ZIndex = 21
    clickArea.Parent = card

    clickArea.MouseButton1Click:Connect(function()
        self:SelectPet(pet)
    end)
end

function PetUI:SelectPet(pet: { [string]: any })
    self.selectedPet = pet
    self:ShowDetailPanel(pet)
end

function PetUI:ShowDetailPanel(pet: { [string]: any })
    local colors = UIComponents.GetColors()

    self.detailPetImage.Image = pet.image or "rbxassetid://0"
    self.detailPetName.Text = pet.name
    self.detailArchetype.Text = pet.archetype or "Unknown"
    self.detailArchetype.TextColor3 = self:GetArchetypeColor(pet.archetype)

    -- Clear stats
    for _, child in ipairs(self.detailPetStats:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    -- Stats
    local stats = {
        { label = UIComponents.L("pets.level"), value = pet.level or 1, max = pet.maxLevel or 50, color = colors.primary },
        { label = UIComponents.L("pets.xp"), value = pet.xp or 0, max = pet.maxXp or 100, color = colors.warning },
        { label = UIComponents.L("pets.happiness"), value = pet.happiness or 100, max = 100, color = colors.success },
        { label = UIComponents.L("pets.energy"), value = pet.energy or 100, max = 100, color = colors.info },
    }

    for _, stat in ipairs(stats) do
        local statFrame = Instance.new("Frame")
        statFrame.Size = UDim2.new(1, 0, 0, 24)
        statFrame.BackgroundTransparency = 1
        statFrame.Parent = self.detailPetStats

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

        local bar = UIComponents.CreateProgressBar({
            size = UDim2.new(0, 180, 0, 8),
            color = stat.color,
            backgroundColor = colors.neutral700,
            parent = statFrame,
        })
        UIComponents.UpdateProgressBar(bar, stat.max > 0 and stat.value / stat.max or 0)

        local value = Instance.new("TextLabel")
        value.Text = string.format("%d/%d", stat.value, stat.max)
        value.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        value.TextSize = 12
        value.TextColor3 = colors.textSecondary
        value.BackgroundTransparency = 1
        value.Size = UDim2.new(0, 60, 1, 0)
        value.TextXAlignment = Enum.TextXAlignment.Left
        value.Parent = statFrame
    end

    -- Clear actions
    for _, child in ipairs(self.detailPetActions:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("Frame") then child:Destroy() end
    end

    -- Actions
    if pet.isActive then
        local deactivateBtn = UIComponents.CreateButton({
            text = UIComponents.L("pets.deactivate"),
            variant = "outline",
            sizeVariant = "md",
            onClick = function()
                RemoteGateway.FireServer("DeactivatePet", pet.id)
                self:HideDetailPanel()
            end,
            parent = self.detailPetActions,
        })
    else
        local activateBtn = UIComponents.CreateButton({
            text = UIComponents.L("pets.activate"),
            variant = "primary",
            sizeVariant = "md",
            onClick = function()
                RemoteGateway.FireServer("ActivatePet", pet.id)
                self:HideDetailPanel()
            end,
            parent = self.detailPetActions,
        })
    end

    local feedBtn = UIComponents.CreateButton({
        text = UIComponents.L("pets.feed"),
        variant = "secondary",
        sizeVariant = "md",
        onClick = function()
            RemoteGateway.FireServer("FeedPet", pet.id)
        end,
        parent = self.detailPetActions,
    })

    local playBtn = UIComponents.CreateButton({
        text = UIComponents.L("pets.play"),
        variant = "ghost",
        sizeVariant = "md",
        onClick = function()
            RemoteGateway.FireServer("PlayWithPet", pet.id)
        end,
        parent = self.detailPetActions,
    })

    self.detailPanel.Visible = true
    self.detailPanel.Position = UDim2.new(1, 20, 0, 170)
    TweenService:Create(self.detailPanel, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(1, -370, 0, 170)
    }):Play()
end

function PetUI:GetArchetypeColor(archetype: string): Color3
    local colors = {
        Quadruped = Color3.fromRGB(139, 69, 19),
        Biped = Color3.fromRGB(70, 130, 180),
        Flyer = Color3.fromRGB(173, 216, 230),
        Swimmer = Color3.fromRGB(0, 191, 255),
    }
    return colors[archetype] or Color3.fromRGB(255, 255, 255)
end

function PetUI:GetMutationColor(mutation: string): Color3
    local colors = {
        Dourada = Color3.fromRGB(255, 215, 0),
        Diamante = Color3.fromRGB(0, 191, 255),
        Arcoiris = Color3.fromRGB(255, 0, 255),
        Radioativa = Color3.fromRGB(0, 255, 0),
    }
    return colors[mutation] or Color3.fromRGB(255, 255, 255)
end

function PetUI:HideDetailPanel()
    if self.detailPanel.Visible then
        TweenService:Create(self.detailPanel, TweenInfo.new(0.2), { Position = UDim2.new(1, 20, 0, 170) }):Play()
        task.wait(0.2)
        self.detailPanel.Visible = false
    end
    self.selectedPet = nil
end

function PetUI:RefreshEvolution()
    if not self.selectedPet then
        -- Select first pet
        for _, pet in pairs(self.pets) do
            self.selectedPet = pet
            break
        end
    end

    if self.selectedPet then
        self:UpdateEvolutionView(self.selectedPet)
    end
end

function PetUI:UpdateEvolutionView(pet: { [string]: any })
    self.evoPetImage.Image = pet.image or "rbxassetid://0"

    -- Clear path
    for _, child in ipairs(self.evoPathFrame:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    -- Get evolution path
    local path = PetSystem.GetEvolutionPath(pet.archetype, pet.tier or 1)
    for i, stage in ipairs(path) do
        local stageFrame = Instance.new("Frame")
        stageFrame.Name = "Stage_" .. i
        stageFrame.Size = UDim2.new(0, 100, 0, 120)
        stageFrame.BackgroundTransparency = 1
        stageFrame.Parent = self.evoPathFrame

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 8)
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.Parent = stageFrame

        local img = Instance.new("ImageLabel")
        img.Image = stage.image or "rbxassetid://0"
        img.Size = UDim2.new(0, 80, 0, 80)
        img.BackgroundTransparency = 1
        img.ScaleType = Enum.ScaleType.Fit
        img.Parent = stageFrame

        local label = Instance.new("TextLabel")
        label.Text = stage.name
        label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        label.TextSize = 12
        label.TextColor3 = UIComponents.GetColors().textPrimary
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, 0, 0, 18)
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.TextWrapped = true
        label.Parent = stageFrame

        -- Arrow between stages
        if i < #path then
            local arrow = Instance.new("TextLabel")
            arrow.Text = "→"
            arrow.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
            arrow.TextSize = 24
            arrow.TextColor3 = UIComponents.GetColors().textTertiary
            arrow.BackgroundTransparency = 1
            arrow.Size = UDim2.new(0, 30, 0, 120)
            arrow.Parent = self.evoPathFrame
        end
    end

    -- Requirements
    for _, child in ipairs(self.evoRequirements:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    local req = PetSystem.GetEvolutionRequirements(pet.archetype, (pet.tier or 1) + 1)
    if req then
        local reqLayout = Instance.new("UIListLayout")
        reqLayout.FillDirection = Enum.FillDirection.Horizontal
        reqLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        reqLayout.Padding = UDim.new(0, 24)
        reqLayout.Parent = self.evoRequirements

        for _, r in ipairs(req) do
            local reqCard = Instance.new("Frame")
            reqCard.Size = UDim2.new(0, 120, 0, 100)
            reqCard.BackgroundColor3 = UIComponents.GetColors().backgroundCard
            reqCard.BackgroundTransparency = 0.3
            UIComponents.applyCorner(reqCard, "md")
            reqCard.Parent = self.evoRequirements

            local cardLayout = Instance.new("UIListLayout")
            cardLayout.Padding = UDim.new(0, 8)
            cardLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
            cardLayout.Parent = reqCard

            UIComponents.applyPadding(reqCard, "sm")

            local icon = Instance.new("TextLabel")
            icon.Text = r.icon or "📦"
            icon.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
            icon.TextSize = 28
            icon.BackgroundTransparency = 1
            icon.Size = UDim2.new(1, 0, 0, 36)
            icon.Parent = reqCard

            local text = Instance.new("TextLabel")
            text.Text = string.format("%s: %d/%d", r.name, r.current, r.required)
            text.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
            text.TextSize = 12
            text.TextColor3 = r.current >= r.required and UIComponents.GetColors().success or UIComponents.GetColors().error
            text.BackgroundTransparency = 1
            text.Size = UDim2.new(1, 0, 0, 18)
            text.TextXAlignment = Enum.TextXAlignment.Center
            text.TextWrapped = true
            text.Parent = reqCard

            local bar = UIComponents.CreateProgressBar({
                size = UDim2.new(0.8, 0, 0, 6),
                color = r.current >= r.required and UIComponents.GetColors().success or UIComponents.GetColors().error,
                backgroundColor = UIComponents.GetColors().neutral700,
                parent = reqCard,
            })
            UIComponents.UpdateProgressBar(bar, r.required > 0 and r.current / r.required or 0)
        end

        -- Evolve button
        if req.canEvolve then
            local evolveBtn = UIComponents.CreateButton({
                text = UIComponents.L("pets.evolve"),
                variant = "success",
                sizeVariant = "lg",
                onClick = function()
                    RemoteGateway.FireServer("EvolvePet", pet.id)
                end,
                parent = self.evoRequirements,
            })
        end
    end
end

function PetUI:SelectEvoPet(direction: number)
    -- Implementation for cycling through pets in evolution view
end

function PetUI:RefreshSkills()
    if not self.selectedPet then
        for _, pet in pairs(self.pets) do
            self.selectedPet = pet
            break
        end
    end

    if self.selectedPet then
        self:UpdateSkillsView(self.selectedPet)
    end
end

function PetUI:UpdateSkillsView(pet: { [string]: any })
    self.skillPetLabel.Text = pet.name .. " (Lv." .. (pet.level or 1) .. ")"

    -- Clear
    for _, child in ipairs(self.skillsScroll:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    local skills = PetSystem.GetPetSkills(pet.archetype, pet.tier or 1)
    for _, skill in ipairs(skills) do
        self:CreateSkillCard(skill, pet)
    end
end

function PetUI:CreateSkillCard(skill: { [string]: any }, pet: { [string]: any })
    local colors = UIComponents.GetColors()

    local isUnlocked = (pet.level or 1) >= (skill.unlockLevel or 1)
    local isActive = pet.activeSkills and pet.activeSkills[skill.id]

    local card = Instance.new("Frame")
    card.Name = "Skill_" .. skill.id
    card.Size = UDim2.new(1, 0, 0, 80)
    card.BackgroundColor3 = isUnlocked and colors.backgroundCard or colors.neutral800
    card.BackgroundTransparency = isUnlocked and 0.3 or 0.7
    UIComponents.applyCorner(card, "md")
    UIComponents.applyStroke(card, isUnlocked and colors.borderLight or colors.borderMedium, 1, 0.5)
    card.Parent = self.skillsScroll

    UIComponents.applyPadding(card, "md")

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 16)
    layout.Parent = card

    -- Icon
    local icon = Instance.new("TextLabel")
    icon.Text = skill.icon or "⚡"
    icon.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    icon.TextSize = 32
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.new(0, 50, 0, 50)
    icon.TextTransparency = isUnlocked and 0 or 0.5
    icon.Parent = card

    -- Info
    local infoFrame = Instance.new("Frame")
    infoFrame.Size = UDim2.new(1, -100, 1, 0)
    infoFrame.BackgroundTransparency = 1
    infoFrame.Parent = card

    local infoLayout = Instance.new("UIListLayout")
    infoLayout.Padding = UDim.new(0, 4)
    infoLayout.Parent = infoFrame

    local name = Instance.new("TextLabel")
    name.Text = skill.name
    name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    name.TextSize = 16
    name.TextColor3 = isUnlocked and colors.textPrimary or colors.textTertiary
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, 0, 0, 22)
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = infoFrame

    local desc = Instance.new("TextLabel")
    desc.Text = skill.description
    desc.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    desc.TextSize = 12
    desc.TextColor3 = isUnlocked and colors.textSecondary or colors.textTertiary
    desc.BackgroundTransparency = 1
    desc.Size = UDim2.new(1, 0, 0, 18)
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.TextWrapped = true
    desc.Parent = infoFrame

    local unlockText = Instance.new("TextLabel")
    unlockText.Text = isUnlocked and (isActive and UIComponents.L("pets.skill_active") or UIComponents.L("pets.skill_unlocked")) or UIComponents.L("pets.skill_locked", { level = skill.unlockLevel })
    unlockText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    unlockText.TextSize = 11
    unlockText.TextColor3 = isActive and colors.success or (isUnlocked and colors.warning or colors.error)
    unlockText.BackgroundTransparency = 1
    unlockText.Size = UDim2.new(1, 0, 0, 16)
    unlockText.TextXAlignment = Enum.TextXAlignment.Left
    unlockText.Parent = infoFrame

    -- Toggle button
    if isUnlocked then
        local toggleBtn = Instance.new("TextButton")
        toggleBtn.Text = isActive and UIComponents.L("pets.deactivate_skill") or UIComponents.L("pets.activate_skill")
        toggleBtn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        toggleBtn.TextSize = 12
        toggleBtn.AutoButtonColor = false
        toggleBtn.BackgroundColor3 = isActive and colors.success or colors.primary
        toggleBtn.TextColor3 = colors.textInverse
        toggleBtn.Size = UDim2.new(0, 100, 0, 32)
        UIComponents.applyCorner(toggleBtn, "full")
        toggleBtn.Parent = card

        toggleBtn.MouseButton1Click:Connect(function()
            RemoteGateway.FireServer("TogglePetSkill", pet.id, skill.id, not isActive)
        end)
    end
end

function PetUI:SelectSkillPet(direction: number)
    -- Implementation for cycling through pets in skills view
end

function PetUI:Show()
    if self.isVisible then return end
    self.isVisible = true
    self.screenGui.Enabled = true

    RemoteGateway.FireServer("RequestPets")

    -- Animate in
end

function PetUI:Hide()
    if not self.isVisible then return end
    self.isVisible = false

    self:HideDetailPanel()

    -- Animate out
    task.wait(0.2)
    self.screenGui.Enabled = false
end

function PetUI:Destroy()
    if self.screenGui then
        self.screenGui:Destroy()
    end
end

return PetUI