--!strict
-- Tutorial: Interactive tutorial system with guided steps

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIComponents = require(script.Parent.Parent.UIComponents)
local RemoteGateway = require(ReplicatedStorage.shared.RemoteGateway)

local Tutorial = {}
Tutorial.__index = Tutorial

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

function Tutorial.new()
    local self = setmetatable({}, Tutorial)
    self.screenGui = nil
    self.isActive = false
    self.currentStep = 0
    self.tutorialData = nil
    self.highlightFrame = nil
    self.overlayFrame = nil
    self.stepFrame = nil
    self.connections = {}
    return self
end

function Tutorial:Initialize()
    self.screenGui = Instance.new("ScreenGui")
    self.screenGui.Name = "Tutorial"
    self.screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    self.screenGui.DisplayOrder = 50
    self.screenGui.ResetOnSpawn = false
    self.screenGui.IgnoreGuiInset = true
    self.screenGui.Enabled = false
    self.screenGui.Parent = playerGui

    -- Full-screen overlay for highlighting
    self.overlayFrame = Instance.new("Frame")
    self.overlayFrame.Name = "Overlay"
    self.overlayFrame.Size = UDim2.new(1, 0, 1, 0)
    self.overlayFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    self.overlayFrame.BackgroundTransparency = 0.7
    self.overlayFrame.BorderSizePixel = 0
    self.overlayFrame.ZIndex = 49
    self.overlayFrame.Visible = false
    self.overlayFrame.Parent = self.screenGui

    -- Highlight frame (cutout effect)
    self.highlightFrame = Instance.new("Frame")
    self.highlightFrame.Name = "Highlight"
    self.highlightFrame.BackgroundTransparency = 1
    self.highlightFrame.BorderSizePixel = 0
    self.highlightFrame.ZIndex = 50
    self.highlightFrame.Visible = false
    self.highlightFrame.Parent = self.screenGui

    -- Step instruction frame
    self.stepFrame = Instance.new("Frame")
    self.stepFrame.Name = "StepFrame"
    self.stepFrame.Size = UDim2.new(0, 400, 0, 200)
    self.stepFrame.BackgroundTransparency = 1
    self.stepFrame.ZIndex = 51
    self.stepFrame.Visible = false
    self.stepFrame.Parent = self.screenGui

    self:BuildStepFrame()

    RemoteGateway.OnClientEvent("TutorialStarted", function(data: { [string]: any })
        self:StartTutorial(data.tutorialId, data.startStep)
    end)

    RemoteGateway.OnClientEvent("TutorialStepCompleted", function()
        self:NextStep()
    end)

    RemoteGateway.OnClientEvent("TutorialSkipped", function()
        self:SkipTutorial()
    end)

    return self
end

