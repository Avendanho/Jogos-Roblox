--!strict
-- UIComponents: Reusable UI building blocks for DON'T DROP THE FOOD!

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.shared.Config.Config)
local UIConfig = Config.GetUIConfig()
local LocalizationConfig = Config.GetLocalizationConfig()

local UIComponents = {}

-- =============================================================================
-- THEME MANAGEMENT
-- =============================================================================

local currentTheme: "light" | "dark" = "dark"
local locale: "pt-BR" | "en" = "pt-BR"

function UIComponents.SetTheme(theme: "light" | "dark")
    currentTheme = theme
end

function UIComponents.GetTheme(): "light" | "dark"
    return currentTheme
end

function UIComponents.SetLocale(l: "pt-BR" | "en")
    locale = l
end

function UIComponents.GetLocale(): "pt-BR" | "en"
    return locale
end

function UIComponents.GetColors()
    return UIConfig.GetTheme(currentTheme == "dark")
end

function UIComponents.L(key: string, params: { [string]: any }?): string
    return LocalizationConfig.GetString(key, locale, params)
end

-- =============================================================================
-- UTILITY FUNCTIONS
-- =============================================================================

local function applyCorner(instance: GuiObject, radiusKey: string?)
    local corner = Instance.new("UICorner")
    local radius = UIConfig.BorderRadius[radiusKey or "md"] or UIConfig.BorderRadius.md or 8
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = instance
    return corner
end

local function applyStroke(instance: GuiObject, color: Color3, thickness: number?, transparency: number?)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = thickness or 1
    stroke.Transparency = transparency or 0
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = instance
    return stroke
end

local function applyPadding(instance: GuiObject, paddingKey: string?)
    local padding = Instance.new("UIPadding")
    local p = UIConfig.GetSpacing(paddingKey or "md")
    padding.PaddingTop = UDim.new(0, p)
    padding.PaddingBottom = UDim.new(0, p)
    padding.PaddingLeft = UDim.new(0, p)
    padding.PaddingRight = UDim.new(0, p)
    padding.Parent = instance
    return padding
end

UIComponents.applyCorner = applyCorner
UIComponents.applyStroke = applyStroke
UIComponents.applyPadding = applyPadding

function UIComponents.FormatNumber(num: number?): string
    local n = tonumber(num) or 0
    local abs = math.abs(n)
    local sign = if n < 0 then "-" else ""
    if abs >= 1e12 then
        return string.format("%s%.2fT", sign, abs / 1e12)
    elseif abs >= 1e9 then
        return string.format("%s%.2fB", sign, abs / 1e9)
    elseif abs >= 1e6 then
        return string.format("%s%.2fM", sign, abs / 1e6)
    elseif abs >= 1e3 then
        return string.format("%s%.1fK", sign, abs / 1e3)
    end
    return tostring(math.floor(n + 0.5))
end

local function tween(instance: Instance, properties: { [string]: any }, duration: number?, easingStyle: Enum.EasingStyle?, easingDirection: Enum.EasingDirection?)
    local tweenInfo = TweenInfo.new(
        duration or UIConfig.Animation.normal,
        easingStyle or UIConfig.Animation.easing.standard,
        easingDirection or UIConfig.Animation.easingDirection.out
    )
    local t = TweenService:Create(instance, tweenInfo, properties)
    t:Play()
    return t
end

-- =============================================================================
-- BUTTON COMPONENT
-- =============================================================================

export type ButtonProps = {
    text: string,
    size: UDim2?,
    position: UDim2?,
    anchorPoint: Vector2?,
    variant: "primary" | "secondary" | "outline" | "ghost" | "danger" | "success"?,
    sizeVariant: "sm" | "md" | "lg" | "xl"?, -- "sm" | "md" | "lg" | "xl"
    onClick: (() -> ())?,
    disabled: boolean?,
    icon: string?, -- Asset ID
    iconPosition: "left" | "right"?,
    layoutOrder: number?,
    zIndex: number?,
    parent: Instance?,
}