function Tutorial:BuildStepFrame()
    local colors = UIComponents.GetColors()

    local frame = self.stepFrame
    frame.BackgroundColor3 = colors.backgroundCard
    frame.BackgroundTransparency = 0.1
    UIComponents.applyCorner(frame, "lg")
    UIComponents.applyStroke(frame, colors.primary, 2)

    UIComponents.applyPadding(frame, "lg")

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 16)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = frame

    -- Step counter
    self.stepCounter = Instance.new("TextLabel")
    self.stepCounter.Name = "StepCounter"
    self.stepCounter.Text = "1 / 5"
    self.stepCounter.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.stepCounter.TextSize = 14
    self.stepCounter.TextColor3 = colors.primary
    self.stepCounter.BackgroundTransparency = 1
    self.stepCounter.Size = UDim2.new(1, 0, 0, 20)
    self.stepCounter.TextXAlignment = Enum.TextXAlignment.Center
    self.stepCounter.Parent = frame

    -- Title
    self.stepTitle = Instance.new("TextLabel")
    self.stepTitle.Name = "StepTitle"
    self.stepTitle.Text = ""
    self.stepTitle.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    self.stepTitle.TextSize = 22
    self.stepTitle.TextColor3 = colors.textPrimary
    self.stepTitle.BackgroundTransparency = 1
    self.stepTitle.Size = UDim2.new(1, 0, 0, 30)
    self.stepTitle.TextXAlignment = Enum.TextXAlignment.Center
    self.stepTitle.TextWrapped = true
    self.stepTitle.Parent = frame

    -- Description
    self.stepDescription = Instance.new("TextLabel")
    self.stepDescription.Name = "StepDescription"
    self.stepDescription.Text = ""
    self.stepDescription.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    self.stepDescription.TextSize = 16
    self.stepDescription.TextColor3 = colors.textSecondary
    self.stepDescription.BackgroundTransparency = 1
    self.stepDescription.Size = UDim2.new(1, 0, 0, 60)
    self.stepDescription.TextXAlignment = Enum.TextXAlignment.Center
    self.stepDescription.TextWrapped = true
    self.stepDescription.Parent = frame

    -- Action hint
    self.stepHint = Instance.new("TextLabel")
    self.stepHint.Name = "StepHint"
    self.stepHint.Text = ""
    self.stepHint.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    self.stepHint.TextSize = 14
    self.stepHint.TextColor3 = colors.warning
    self.stepHint.BackgroundTransparency = 1
    self.stepHint.Size = UDim2.new(1, 0, 0, 24)
    self.stepHint.TextXAlignment = Enum.TextXAlignment.Center
    self.stepHint.Parent = frame

    -- Buttons
    local btnFrame = Instance.new("Frame")
    btnFrame.Name = "ButtonFrame"
    btnFrame.Size = UDim2.new(1, 0, 0, 44)
    btnFrame.BackgroundTransparency = 1
    btnFrame.Parent = frame

    local btnLayout = Instance.new("UIListLayout")
    btnLayout.FillDirection = Enum.FillDirection.Horizontal
    btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    btnLayout.Padding = UDim.new(0, 12)
    btnLayout.Parent = btnFrame

    self.skipBtn = UIComponents.CreateButton({
        text = UIComponents.L("tutorial.skip"),
        variant = "ghost",
        sizeVariant = "md",
        size = UDim2.new(0, 120, 0, 44),
        onClick = function()
            self:SkipTutorial()
        end,
        parent = btnFrame,
    })

    self.nextBtn = UIComponents.CreateButton({
        text = UIComponents.L("tutorial.next"),
        variant = "primary",
        sizeVariant = "md",
        size = UDim2.new(0, 120, 0, 44),
        onClick = function()
            self:NextStep()
        end,
        parent = btnFrame,
    })

    self.prevBtn = UIComponents.CreateButton({
        text = UIComponents.L("tutorial.prev"),
        variant = "outline",
        sizeVariant = "md",
        size = UDim2.new(0, 120, 0, 44),
        onClick = function()
            self:PrevStep()
        end,
        parent = btnFrame,
    })
    self.prevBtn.Visible = false
end

function Tutorial:StartTutorial(tutorialId: string, startStep: number?)
    -- Load tutorial data
    self.tutorialData = self:GetTutorialData(tutorialId)
    if not self.tutorialData then
        warn("Tutorial not found: " .. tutorialId)
        return
    end

    self.currentStep = startStep or 1
    self.isActive = true
    self.screenGui.Enabled = true

    -- Disable player controls during tutorial
    self:DisablePlayerControls()

    self:ShowStep(self.currentStep)
end

function Tutorial:GetTutorialData(tutorialId: string): { [string]: any }?
    local tutorials = {
        first_time = {
            name = "First Time Tutorial",
            steps = {
                {
                    id = "welcome",
                    title = UIComponents.L("tutorial.welcome.title"),
                    description = UIComponents.L("tutorial.welcome.desc"),
                    target = nil, -- No target, just center
                    hint = UIComponents.L("tutorial.welcome.hint"),
                    action = "continue",
                },
                {
                    id = "movement",
                    title = UIComponents.L("tutorial.movement.title"),
                    description = UIComponents.L("tutorial.movement.desc"),
                    target = "HUD", -- Special target
                    hint = UIComponents.L("tutorial.movement.hint"),
                    action = "move",
                },
                {
                    id = "pickup_food",
                    title = UIComponents.L("tutorial.pickup.title"),
                    description = UIComponents.L("tutorial.pickup.desc"),
                    target = "FoodSpawn",
                    hint = UIComponents.L("tutorial.pickup.hint"),
                    action = "interact",
                },
                {
                    id = "carry_stack",
                    title = UIComponents.L("tutorial.carry.title"),
                    description = UIComponents.L("tutorial.carry.desc"),
                    target = "HUD.FoodStackDisplay",
                    hint = UIComponents.L("tutorial.carry.hint"),
                    action = "continue",
                },
                {
                    id = "deliver",
                    title = UIComponents.L("tutorial.deliver.title"),
                    description = UIComponents.L("tutorial.deliver.desc"),
                    target = "DeliveryZone",
                    hint = UIComponents.L("tutorial.deliver.hint"),
                    action = "interact",
                },
                {
                    id = "restaurant",
                    title = UIComponents.L("tutorial.restaurant.title"),
                    description = UIComponents.L("tutorial.restaurant.desc"),
                    target = "MainMenu.RestaurantButton",
                    hint = UIComponents.L("tutorial.restaurant.hint"),
                    action = "click",
                },
                {
                    id = "pets",
                    title = UIComponents.L("tutorial.pets.title"),
                    description = UIComponents.L("tutorial.pets.desc"),
                    target = "MainMenu.PetsButton",
                    hint = UIComponents.L("tutorial.pets.hint"),
                    action = "click",
                },
                {
                    id = "complete",
                    title = UIComponents.L("tutorial.complete.title"),
                    description = UIComponents.L("tutorial.complete.desc"),
                    target = nil,
                    hint = UIComponents.L("tutorial.complete.hint"),
                    action = "finish",
                },
            },
        },
        restaurant_basics = {
            name = "Restaurant Basics",
            steps = {
                -- ... similar structure
            },
        },
        pet_system = {
            name = "Pet System",
            steps = {
                -- ... similar structure
            },
        },
        trading = {
            name = "Trading Tutorial",
            steps = {
                -- ... similar structure
            },
        },
    }

    return tutorials[tutorialId]
end

function Tutorial:ShowStep(stepIndex: number)
    if not self.tutorialData or stepIndex < 1 or stepIndex > #self.tutorialData.steps then
        self:CompleteTutorial()
        return
    end

    local step = self.tutorialData.steps[stepIndex]
    self.currentStep = stepIndex

    -- Update step frame
    self.stepCounter.Text = string.format("%d / %d", stepIndex, #self.tutorialData.steps)
    self.stepTitle.Text = step.title
    self.stepDescription.Text = step.description
    self.stepHint.Text = step.hint or ""

    -- Update buttons
    self.prevBtn.Visible = stepIndex > 1
    self.nextBtn.Text = stepIndex == #self.tutorialData.steps and UIComponents.L("tutorial.finish") or UIComponents.L("tutorial.next")

    -- Position step frame
    self:PositionStepFrame(step)

    -- Show/hide highlight
    if step.target then
        self:ShowHighlight(step.target)
    else
        self:HideHighlight()
    end

    -- Animate in
    self.stepFrame.Visible = true
    self.stepFrame.Size = UDim2.new(0, 0, 0, 0)
    TweenService:Create(self.stepFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 400, 0, 200)
    }):Play()

    if step.target then
        self.overlayFrame.Visible = true
        self.overlayFrame.BackgroundTransparency = 1
        TweenService:Create(self.overlayFrame, TweenInfo.new(0.3), { BackgroundTransparency = 0.7 }):Play()
    end
end

function Tutorial:PositionStepFrame(step: { [string]: any })
    local targetPos, targetSize
    if step.target then
        targetPos, targetSize = self:GetTargetPosition(step.target)
    end

    if targetPos and targetSize then
        -- Position near target
        local screenSize = self.screenGui.AbsoluteSize
        local frameWidth = 400
        local frameHeight = 200

        local x = targetPos.X + targetSize.X + 20
        local y = targetPos.Y + (targetSize.Y - frameHeight) / 2

        -- Clamp to screen
        x = math.clamp(x, 20, screenSize.X - frameWidth - 20)
        y = math.clamp(y, 20, screenSize.Y - frameHeight - 20)

        self.stepFrame.Position = UDim2.new(0, x, 0, y)
    else
        -- Center
        self.stepFrame.Position = UDim2.new(0.5, -200, 0.5, -100)
        self.stepFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    end
end