function UIComponents.CreateButton(props: ButtonProps): TextButton
    local colors = UIComponents.GetColors()
    local variant = props.variant or "primary"
    local sizeVariant = props.sizeVariant or "md"

    local button = Instance.new("TextButton")
    button.Name = "Button"
    button.Text = props.text
    button.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
    button.TextSize = UIConfig.FontScale.labelMedium.size
    button.AutoButtonColor = false
    button.ClipsDescendants = true
    button.ZIndex = props.zIndex or UIConfig.ZIndex.base

    -- Size
    local heights = { sm = 32, md = 40, lg = 48, xl = 56 }
    local paddings = { sm = 12, md = 16, lg = 24, xl = 32 }
    button.Size = props.size or UDim2.new(0, 0, 0, heights[sizeVariant])
    button.Position = props.position or UDim2.new(0, 0, 0, 0)
    button.AnchorPoint = props.anchorPoint or Vector2.new(0, 0)
    button.LayoutOrder = props.layoutOrder or 0

    applyCorner(button, "md")

    -- Variant styling
    local bgColor, textColor, strokeColor, hoverMult, pressMult

    if variant == "primary" then
        bgColor = colors.primary
        textColor = colors.primaryText
        strokeColor = colors.primaryDark
        hoverMult = 0.9
        pressMult = 0.8
    elseif variant == "secondary" then
        bgColor = colors.secondary
        textColor = colors.secondaryText
        strokeColor = colors.secondaryDark
        hoverMult = 0.9
        pressMult = 0.8
    elseif variant == "outline" then
        bgColor = colors.backgroundCard
        textColor = colors.primary
        strokeColor = colors.primary
        hoverMult = 0.95
        pressMult = 0.9
    elseif variant == "ghost" then
        bgColor = Color3.new(1,1,1)
        bgColor = Color3.fromRGB(255,255,255)
        button.BackgroundTransparency = 1
        textColor = colors.primary
        strokeColor = colors.primary
        hoverMult = 0.9
        pressMult = 0.85
    elseif variant == "danger" then
        bgColor = colors.error
        textColor = colors.textInverse
        strokeColor = colors.errorDark
        hoverMult = 0.9
        pressMult = 0.8
    elseif variant == "success" then
        bgColor = colors.success
        textColor = colors.textInverse
        strokeColor = colors.successDark
        hoverMult = 0.9
        pressMult = 0.8
    else
        bgColor = colors.primary
        textColor = colors.primaryText
        strokeColor = colors.primaryDark
        hoverMult = 0.9
        pressMult = 0.8
    end

    button.BackgroundColor3 = bgColor
    button.TextColor3 = textColor
    applyStroke(button, strokeColor, variant == "outline" and 2 or 1)

    -- Padding
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, paddings[sizeVariant])
    padding.PaddingRight = UDim.new(0, paddings[sizeVariant])
    padding.Parent = button

    -- Icon support (supports both rbxassetid:// Images AND crisp text/emoji glyphs!)
    if props.icon then
        local isAsset = string.sub(props.icon, 1, 3) == "rbx" or string.sub(props.icon, 1, 4) == "http"
        if isAsset then
            local img = Instance.new("ImageLabel")
            img.Name = "Icon"
            img.Image = props.icon
            img.Size = UDim2.new(0, UIConfig.IconSize.md, 0, UIConfig.IconSize.md)
            img.Position = UDim2.new(0, 0, 0.5, -UIConfig.IconSize.md/2)
            img.BackgroundTransparency = 1
            img.ImageColor3 = textColor
            img.ZIndex = button.ZIndex + 1
            img.Parent = button
        else
            local glyph = Instance.new("TextLabel")
            glyph.Name = "Icon"
            glyph.Text = props.icon
            glyph.Font = Enum.Font.FredokaOne
            glyph.TextSize = 18
            glyph.TextColor3 = textColor
            glyph.Size = UDim2.new(0, UIConfig.IconSize.md, 0, UIConfig.IconSize.md)
            glyph.Position = UDim2.new(0, 0, 0.5, -UIConfig.IconSize.md/2)
            glyph.BackgroundTransparency = 1
            glyph.ZIndex = button.ZIndex + 1
            glyph.Parent = button
        end

        button.TextXAlignment = props.iconPosition == "right" and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
        padding.PaddingLeft = props.iconPosition == "left" and UDim.new(0, paddings[sizeVariant] + UIConfig.IconSize.md + 8) or UDim.new(0, paddings[sizeVariant])
        padding.PaddingRight = props.iconPosition == "right" and UDim.new(0, paddings[sizeVariant] + UIConfig.IconSize.md + 8) or UDim.new(0, paddings[sizeVariant])
    end

    -- Hover/Press states
    local originalBg = bgColor
    local originalText = textColor

    button.MouseEnter:Connect(function()
        if props.disabled then return end
        tween(button, { BackgroundColor3 = Color3.new(originalBg.R * hoverMult, originalBg.G * hoverMult, originalBg.B * hoverMult) }, UIConfig.Animation.fast)
    end)

    button.MouseLeave:Connect(function()
        if props.disabled then return end
        tween(button, { BackgroundColor3 = originalBg }, UIConfig.Animation.fast)
    end)

    button.MouseButton1Down:Connect(function()
        if props.disabled then return end
        tween(button, { BackgroundColor3 = Color3.new(originalBg.R * pressMult, originalBg.G * pressMult, originalBg.B * pressMult) }, UIConfig.Animation.fast)
    end)

    button.MouseButton1Up:Connect(function()
        if props.disabled then return end
        tween(button, { BackgroundColor3 = Color3.new(originalBg.R * hoverMult, originalBg.G * hoverMult, originalBg.B * hoverMult) }, UIConfig.Animation.fast)
    end)

    button.MouseButton1Click:Connect(function()
        if props.disabled then return end
        if props.onClick then props.onClick() end
    end)

    -- Disabled state
    if props.disabled then
        button.BackgroundTransparency = 0.5
        button.TextTransparency = 0.5
        button.Active = false
        button.AutoButtonColor = false
    end

    if props.parent then button.Parent = props.parent end
    return button
end

-- =============================================================================
-- INPUT FIELD COMPONENT
-- =============================================================================

export type InputProps = {
    placeholder: string,
    size: UDim2?,
    position: UDim2?,
    anchorPoint: Vector2?,
    onChanged: ((text: string) -> ())?,
    onFocusLost: ((text: string, enterPressed: boolean) -> ())?,
    text: string?,
    disabled: boolean?,
    clearOnFocus: boolean?,
    maxLength: number?,
    layoutOrder: number?,
    parent: Instance?,
}

function UIComponents.CreateInput(props: InputProps): TextBox
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "InputField"
    frame.Size = props.size or UDim2.new(1, 0, 0, UIConfig.Input.height)
    frame.Position = props.position or UDim2.new(0, 0, 0, 0)
    frame.AnchorPoint = props.anchorPoint or Vector2.new(0, 0)
    frame.BackgroundColor3 = colors.backgroundCard
    frame.LayoutOrder = props.layoutOrder or 0
    applyCorner(frame, "md")
    applyStroke(frame, colors.borderMedium)

    local input = Instance.new("TextBox")
    input.Name = "Input"
    input.Text = props.text or ""
    input.PlaceholderText = props.placeholder
    input.PlaceholderColor3 = colors.textTertiary
    input.TextColor3 = colors.textPrimary
    input.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    input.TextSize = UIConfig.FontScale.bodyMedium.size
    input.TextXAlignment = Enum.TextXAlignment.Left
    input.ClearTextOnFocus = props.clearOnFocus ~= false
    input.BackgroundTransparency = 1
    input.Size = UDim2.new(1, -24, 1, 0)
    input.Position = UDim2.new(0, 12, 0, 0)
    input.ZIndex = UIConfig.ZIndex.base
    if props.maxLength then input.MaxLength = props.maxLength end

    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 12)
    padding.PaddingRight = UDim.new(0, 12)
    padding.Parent = frame

    input.Focused:Connect(function()
        tween(frame, { BackgroundColor3 = colors.backgroundTertiary }, UIConfig.Animation.fast)
        tween(frame, { BorderColor3 = colors.borderFocus }, UIConfig.Animation.fast)
    end)

    input.FocusLost:Connect(function(enterPressed)
        tween(frame, { BackgroundColor3 = colors.backgroundCard }, UIConfig.Animation.normal)
        tween(frame, { BorderColor3 = colors.borderMedium }, UIConfig.Animation.normal)
        if props.onFocusLost then props.onFocusLost(input.Text, enterPressed) end
    end)

    input:GetPropertyChangedSignal("Text"):Connect(function()
        if props.onChanged then props.onChanged(input.Text) end
    end)

    if props.disabled then
        input.TextTransparency = 0.5
        input.PlaceholderTransparency = 0.5
        input.Editable = false
        frame.BackgroundTransparency = 0.5
    end

    input.Parent = frame

    if props.parent then frame.Parent = props.parent end
    return frame
end

-- =============================================================================
-- CARD COMPONENT
-- =============================================================================

export type CardProps = {
    title: string?,
    subtitle: string?,
    children: { Instance }?,
    size: UDim2?,
    position: UDim2?,
    elevation: "none" | "xs" | "sm" | "md" | "lg" | "xl"?,
    onClick: (() -> ())?,
    layoutOrder: number?,
    parent: Instance?,
}

function UIComponents.CreateCard(props: CardProps): Frame
    local colors = UIComponents.GetColors()
    local elevation = props.elevation or "sm"

    local card = Instance.new("Frame")
    card.Name = "Card"
    card.Size = props.size or UDim2.new(1, 0, 0, 200)
    card.Position = props.position or UDim2.new(0, 0, 0, 0)
    card.BackgroundColor3 = colors.backgroundCard
    card.LayoutOrder = props.layoutOrder or 0
    applyCorner(card, "lg")

    -- Shadow via ImageLabel (Roblox doesn't have native box-shadow)
    if elevation ~= "none" then
        local shadow = Instance.new("ImageLabel")
        shadow.Name = "Shadow"
        shadow.Image = "rbxassetid://1316045217" -- Soft shadow
        shadow.ImageColor3 = colors.neutral950
        shadow.ImageTransparency = UIConfig.Shadows[elevation].transparency
        shadow.Size = UDim2.new(1, 20, 1, 20)
        shadow.Position = UDim2.new(0, -10, 0, -10)
        shadow.BackgroundTransparency = 1
        shadow.ZIndex = card.ZIndex - 1
        shadow.ScaleType = Enum.ScaleType.Slice
        shadow.SliceCenter = Rect.new(10, 10, 118, 118)
        shadow.Parent = card
    end

    applyStroke(card, colors.borderLight, 1, 0.5)

    -- Content container
    local content = Instance.new("Frame")
    content.Name = "Content"
    content.Size = UDim2.new(1, 0, 1, 0)
    content.BackgroundTransparency = 1
    content.Parent = card

    applyPadding(content, "md")

    -- Layout
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, UIConfig.Spacing.sm)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = content

    -- Title
    if props.title then
        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.Text = props.title
        title.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        title.TextSize = UIConfig.FontScale.titleMedium.size
        title.TextColor3 = colors.textPrimary
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.BackgroundTransparency = 1
        title.Size = UDim2.new(1, 0, 0, 24)
        title.LayoutOrder = 1
        title.Parent = content
    end

    -- Subtitle
    if props.subtitle then
        local subtitle = Instance.new("TextLabel")
        subtitle.Name = "Subtitle"
        subtitle.Text = props.subtitle
        subtitle.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        subtitle.TextSize = UIConfig.FontScale.bodySmall.size
        subtitle.TextColor3 = colors.textSecondary
        subtitle.TextXAlignment = Enum.TextXAlignment.Left
        subtitle.BackgroundTransparency = 1
        subtitle.Size = UDim2.new(1, 0, 0, 18)
        subtitle.LayoutOrder = 2
        subtitle.Parent = content
    end

    -- Children
    if props.children then
        for i, child in ipairs(props.children) do
            child.LayoutOrder = 10 + i
            child.Parent = content
        end
    end

    -- Click handler
    if props.onClick then
        local clickDetector = Instance.new("TextButton")
        clickDetector.Name = "ClickArea"
        clickDetector.Size = UDim2.new(1, 0, 1, 0)
        clickDetector.BackgroundTransparency = 1
        clickDetector.Text = ""
        clickDetector.ZIndex = card.ZIndex + 10
        clickDetector.MouseButton1Click:Connect(props.onClick)
        clickDetector.Parent = card

        -- Hover effect
        clickDetector.MouseEnter:Connect(function()
            tween(card, { BackgroundColor3 = colors.backgroundTertiary }, UIConfig.Animation.fast)
        end)
        clickDetector.MouseLeave:Connect(function()
            tween(card, { BackgroundColor3 = colors.backgroundCard }, UIConfig.Animation.fast)
        end)
    end

    if props.parent then card.Parent = props.parent end
    return card