function Tutorial:GetTargetPosition(targetId: string): (Vector2?, Vector2?)
    -- Special targets
    if targetId == "HUD" then
        local hud = playerGui:FindFirstChild("HUD")
        if hud then
            local topBar = hud:FindFirstChild("TopBar")
            if topBar then
                return Vector2.new(topBar.AbsolutePosition.X, topBar.AbsolutePosition.Y), Vector2.new(topBar.AbsoluteSize.X, topBar.AbsoluteSize.Y)
            end
        end
    elseif targetId == "HUD.FoodStackDisplay" then
        local hud = playerGui:FindFirstChild("HUD")
        if hud then
            local stack = hud:FindFirstChild("FoodStackDisplay")
            if stack then
                return Vector2.new(stack.AbsolutePosition.X, stack.AbsolutePosition.Y), Vector2.new(stack.AbsoluteSize.X, stack.AbsoluteSize.Y)
            end
        end
    elseif targetId == "MainMenu.RestaurantButton" then
        local mm = playerGui:FindFirstChild("MainMenu")
        if mm then
            -- Find restaurant button
            for _, child in ipairs(mm:GetDescendants()) do
                if child:IsA("TextButton") and child.Text:find("Restaurant") then
                    return Vector2.new(child.AbsolutePosition.X, child.AbsolutePosition.Y), Vector2.new(child.AbsoluteSize.X, child.AbsoluteSize.Y)
                end
            end
        end
    elseif targetId == "MainMenu.PetsButton" then
        local mm = playerGui:FindFirstChild("MainMenu")
        if mm then
            for _, child in ipairs(mm:GetDescendants()) do
                if child:IsA("TextButton") and child.Text:find("Pet") then
                    return Vector2.new(child.AbsolutePosition.X, child.AbsolutePosition.Y), Vector2.new(child.AbsoluteSize.X, child.AbsoluteSize.Y)
                end
            end
        end
    elseif targetId == "FoodSpawn" then
        -- Find food spawn in workspace
        local spawn = workspace:FindFirstChild("FoodSpawn", true)
        if spawn then
            local pos, onScreen = workspace.CurrentCamera:WorldToViewportPoint(spawn.Position)
            if onScreen then
                return Vector2.new(pos.X, pos.Y), Vector2.new(50, 50)
            end
        end
    elseif targetId == "DeliveryZone" then
        local zone = workspace:FindFirstChild("DeliveryZone", true)
        if zone then
            local pos, onScreen = workspace.CurrentCamera:WorldToViewportPoint(zone.Position)
            if onScreen then
                return Vector2.new(pos.X, pos.Y), Vector2.new(100, 100)
            end
        end
    end

    -- Try to find by name in PlayerGui
    local gui = playerGui:FindFirstChild(targetId, true)
    if gui then
        return Vector2.new(gui.AbsolutePosition.X, gui.AbsolutePosition.Y), Vector2.new(gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
    end

    return nil
end

function Tutorial:ShowHighlight(targetId: string)
    local targetPos, targetSize = self:GetTargetPosition(targetId)
    if not targetPos or not targetSize then
        self:HideHighlight()
        return
    end

    -- Create cutout using 4 frames around the target
    local padding = 8
    local screenSize = self.screenGui.AbsoluteSize

    -- Clear existing
    for _, child in ipairs(self.highlightFrame:GetChildren()) do
        child:Destroy()
    end

    -- Top
    local top = Instance.new("Frame")
    top.Size = UDim2.new(1, 0, 0, targetPos.Y - padding)
    top.Position = UDim2.new(0, 0, 0, 0)
    top.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    top.BackgroundTransparency = 0.7
    top.BorderSizePixel = 0
    top.ZIndex = 50
    top.Parent = self.highlightFrame

    -- Bottom
    local bottom = Instance.new("Frame")
    bottom.Size = UDim2.new(1, 0, 0, screenSize.Y - (targetPos.Y + targetSize.Y + padding))
    bottom.Position = UDim2.new(0, 0, 0, targetPos.Y + targetSize.Y + padding)
    bottom.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bottom.BackgroundTransparency = 0.7
    bottom.BorderSizePixel = 0
    bottom.ZIndex = 50
    bottom.Parent = self.highlightFrame

    -- Left
    local left = Instance.new("Frame")
    left.Size = UDim2.new(0, targetPos.X - padding, 0, targetSize.Y + padding * 2)
    left.Position = UDim2.new(0, 0, 0, targetPos.Y - padding)
    left.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    left.BackgroundTransparency = 0.7
    left.BorderSizePixel = 0
    left.ZIndex = 50
    left.Parent = self.highlightFrame

    -- Right
    local right = Instance.new("Frame")
    right.Size = UDim2.new(0, screenSize.X - (targetPos.X + targetSize.X + padding), 0, targetSize.Y + padding * 2)
    right.Position = UDim2.new(0, targetPos.X + targetSize.X + padding, 0, targetPos.Y - padding)
    right.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    right.BackgroundTransparency = 0.7
    right.BorderSizePixel = 0
    right.ZIndex = 50
    right.Parent = self.highlightFrame

    -- Highlight border around target
    local border = Instance.new("Frame")
    border.Name = "TargetBorder"
    border.Size = UDim2.new(0, targetSize.X + padding * 2, 0, targetSize.Y + padding * 2)
    border.Position = UDim2.new(0, targetPos.X - padding, 0, targetPos.Y - padding)
    border.BackgroundTransparency = 1
    border.BorderSizePixel = 0
    border.ZIndex = 51
    border.Parent = self.highlightFrame

    UIComponents.applyStroke(border, UIComponents.GetColors().primary, 3)
    UIComponents.applyCorner(border, "md")

    -- Pulse animation
    TweenService:Create(border, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
        Size = UDim2.new(0, targetSize.X + padding * 4, 0, targetSize.Y + padding * 4),
        Position = UDim2.new(0, targetPos.X - padding * 2, 0, targetPos.Y - padding * 2),
    }):Play()

    self.highlightFrame.Visible = true