end

-- =============================================================================
-- MODAL COMPONENT
-- =============================================================================

export type ModalProps = {
    title: string,
    content: Instance?, -- Pre-built content
    size: UDim2?,
    onClose: (() -> ())?,
    showCloseButton: boolean?,
    closeOnBackdrop: boolean?,
    parent: Instance?,
}

function UIComponents.CreateModal(props: ModalProps): { frame: Frame, close: () -> () }
    local colors = UIComponents.GetColors()

    -- ScreenGui for modal layer
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "Modal"
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = UIConfig.ZIndex.modal
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true

    -- Backdrop
    local backdrop = Instance.new("TextButton")
    backdrop.Name = "Backdrop"
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = colors.neutral950
    backdrop.BackgroundTransparency = UIConfig.Modal.backdropOpacity
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = UIConfig.ZIndex.modal
    backdrop.Parent = screenGui

    -- Modal frame
    local modalFrame = Instance.new("Frame")
    modalFrame.Name = "ModalFrame"
    modalFrame.Size = props.size or UDim2.new(0, UIConfig.Modal.maxWidth, 0, 0)
    modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    modalFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    modalFrame.BackgroundColor3 = colors.backgroundCard
    modalFrame.ClipsDescendants = true
    modalFrame.ZIndex = UIConfig.ZIndex.modal + 1
    applyCorner(modalFrame, "xl")

    -- Shadow
    local shadow = Instance.new("ImageLabel")
    shadow.Name = "Shadow"
    shadow.Image = "rbxassetid://1316045217"
    shadow.ImageColor3 = colors.neutral950
    shadow.ImageTransparency = UIConfig.Shadows.xl.transparency
    shadow.Size = UDim2.new(1, 40, 1, 40)
    shadow.Position = UDim2.new(0, -20, 0, -20)
    shadow.BackgroundTransparency = 1
    shadow.ZIndex = modalFrame.ZIndex - 1
    shadow.ScaleType = Enum.ScaleType.Slice
    shadow.SliceCenter = Rect.new(10, 10, 118, 118)
    shadow.Parent = modalFrame

    -- Header
    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 56)
    header.BackgroundTransparency = 1
    header.ZIndex = modalFrame.ZIndex + 1
    header.Parent = modalFrame

    applyPadding(header, "md")

    local headerLayout = Instance.new("UIListLayout")
    headerLayout.FillDirection = Enum.FillDirection.Horizontal
    headerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    headerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    headerLayout.Padding = UDim.new(0, UIConfig.Spacing.sm)
    headerLayout.Parent = header

    -- Title
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "Title"
    titleLabel.Text = props.title
    titleLabel.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    titleLabel.TextSize = UIConfig.FontScale.titleLarge.size
    titleLabel.TextColor3 = colors.textPrimary
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.BackgroundTransparency = 1
    titleLabel.Size = UDim2.new(1, -60, 1, 0)
    titleLabel.Parent = header

    local function close()
        tween(backdrop, { BackgroundTransparency = 1 }, UIConfig.Animation.normal)
        tween(modalFrame, { Size = UDim2.new(0, UIConfig.Modal.maxWidth, 0, 0), Position = UDim2.new(0.5, 0, 0.5, -50) }, UIConfig.Animation.normal, UIConfig.Animation.easing.accelerate)
        task.wait(UIConfig.Animation.normal)
        screenGui:Destroy()
        if props.onClose then props.onClose() end
    end

    -- Close button
    if props.showCloseButton ~= false then
        local closeBtn = Instance.new("TextButton")
        closeBtn.Name = "CloseButton"
        closeBtn.Text = "✕"
        closeBtn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        closeBtn.TextSize = UIConfig.FontScale.labelLarge.size
        closeBtn.TextColor3 = colors.textSecondary
        closeBtn.BackgroundTransparency = 1
        closeBtn.Size = UDim2.new(0, 32, 0, 32)
        closeBtn.ZIndex = header.ZIndex + 1
        closeBtn.Parent = header

        closeBtn.MouseEnter:Connect(function()
            tween(closeBtn, { TextColor3 = colors.error }, UIConfig.Animation.fast)
        end)
        closeBtn.MouseLeave:Connect(function()
            tween(closeBtn, { TextColor3 = colors.textSecondary }, UIConfig.Animation.fast)
        end)

        closeBtn.MouseButton1Click:Connect(close)
    end

    if props.closeOnBackdrop ~= false then
        backdrop.MouseButton1Click:Connect(close)
    end

    -- Content container
    local contentFrame = Instance.new("Frame")
    contentFrame.Name = "Content"
    contentFrame.Size = UDim2.new(1, 0, 1, -56)
    contentFrame.Position = UDim2.new(0, 0, 0, 56)
    contentFrame.BackgroundTransparency = 1
    contentFrame.ClipsDescendants = true
    contentFrame.ZIndex = modalFrame.ZIndex + 1
    contentFrame.Parent = modalFrame

    applyPadding(contentFrame, "lg")

    if props.content then
        props.content.Parent = contentFrame
    end

    modalFrame.Parent = screenGui
    backdrop.Parent = screenGui

    -- Animate in
    modalFrame.Size = UDim2.new(0, UIConfig.Modal.maxWidth, 0, 0)
    modalFrame.Position = UDim2.new(0.5, 0, 0.5, -50)
    backdrop.BackgroundTransparency = 1

    tween(backdrop, { BackgroundTransparency = UIConfig.Modal.backdropOpacity }, UIConfig.Animation.normal)
    tween(modalFrame, { Size = props.size or UDim2.new(0, UIConfig.Modal.maxWidth, 0, 300), Position = UDim2.new(0.5, 0, 0.5, 0) }, UIConfig.Animation.normal, UIConfig.Animation.easing.decelerate)

    if props.parent then screenGui.Parent = props.parent end

    return { frame = screenGui, close = close }