end

function Tutorial:HideHighlight()
    self.highlightFrame.Visible = false
    for _, child in ipairs(self.highlightFrame:GetChildren()) do
        child:Destroy()
    end
    self.overlayFrame.Visible = false
end

function Tutorial:NextStep()
    if not self.tutorialData then return end

    if self.currentStep >= #self.tutorialData.steps then
        self:CompleteTutorial()
    else
        self:ShowStep(self.currentStep + 1)
    end
end

function Tutorial:PrevStep()
    if self.currentStep > 1 then
        self:ShowStep(self.currentStep - 1)
    end
end

function Tutorial:SkipTutorial()
    local modal = UIComponents.CreateModal({
        title = UIComponents.L("tutorial.skip_title"),
        size = UDim2.new(0, 400, 0, 180),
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

    local text = Instance.new("TextLabel")
    text.Text = UIComponents.L("tutorial.skip_confirm")
    text.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    text.TextSize = 16
    text.TextColor3 = UIComponents.GetColors().textSecondary
    text.TextWrapped = true
    text.TextXAlignment = Enum.TextXAlignment.Center
    text.BackgroundTransparency = 1
    text.Size = UDim2.new(1, 0, 0, 60)
    text.Parent = content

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
        text = UIComponents.L("tutorial.continue"),
        variant = "outline",
        sizeVariant = "md",
        size = UDim2.new(0, 140, 0, 50),
        onClick = function() modal.close() end,
        parent = btnFrame,
    })

    UIComponents.CreateButton({
        text = UIComponents.L("tutorial.skip"),
        variant = "danger",
        sizeVariant = "md",
        size = UDim2.new(0, 140, 0, 50),
        onClick = function()
            modal.close()
            self:CompleteTutorial(true)
        end,
        parent = btnFrame,
    })

    modal.frame.Parent = playerGui
end

function Tutorial:CompleteTutorial(skipped: boolean?)
    self.isActive = false
    self.screenGui.Enabled = false

    self:HideHighlight()
    self.stepFrame.Visible = false

    self:EnablePlayerControls()

    RemoteGateway.FireServer("TutorialCompleted", {
        tutorialId = self.tutorialData and self.tutorialData.name,
        skipped = skipped or false,
        completedStep = self.currentStep,
    })

    UIComponents.ShowToast({
        message = skipped and UIComponents.L("tutorial.skipped") or UIComponents.L("tutorial.completed"),
        type = "success",
        duration = 3,
    })

    self.tutorialData = nil
    self.currentStep = 0
end

function Tutorial:DisablePlayerControls()
    -- Disable movement
    player.DevEnableMouseLock = false
    player.DevComputerMovementMode = Enum.DevComputerMovementMode.Scriptable
    player.DevTouchMovementMode = Enum.DevTouchMovementMode.Scriptable

    -- Disable jumping
    local humanoid = player.Character and player.Character:FindFirstChild("Humanoid")
    if humanoid then
        humanoid.JumpPower = 0
        humanoid.WalkSpeed = 0
    end
end

function Tutorial:EnablePlayerControls()
    player.DevComputerMovementMode = Enum.DevComputerMovementMode.UserChoice
    player.DevTouchMovementMode = Enum.DevTouchMovementMode.UserChoice

    local humanoid = player.Character and player.Character:FindFirstChild("Humanoid")
    if humanoid then
        humanoid.JumpPower = 50
        humanoid.WalkSpeed = 16
    end
end

function Tutorial:Show()
    -- Tutorial is started via events
end

function Tutorial:Hide()
    if self.isActive then
        self:CompleteTutorial(true)
    end
end

function Tutorial:Destroy()
    self:EnablePlayerControls()
    if self.screenGui then
        self.screenGui:Destroy()
    end
end

return Tutorial