end

-- =============================================================================
-- TOAST/NOTIFICATION COMPONENT
-- =============================================================================

export type ToastProps = {
    message: string,
    type: "info" | "success" | "warning" | "error"?,
    duration: number?,
    action: { text: string, callback: () -> () }?,
    parent: Instance?,
}

local toastContainer: Frame? = nil
local activeToasts: { Frame } = {}

function UIComponents.GetToastContainer(parent: Instance): Frame
    if toastContainer and toastContainer.Parent then return toastContainer end

    -- Clean up any legacy duplicate ToastContainer ScreenGuis
    for _, child in ipairs(parent:GetChildren()) do
        if child:IsA("ScreenGui") and (child.Name == "ToastContainer" or child.Name == "ToastOverlay") then
            child:Destroy()
        end
    end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "ToastOverlay"
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 100
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = false
    screenGui.Parent = parent

    -- Compact top-center toast stack right below the Portal Status Pill (NEVER blocks screen!)
    local container = Instance.new("Frame")
    container.Name = "Container"
    container.AnchorPoint = Vector2.new(0.5, 0)
    container.Position = UDim2.new(0.5, 0, 0, 62)
    container.Size = UDim2.new(0, 440, 0, 180)
    container.BackgroundTransparency = 1
    container.ClipsDescendants = false
    container.Parent = screenGui

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = container

    toastContainer = container
    return container
end

function UIComponents.ShowToast(props: ToastProps)
    local container = UIComponents.GetToastContainer(props.parent or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))

    -- Cap at 3 simultaneous compact toast pills
    while #activeToasts >= 3 do
        local oldest = table.remove(activeToasts, 1)
        if oldest and oldest.Parent then
            oldest:Destroy()
        end
    end

    local toastType = props.type or "info"
    local strokeColors = {
        info = Color3.fromRGB(56, 189, 248),
        success = Color3.fromRGB(34, 197, 94),
        warning = Color3.fromRGB(245, 158, 11),
        error = Color3.fromRGB(239, 68, 68),
    }
    local badgeGlyphs = {
        info = "i",
        success = "✓",
        warning = "!",
        error = "✕",
    }
    local accentCol = strokeColors[toastType] or strokeColors.info

    -- Fixed compact height (42px) + AutomaticSize.X -> IMPOSSIBLE to stretch vertically!
    local toast = Instance.new("Frame")
    toast.Name = "ToastPill"
    toast.Size = UDim2.new(0, 0, 0, 42)
    toast.AutomaticSize = Enum.AutomaticSize.X
    toast.BackgroundColor3 = Color3.fromRGB(32, 24, 52)
    toast.BackgroundTransparency = 0.06
    toast.BorderSizePixel = 0
    toast.LayoutOrder = -math.floor(os.clock() * 100)

    local sizeConstraint = Instance.new("UISizeConstraint")
    sizeConstraint.MinSize = Vector2.new(170, 42)
    sizeConstraint.MaxSize = Vector2.new(430, 46)
    sizeConstraint.Parent = toast

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = toast

    local stroke = Instance.new("UIStroke")
    stroke.Color = accentCol
    stroke.Thickness = 3
    stroke.Parent = toast

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 16)
    pad.Parent = toast

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 8)
    layout.Parent = toast

    -- Crisp circular colored badge
    local badge = Instance.new("TextLabel")
    badge.Name = "Badge"
    badge.Size = UDim2.new(0, 26, 0, 26)
    badge.BackgroundColor3 = accentCol
    badge.BorderSizePixel = 0
    badge.Font = Enum.Font.FredokaOne
    badge.Text = badgeGlyphs[toastType] or "i"
    badge.TextSize = 16
    badge.TextColor3 = Color3.new(1, 1, 1)
    badge.Parent = toast
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(1, 0)
    bc.Parent = badge

    local message = Instance.new("TextLabel")
    message.Name = "Message"
    message.Text = tostring(props.message or "")
    message.Font = Enum.Font.FredokaOne
    message.TextSize = 15
    message.TextColor3 = Color3.new(1, 1, 1)
    message.TextStrokeColor3 = Color3.fromRGB(16, 12, 28)
    message.TextStrokeTransparency = 0.2
    message.TextXAlignment = Enum.TextXAlignment.Left
    message.TextWrapped = false
    message.TextTruncate = Enum.TextTruncate.AtEnd
    message.BackgroundTransparency = 1
    message.Size = UDim2.new(0, 0, 0, 28)
    message.AutomaticSize = Enum.AutomaticSize.X
    message.Parent = toast

    -- Pop-in animation using UIScale (ZERO Size-0 collapse bug!)
    local uiScale = Instance.new("UIScale")
    uiScale.Scale = 0.65
    uiScale.Parent = toast

    toast.Parent = container
    table.insert(activeToasts, toast)

    TweenService:Create(uiScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()

    local duration = math.min(props.duration or 3.0, 5.0)
    task.delay(duration, function()
        for i, t in ipairs(activeToasts) do
            if t == toast then
                table.remove(activeToasts, i)
                break
            end
        end
        if toast.Parent then
            TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.72 }):Play()
            TweenService:Create(toast, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.18), { Transparency = 1 }):Play()
            TweenService:Create(message, TweenInfo.new(0.18), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
            TweenService:Create(badge, TweenInfo.new(0.18), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
            task.wait(0.2)
            if toast.Parent then toast:Destroy() end
        end
    end)
end

-- =============================================================================
-- LOADING SPINNER
-- =============================================================================

function UIComponents.CreateSpinner(size: number?, color: Color3?): Frame
    local colors = UIComponents.GetColors()
    local spinnerSize = size or 40

    local frame = Instance.new("Frame")
    frame.Name = "Spinner"
    frame.Size = UDim2.new(0, spinnerSize, 0, spinnerSize)
    frame.BackgroundTransparency = 1

    local spinner = Instance.new("ImageLabel")
    spinner.Name = "SpinnerImage"
    spinner.Image = "rbxassetid://3926305904" -- Circular loading
    spinner.ImageColor3 = color or colors.primary
    spinner.Size = UDim2.new(1, 0, 1, 0)
    spinner.BackgroundTransparency = 1
    spinner.Parent = frame

    -- Rotation animation
    local runConnection
    runConnection = RunService.Heartbeat:Connect(function()
        if not frame.Parent then
            runConnection:Disconnect()
            return
        end
        spinner.Rotation = (spinner.Rotation + 180 * RunService.Heartbeat:Wait()) % 360
    end)

    frame.Destroying:Connect(function()
        if runConnection then runConnection:Disconnect() end
    end)

    return frame
end

-- =============================================================================
-- PROGRESS BAR
-- =============================================================================

export type ProgressBarProps = {
    value: number?, -- 0-1
    size: UDim2?,
    color: Color3?,
    backgroundColor: Color3?,
    showText: boolean?,
    format: ((value: number) -> string)?,
    parent: Instance?,
}

function UIComponents.CreateProgressBar(props: ProgressBarProps): Frame
    local colors = UIComponents.GetColors()
    local val = tonumber(props.value or (props :: any).progress) or 0

    local frame = Instance.new("Frame")
    frame.Name = "ProgressBar"
    frame.Size = props.size or UDim2.new(1, 0, 0, 8)
    frame.BackgroundColor3 = props.backgroundColor or colors.neutral200
    frame.BorderSizePixel = 0
    applyCorner(frame, "full")

    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.new(math.clamp(val, 0, 1), 0, 1, 0)
    fill.BackgroundColor3 = props.color or colors.primary
    fill.BorderSizePixel = 0
    fill.Parent = frame
    applyCorner(fill, "full")

    if props.showText then
        local text = Instance.new("TextLabel")
        text.Name = "ProgressText"
        text.Text = props.format and props.format(val) or string.format("%.0f%%", val * 100)
        text.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        text.TextSize = UIConfig.FontScale.labelSmall.size
        text.TextColor3 = colors.textSecondary
        text.BackgroundTransparency = 1
        text.Size = UDim2.new(1, 0, 1, 0)
        text.ZIndex = frame.ZIndex + 1
        text.Parent = frame
    end

    if props.parent then frame.Parent = props.parent end
    return frame
end

function UIComponents.UpdateProgressBar(bar: Frame, value: number?, format: ((value: number) -> string)?)
    local val = tonumber(value) or 0
    local fill = bar:FindFirstChild("Fill")
    if fill then
        tween(fill, { Size = UDim2.new(math.clamp(val, 0, 1), 0, 1, 0) }, UIConfig.Animation.normal)
    end
    local text = bar:FindFirstChild("ProgressText")
    if text and format then
        text.Text = format(val)
    elseif text then
        text.Text = string.format("%.0f%%", val * 100)
    end
end

-- =============================================================================
-- TAB BAR
-- =============================================================================

export type TabBarProps = {
    tabs: { { id: string, label: string, icon: string? } },
    selectedId: string?,
    onTabChanged: ((id: string) -> ())?,
    size: UDim2?,
    parent: Instance?,
}

function UIComponents.CreateTabBar(props: TabBarProps): Frame
    local colors = UIComponents.GetColors()
    local selectedId = props.selectedId or (props.tabs[1] and props.tabs[1].id)

    local frame = Instance.new("Frame")
    frame.Name = "TabBar"
    frame.Size = props.size or UDim2.new(1, 0, 0, 48)
    frame.BackgroundTransparency = 1

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.Padding = UDim.new(0, UIConfig.Spacing.xs)
    layout.Parent = frame

    local tabButtons: { [string]: TextButton } = {}

    for i, tab in ipairs(props.tabs) do
        local isSelected = tab.id == selectedId

        local btn = Instance.new("TextButton")
        btn.Name = "Tab_" .. tab.id
        btn.Text = tab.label
        btn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
        btn.TextSize = UIConfig.FontScale.labelMedium.size
        btn.AutoButtonColor = false
        btn.BackgroundTransparency = isSelected and 0 or 1
        btn.BackgroundColor3 = isSelected and colors.primary or colors.backgroundCard
        btn.TextColor3 = isSelected and colors.primaryText or colors.textSecondary
        btn.Size = UDim2.new(0, 0, 1, 0)
        btn.AutomaticSize = Enum.AutomaticSize.X
        btn.ZIndex = UIConfig.ZIndex.base
        btn.LayoutOrder = i
        applyCorner(btn, "md")

        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, 16)
        padding.PaddingRight = UDim.new(0, 16)
        padding.Parent = btn

        if tab.icon then
            local isAsset = string.sub(tab.icon, 1, 3) == "rbx" or string.sub(tab.icon, 1, 4) == "http"
            if isAsset then
                local icon = Instance.new("ImageLabel")
                icon.Name = "Icon"
                icon.Image = tab.icon
                icon.Size = UDim2.new(0, 20, 0, 20)
                icon.Position = UDim2.new(0, -24, 0.5, -10)
                icon.BackgroundTransparency = 1
                icon.ImageColor3 = btn.TextColor3
                icon.Parent = btn
            else
                btn.Text = tab.icon .. " " .. btn.Text
            end
        end

        btn.MouseEnter:Connect(function()
            if tab.id ~= selectedId then
                tween(btn, { BackgroundTransparency = 0.8, BackgroundColor3 = colors.primary }, UIConfig.Animation.fast)
                tween(btn, { TextColor3 = colors.primary }, UIConfig.Animation.fast)
            end
        end)

        btn.MouseLeave:Connect(function()
            if tab.id ~= selectedId then
                tween(btn, { BackgroundTransparency = 1 }, UIConfig.Animation.fast)
                tween(btn, { TextColor3 = colors.textSecondary }, UIConfig.Animation.fast)
            end
        end)

        btn.MouseButton1Click:Connect(function()
            for id, otherBtn in pairs(tabButtons) do
                local isNowSelected = id == tab.id
                tween(otherBtn, {
                    BackgroundTransparency = isNowSelected and 0 or 1,
                    BackgroundColor3 = colors.primary,
                    TextColor3 = isNowSelected and colors.primaryText or colors.textSecondary,
                }, UIConfig.Animation.fast)
            end
            selectedId = tab.id
            if props.onTabChanged then props.onTabChanged(tab.id) end
        end)

        tabButtons[tab.id] = btn
        btn.Parent = frame
    end

    if props.parent then frame.Parent = props.parent end
    return frame
end

-- =============================================================================
-- TOOLTIP
-- =============================================================================

local activeTooltip: Frame? = nil

function UIComponents.ShowTooltip(target: GuiObject, text: string, position: "top" | "bottom" | "left" | "right"?)
    if activeTooltip then activeTooltip:Destroy() end

    local colors = UIComponents.GetColors()
    local pos = position or "top"

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "Tooltip"
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = UIConfig.ZIndex.tooltip
    screenGui.ResetOnSpawn = false
    screenGui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

    local tooltip = Instance.new("Frame")
    tooltip.Name = "Tooltip"
    tooltip.BackgroundColor3 = colors.neutral900
    tooltip.AutomaticSize = Enum.AutomaticSize.XY
    tooltip.ZIndex = UIConfig.ZIndex.tooltip
    applyCorner(tooltip, "sm")
    applyPadding(tooltip, "sm")

    local label = Instance.new("TextLabel")
    label.Text = text
    label.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    label.TextSize = UIConfig.FontScale.labelSmall.size
    label.TextColor3 = colors.textInverse
    label.TextWrapped = true
    label.BackgroundTransparency = 1
    label.AutomaticSize = Enum.AutomaticSize.XY
    label.Parent = tooltip

    -- Position relative to target
    local targetPos = target.AbsolutePosition
    local targetSize = target.AbsoluteSize
    local tooltipSize = tooltip.AbsoluteSize

    local x, y
    if pos == "top" then
        x = targetPos.X + targetSize.X/2 - tooltipSize.X/2
        y = targetPos.Y - tooltipSize.Y - UIConfig.Tooltip.offset
    elseif pos == "bottom" then
        x = targetPos.X + targetSize.X/2 - tooltipSize.X/2
        y = targetPos.Y + targetSize.Y + UIConfig.Tooltip.offset
    elseif pos == "left" then
        x = targetPos.X - tooltipSize.X - UIConfig.Tooltip.offset
        y = targetPos.Y + targetSize.Y/2 - tooltipSize.Y/2
    else -- right
        x = targetPos.X + targetSize.X + UIConfig.Tooltip.offset
        y = targetPos.Y + targetSize.Y/2 - tooltipSize.Y/2
    end

    tooltip.Position = UDim2.new(0, x, 0, y)
    tooltip.Parent = screenGui

    activeTooltip = tooltip

    -- Cleanup when target is destroyed
    target.Destroying:Connect(function()
        if activeTooltip == tooltip then
            tooltip:Destroy()
            activeTooltip = nil
        end
    end)
end

function UIComponents.HideTooltip()
    if activeTooltip then
        activeTooltip:Destroy()
        activeTooltip = nil
    end
end

-- =============================================================================
-- DROPDOWN / SELECT
-- =============================================================================

export type DropdownProps = {
    options: { { value: string, label: string } },
    selectedValue: string?,
    placeholder: string,
    onChanged: ((value: string) -> ())?,
    size: UDim2?,
    disabled: boolean?,
    parent: Instance?,
}

function UIComponents.CreateDropdown(props: DropdownProps): Frame
    local colors = UIComponents.GetColors()

    local frame = Instance.new("Frame")
    frame.Name = "Dropdown"
    frame.Size = props.size or UDim2.new(1, 0, 0, UIConfig.Input.height)
    frame.BackgroundTransparency = 1

    -- Selected display
    local selectedBtn = Instance.new("TextButton")
    selectedBtn.Name = "Selected"
    selectedBtn.Text = ""
    selectedBtn.AutoButtonColor = false
    selectedBtn.BackgroundColor3 = colors.backgroundCard
    selectedBtn.Size = UDim2.new(1, 0, 1, 0)
    selectedBtn.ZIndex = UIConfig.ZIndex.base
    applyCorner(selectedBtn, "md")
    applyStroke(selectedBtn, colors.borderMedium)
    applyPadding(selectedBtn, "md")

    local selectedText = Instance.new("TextLabel")
    selectedText.Name = "Text"
    selectedText.Text = props.placeholder
    selectedText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    selectedText.TextSize = UIConfig.FontScale.bodyMedium.size
    selectedText.TextColor3 = colors.textTertiary
    selectedText.TextXAlignment = Enum.TextXAlignment.Left
    selectedText.BackgroundTransparency = 1
    selectedText.Size = UDim2.new(1, -32, 1, 0)
    selectedText.Parent = selectedBtn

    local chevron = Instance.new("TextLabel")
    chevron.Name = "Chevron"
    chevron.Text = "▾"
    chevron.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
    chevron.TextSize = 16
    chevron.TextColor3 = colors.textTertiary
    chevron.Size = UDim2.new(0, 20, 0, 20)
    chevron.Position = UDim2.new(1, -24, 0.5, -10)
    chevron.BackgroundTransparency = 1
    chevron.Rotation = 0
    chevron.Parent = selectedBtn

    -- Options list (initially hidden)
    local optionsFrame = Instance.new("Frame")
    optionsFrame.Name = "Options"
    optionsFrame.Size = UDim2.new(1, 0, 0, 0)
    optionsFrame.Position = UDim2.new(0, 0, 1, 4)
    optionsFrame.BackgroundColor3 = colors.backgroundCard
    optionsFrame.Visible = false
    optionsFrame.ClipsDescendants = true
    optionsFrame.ZIndex = UIConfig.ZIndex.dropdown
    applyCorner(optionsFrame, "md")
    applyStroke(optionsFrame, colors.borderMedium)

    local optionsLayout = Instance.new("UIListLayout")
    optionsLayout.Padding = UDim.new(0, 2)
    optionsLayout.Parent = optionsFrame

    applyPadding(optionsFrame, "xs")

    local isOpen = false

    local function close()
        isOpen = false
        optionsFrame.Visible = false
        tween(chevron, { Rotation = 0 }, UIConfig.Animation.fast)
        tween(selectedBtn, { BackgroundColor3 = colors.backgroundCard }, UIConfig.Animation.fast)
    end

    local function open()
        isOpen = true
        optionsFrame.Visible = true
        tween(chevron, { Rotation = 180 }, UIConfig.Animation.fast)
        tween(selectedBtn, { BackgroundColor3 = colors.backgroundTertiary }, UIConfig.Animation.fast)
    end

    local function toggle()
        if isOpen then close() else open() end
    end

    selectedBtn.MouseButton1Click:Connect(function()
        if not props.disabled then toggle() end
    end)

    -- Build options
    for _, opt in ipairs(props.options) do
        local optBtn = Instance.new("TextButton")
        optBtn.Name = "Option_" .. opt.value
        optBtn.Text = opt.label
        optBtn.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
        optBtn.TextSize = UIConfig.FontScale.bodyMedium.size
        optBtn.TextColor3 = colors.textPrimary
        optBtn.TextXAlignment = Enum.TextXAlignment.Left
        optBtn.AutoButtonColor = false
        optBtn.BackgroundTransparency = 1
        optBtn.Size = UDim2.new(1, 0, 0, 36)
        optBtn.ZIndex = optionsFrame.ZIndex + 1
        applyCorner(optBtn, "sm")
        applyPadding(optBtn, "md")

        local isSelected = opt.value == props.selectedValue
        if isSelected then
            optBtn.BackgroundTransparency = 0.9
            optBtn.BackgroundColor3 = colors.primary
            optBtn.TextColor3 = colors.primary
            selectedText.Text = opt.label
            selectedText.TextColor3 = colors.textPrimary
        end

        optBtn.MouseEnter:Connect(function()
            if not isSelected then
                tween(optBtn, { BackgroundTransparency = 0.9, BackgroundColor3 = colors.primary }, UIConfig.Animation.fast)
                tween(optBtn, { TextColor3 = colors.primary }, UIConfig.Animation.fast)
            end
        end)

        optBtn.MouseLeave:Connect(function()
            if not isSelected then
                tween(optBtn, { BackgroundTransparency = 1 }, UIConfig.Animation.fast)
                tween(optBtn, { TextColor3 = colors.textPrimary }, UIConfig.Animation.fast)
            end
        end)

        optBtn.MouseButton1Click:Connect(function()
            selectedText.Text = opt.label
            selectedText.TextColor3 = colors.textPrimary
            close()
            if props.onChanged then props.onChanged(opt.value) end
        end)

        optBtn.Parent = optionsFrame
    end

    -- Close on click outside
    local clickConnection
    clickConnection = UserInputService.InputBegan:Connect(function(input, processed)
        if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
            local mousePos = UserInputService:GetMouseLocation()
            local absPos = optionsFrame.AbsolutePosition
            local absSize = optionsFrame.AbsoluteSize
            local selectedAbsPos = selectedBtn.AbsolutePosition
            local selectedAbsSize = selectedBtn.AbsoluteSize

            local inOptions = mousePos.X >= absPos.X and mousePos.X <= absPos.X + absSize.X
                and mousePos.Y >= absPos.Y and mousePos.Y <= absPos.Y + absSize.Y
            local inSelected = mousePos.X >= selectedAbsPos.X and mousePos.X <= selectedAbsPos.X + selectedAbsSize.X
                and mousePos.Y >= selectedAbsPos.Y and mousePos.Y <= selectedAbsPos.Y + selectedAbsSize.Y

            if not inOptions and not inSelected and isOpen then
                close()
            end
        end
    end)

    frame.Destroying:Connect(function()
        clickConnection:Disconnect()
    end)

    selectedBtn.Parent = frame
    optionsFrame.Parent = frame

    if props.parent then frame.Parent = props.parent end
    return frame
end

return UIComponents