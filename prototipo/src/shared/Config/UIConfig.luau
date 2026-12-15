--!strict
-- UIConfig: Colors, fonts, spacing, themes, responsive breakpoints

local UIConfig = {}

-- =============================================================================
-- COLOR PALETTE
-- =============================================================================

export type ColorPalette = {
    -- Primary brand colors
    primary: Color3,
    primaryDark: Color3,
    primaryLight: Color3,
    primaryText: Color3,

    -- Secondary
    secondary: Color3,
    secondaryDark: Color3,
    secondaryLight: Color3,
    secondaryText: Color3,

    -- Accent (for highlights, CTAs)
    accent: Color3,
    accentDark: Color3,
    accentLight: Color3,
    accentText: Color3,

    -- Semantic colors
    success: Color3,
    successDark: Color3,
    successLight: Color3,
    warning: Color3,
    warningDark: Color3,
    warningLight: Color3,
    error: Color3,
    errorDark: Color3,
    errorLight: Color3,
    info: Color3,
    infoDark: Color3,
    infoLight: Color3,

    -- Neutral grays
    neutral50: Color3,
    neutral100: Color3,
    neutral200: Color3,
    neutral300: Color3,
    neutral400: Color3,
    neutral500: Color3,
    neutral600: Color3,
    neutral700: Color3,
    neutral800: Color3,
    neutral900: Color3,
    neutral950: Color3,

    -- Backgrounds
    backgroundPrimary: Color3,
    backgroundSecondary: Color3,
    backgroundTertiary: Color3,
    backgroundOverlay: Color3, -- For modals/dropdowns
    backgroundCard: Color3,

    -- Text
    textPrimary: Color3,
    textSecondary: Color3,
    textTertiary: Color3,
    textInverse: Color3,
    textDisabled: Color3,
    textLink: Color3,

    -- Borders
    borderLight: Color3,
    borderMedium: Color3,
    borderDark: Color3,
    borderFocus: Color3,

    -- Tier colors (for rarity display)
    tierCommon: Color3,
    tierUncommon: Color3,
    tierRare: Color3,
    tierEpic: Color3,
    tierLegendary: Color3,
    tierMythic: Color3,

    -- Mutation colors
    mutationNormal: Color3,
    mutationDourada: Color3,
    mutationDiamante: Color3,
    mutationArcoiris: Color3,
    mutationRadioativa: Color3,

    -- Archetype colors
    archetypeQuadruped: Color3,
    archetypeBiped: Color3,
    archetypeFlyer: Color3,
    archetypeSwimmer: Color3,
}

UIConfig.LightTheme = {
    -- Brand
    primary = Color3.fromHex("#FF6B35"), -- Orange
    primaryDark = Color3.fromHex("#E55A2B"),
    primaryLight = Color3.fromHex("#FF8C5A"),
    primaryText = Color3.fromHex("#FFFFFF"),

    secondary = Color3.fromHex("#2E86AB"), -- Blue
    secondaryDark = Color3.fromHex("#1B6B8F"),
    secondaryLight = Color3.fromHex("#4AA3D9"),
    secondaryText = Color3.fromHex("#FFFFFF"),

    accent = Color3.fromHex("#F2C94C"), -- Gold/Yellow
    accentDark = Color3.fromHex("#D4AE3D"),
    accentLight = Color3.fromHex("#F5D87A"),
    accentText = Color3.fromHex("#1A1A1A"),

    -- Semantic
    success = Color3.fromHex("#27AE60"),
    successDark = Color3.fromHex("#1E8A49"),
    successLight = Color3.fromHex("#4FD183"),
    warning = Color3.fromHex("#F39C12"),
    warningDark = Color3.fromHex("#C97C0E"),
    warningLight = Color3.fromHex("#F7C15C"),
    error = Color3.fromHex("#E74C3C"),
    errorDark = Color3.fromHex("#C0392B"),
    errorLight = Color3.fromHex("#ED7D75"),
    info = Color3.fromHex("#3498DB"),
    infoDark = Color3.fromHex("#2980B9"),
    infoLight = Color3.fromHex("#5DADE2"),

    -- Neutrals
    neutral50 = Color3.fromHex("#FAFAFA"),
    neutral100 = Color3.fromHex("#F5F5F5"),
    neutral200 = Color3.fromHex("#EEEEEE"),
    neutral300 = Color3.fromHex("#E0E0E0"),
    neutral400 = Color3.fromHex("#BDBDBD"),
    neutral500 = Color3.fromHex("#9E9E9E"),
    neutral600 = Color3.fromHex("#757575"),
    neutral700 = Color3.fromHex("#616161"),
    neutral800 = Color3.fromHex("#424242"),
    neutral900 = Color3.fromHex("#212121"),
    neutral950 = Color3.fromHex("#121212"),

    -- Backgrounds
    backgroundPrimary = Color3.fromHex("#FFFFFF"),
    backgroundSecondary = Color3.fromHex("#FAFAFA"),
    backgroundTertiary = Color3.fromHex("#F5F5F5"),
    backgroundOverlay = Color3.fromHex("#000000"), -- 50% opacity black (use BackgroundTransparency)
    backgroundCard = Color3.fromHex("#FFFFFF"),

    -- Text
    textPrimary = Color3.fromHex("#1A1A1A"),
    textSecondary = Color3.fromHex("#424242"),
    textTertiary = Color3.fromHex("#757575"),
    textInverse = Color3.fromHex("#FFFFFF"),
    textDisabled = Color3.fromHex("#BDBDBD"),
    textLink = Color3.fromHex("#2E86AB"),

    -- Borders
    borderLight = Color3.fromHex("#E0E0E0"),
    borderMedium = Color3.fromHex("#BDBDBD"),
    borderDark = Color3.fromHex("#9E9E9E"),
    borderFocus = Color3.fromHex("#FF6B35"),

    -- Tiers
    tierCommon = Color3.fromHex("#9E9E9E"),
    tierUncommon = Color3.fromHex("#27AE60"),
    tierRare = Color3.fromHex("#3498DB"),
    tierEpic = Color3.fromHex("#9B59B6"),
    tierLegendary = Color3.fromHex("#F39C12"),
    tierMythic = Color3.fromHex("#E74C3C"),

    -- Mutations
    mutationNormal = Color3.fromHex("#FFFFFF"),
    mutationDourada = Color3.fromHex("#FFD700"),
    mutationDiamante = Color3.fromHex("#B9F2FF"),
    mutationArcoiris = Color3.fromHex("#FF00FF"),
    mutationRadioativa = Color3.fromHex("#00FF00"),

    -- Archetypes
    archetypeQuadruped = Color3.fromHex("#8D6E63"),
    archetypeBiped = Color3.fromHex("#5C6BC0"),
    archetypeFlyer = Color3.fromHex("#26A69A"),
    archetypeSwimmer = Color3.fromHex("#EF5350"),
}

UIConfig.DarkTheme = {
    -- Brand (adjusted for dark)
    primary = Color3.fromHex("#FF8C5A"),
    primaryDark = Color3.fromHex("#FF6B35"),
    primaryLight = Color3.fromHex("#FFAB7A"),
    primaryText = Color3.fromHex("#1A1A1A"),

    secondary = Color3.fromHex("#4AA3D9"),
    secondaryDark = Color3.fromHex("#2E86AB"),
    secondaryLight = Color3.fromHex("#7ACCF0"),
    secondaryText = Color3.fromHex("#1A1A1A"),

    accent = Color3.fromHex("#F5D87A"),
    accentDark = Color3.fromHex("#F2C94C"),
    accentLight = Color3.fromHex("#F8E4A8"),
    accentText = Color3.fromHex("#1A1A1A"),

    -- Semantic
    success = Color3.fromHex("#4FD183"),
    successDark = Color3.fromHex("#27AE60"),
    successLight = Color3.fromHex("#7FE8A8"),
    warning = Color3.fromHex("#F7C15C"),
    warningDark = Color3.fromHex("#F39C12"),
    warningLight = Color3.fromHex("#FAD99E"),
    error = Color3.fromHex("#ED7D75"),
    errorDark = Color3.fromHex("#E74C3C"),
    errorLight = Color3.fromHex("#F4B0A9"),
    info = Color3.fromHex("#5DADE2"),
    infoDark = Color3.fromHex("#3498DB"),
    infoLight = Color3.fromHex("#8FD0E9"),

    -- Neutrals
    neutral50 = Color3.fromHex("#121212"),
    neutral100 = Color3.fromHex("#1E1E1E"),
    neutral200 = Color3.fromHex("#2D2D2D"),
    neutral300 = Color3.fromHex("#3D3D3D"),
    neutral400 = Color3.fromHex("#5D5D5D"),
    neutral500 = Color3.fromHex("#7D7D7D"),
    neutral600 = Color3.fromHex("#9D9D9D"),
    neutral700 = Color3.fromHex("#BDBDBD"),
    neutral800 = Color3.fromHex("#DDDDDD"),
    neutral900 = Color3.fromHex("#EEEEEE"),
    neutral950 = Color3.fromHex("#0B0B10"),

    -- Backgrounds
    backgroundPrimary = Color3.fromHex("#121212"),
    backgroundSecondary = Color3.fromHex("#1E1E1E"),
    backgroundTertiary = Color3.fromHex("#2D2D2D"),
    backgroundOverlay = Color3.fromHex("#000000"), -- 80% opacity (use BackgroundTransparency)
    backgroundCard = Color3.fromHex("#1E1E1E"),

    -- Text
    textPrimary = Color3.fromHex("#FAFAFA"),
    textSecondary = Color3.fromHex("#DDDDDD"),
    textTertiary = Color3.fromHex("#9D9D9D"),
    textInverse = Color3.fromHex("#1A1A1A"),
    textDisabled = Color3.fromHex("#5D5D5D"),
    textLink = Color3.fromHex("#7ACCF0"),

    -- Borders
    borderLight = Color3.fromHex("#3D3D3D"),
    borderMedium = Color3.fromHex("#5D5D5D"),
    borderDark = Color3.fromHex("#7D7D7D"),
    borderFocus = Color3.fromHex("#FF8C5A"),

    -- Tiers (brighter for dark bg)
    tierCommon = Color3.fromHex("#BDBDBD"),
    tierUncommon = Color3.fromHex("#69F0AE"),
    tierRare = Color3.fromHex("#7ACCF0"),
    tierEpic = Color3.fromHex("#D4A5F7"),
    tierLegendary = Color3.fromHex("#FAD99E"),
    tierMythic = Color3.fromHex("#F4B0A9"),

    -- Mutations
    mutationNormal = Color3.fromHex("#FAFAFA"),
    mutationDourada = Color3.fromHex("#FFD700"),
    mutationDiamante = Color3.fromHex("#B9F2FF"),
    mutationArcoiris = Color3.fromHex("#FF69FF"),
    mutationRadioativa = Color3.fromHex("#69FF69"),

    -- Archetypes
    archetypeQuadruped = Color3.fromHex("#D7CCC8"),
    archetypeBiped = Color3.fromHex("#A5B4FC"),
    archetypeFlyer = Color3.fromHex("#6DF0E8"),
    archetypeSwimmer = Color3.fromHex("#FF8A8A"),
}

-- =============================================================================
-- TYPOGRAPHY
-- =============================================================================

export type FontScale = {
    displayLarge: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    displayMedium: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    displaySmall: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    headlineLarge: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    headlineMedium: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    headlineSmall: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    titleLarge: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    titleMedium: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    titleSmall: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    bodyLarge: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    bodyMedium: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    bodySmall: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    labelLarge: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    labelMedium: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
    labelSmall: { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number },
}

UIConfig.FontScale = {
    displayLarge = { font = Enum.Font.GothamBold, size = 57, weight = Enum.FontWeight.Bold, lineHeight = 64 },
    displayMedium = { font = Enum.Font.GothamBold, size = 45, weight = Enum.FontWeight.Bold, lineHeight = 52 },
    displaySmall = { font = Enum.Font.GothamBold, size = 36, weight = Enum.FontWeight.Bold, lineHeight = 44 },
    headlineLarge = { font = Enum.Font.GothamBold, size = 32, weight = Enum.FontWeight.Bold, lineHeight = 40 },
    headlineMedium = { font = Enum.Font.GothamSemibold, size = 28, weight = Enum.FontWeight.SemiBold, lineHeight = 36 },
    headlineSmall = { font = Enum.Font.GothamSemibold, size = 24, weight = Enum.FontWeight.SemiBold, lineHeight = 32 },
    titleLarge = { font = Enum.Font.GothamSemibold, size = 22, weight = Enum.FontWeight.SemiBold, lineHeight = 28 },
    titleMedium = { font = Enum.Font.GothamMedium, size = 16, weight = Enum.FontWeight.Medium, lineHeight = 24 },
    titleSmall = { font = Enum.Font.GothamMedium, size = 14, weight = Enum.FontWeight.Medium, lineHeight = 20 },
    bodyLarge = { font = Enum.Font.Gotham, size = 16, weight = Enum.FontWeight.Regular, lineHeight = 24 },
    bodyMedium = { font = Enum.Font.Gotham, size = 14, weight = Enum.FontWeight.Regular, lineHeight = 20 },
    bodySmall = { font = Enum.Font.Gotham, size = 12, weight = Enum.FontWeight.Regular, lineHeight = 16 },
    labelLarge = { font = Enum.Font.GothamMedium, size = 14, weight = Enum.FontWeight.Medium, lineHeight = 20 },
    labelMedium = { font = Enum.Font.GothamMedium, size = 12, weight = Enum.FontWeight.Medium, lineHeight = 16 },
    labelSmall = { font = Enum.Font.GothamMedium, size = 11, weight = Enum.FontWeight.Medium, lineHeight = 14 },
}

-- =============================================================================
-- SPACING SYSTEM (8pt base)
-- =============================================================================

UIConfig.Spacing = {
    xs = 4,    -- 0.5 * base
    sm = 8,    -- 1 * base
    md = 16,   -- 2 * base
    lg = 24,   -- 3 * base
    xl = 32,   -- 4 * base
    xxl = 48,  -- 6 * base
    xxxl = 64, -- 8 * base
}

-- =============================================================================
-- BORDER RADIUS
-- =============================================================================

UIConfig.BorderRadius = {
    none = 0,
    xs = 4,
    sm = 8,
    md = 12,
    lg = 16,
    xl = 24,
    full = 9999, -- For pills/circles
}

-- =============================================================================
-- SHADOWS / ELEVATION
-- =============================================================================

export type Shadow = {
    color: Color3,
    transparency: number,
    offset: Vector2,
    blur: number,
}

UIConfig.Shadows = {
    none = { color = Color3.new(0,0,0), transparency = 1, offset = Vector2.new(0,0), blur = 0 },
    xs = { color = Color3.new(0,0,0), transparency = 0.85, offset = Vector2.new(0, 1), blur = 2 },
    sm = { color = Color3.new(0,0,0), transparency = 0.8, offset = Vector2.new(0, 2), blur = 4 },
    md = { color = Color3.new(0,0,0), transparency = 0.75, offset = Vector2.new(0, 4), blur = 8 },
    lg = { color = Color3.new(0,0,0), transparency = 0.7, offset = Vector2.new(0, 8), blur = 16 },
    xl = { color = Color3.new(0,0,0), transparency = 0.65, offset = Vector2.new(0, 16), blur = 24 },
}

-- =============================================================================
-- RESPONSIVE BREAKPOINTS
-- =============================================================================

export type Breakpoints = {
    mobile: number,      -- < 600px
    tablet: number,      -- 600px - 900px
    desktop: number,     -- 900px - 1200px
    largeDesktop: number, -- > 1200px
}

UIConfig.Breakpoints = {
    mobile = 600,
    tablet = 900,
    desktop = 1200,
    largeDesktop = 1600,
}

-- =============================================================================
-- ANIMATION TIMING
-- =============================================================================

UIConfig.Animation = {
    fast = 0.15,
    normal = 0.25,
    slow = 0.35,
    verySlow = 0.5,

    easing = {
        standard = Enum.EasingStyle.Quad,
        decelerate = Enum.EasingStyle.Quad,
        accelerate = Enum.EasingStyle.Quad,
        sharp = Enum.EasingStyle.Back,
        smooth = Enum.EasingStyle.Sine,
        bounce = Enum.EasingStyle.Bounce,
        elastic = Enum.EasingStyle.Elastic,
    },

    easingDirection = {
        inOut = Enum.EasingDirection.InOut,
        out = Enum.EasingDirection.Out,
        in_ = Enum.EasingDirection.In,
    },
}

-- =============================================================================
-- Z-INDEX LAYERS
-- =============================================================================

UIConfig.ZIndex = {
    background = 0,
    base = 10,
    dropdown = 100,
    sticky = 200,
    modal = 1000,
    tooltip = 2000,
    toast = 3000,
    loading = 4000,
    highest = 5000,
}

-- =============================================================================
-- ICON SIZES
-- =============================================================================

UIConfig.IconSize = {
    xs = 16,
    sm = 20,
    md = 24,
    lg = 32,
    xl = 48,
    xxl = 64,
}

-- =============================================================================
-- COMPONENT DEFAULTS
-- =============================================================================

UIConfig.Button = {
    height = {
        sm = 32,
        md = 40,
        lg = 48,
        xl = 56,
    },
    paddingHorizontal = {
        sm = 12,
        md = 16,
        lg = 24,
        xl = 32,
    },
    borderRadius = UIConfig.BorderRadius.md,
}

UIConfig.Input = {
    height = 40,
    paddingHorizontal = 12,
    paddingVertical = 8,
    borderRadius = UIConfig.BorderRadius.md,
    borderWidth = 1,
}

UIConfig.Card = {
    padding = UIConfig.Spacing.md,
    borderRadius = UIConfig.BorderRadius.lg,
    borderWidth = 1,
    elevation = "sm",
}

UIConfig.Modal = {
    maxWidth = 560,
    padding = UIConfig.Spacing.xl,
    borderRadius = UIConfig.BorderRadius.xl,
    elevation = "xl",
    backdropOpacity = 0.5,
}

UIConfig.Tooltip = {
    maxWidth = 280,
    padding = UIConfig.Spacing.sm,
    borderRadius = UIConfig.BorderRadius.sm,
    offset = 8,
    elevation = "md",
}

UIConfig.Toast = {
    minWidth = 280,
    maxWidth = 480,
    padding = UIConfig.Spacing.md,
    borderRadius = UIConfig.BorderRadius.md,
    elevation = "lg",
    duration = 4, -- seconds
    actionDuration = 8,
}

-- =============================================================================
-- HELPER FUNCTIONS
-- =============================================================================

function UIConfig.GetTheme(isDarkMode: boolean): ColorPalette
    return isDarkMode and UIConfig.DarkTheme or UIConfig.LightTheme
end

function UIConfig.GetColor(isDarkMode: boolean, colorKey: string): Color3
    local theme = UIConfig.GetTheme(isDarkMode)
    return theme[colorKey] or Color3.new(1, 0, 1) -- Magenta for missing
end

function UIConfig.GetSpacing(key: string): number
    return UIConfig.Spacing[key] or UIConfig.Spacing.md
end

function UIConfig.GetFontStyle(key: string): { font: Enum.Font, size: number, weight: Enum.FontWeight, lineHeight: number }
    return UIConfig.FontScale[key] or UIConfig.FontScale.bodyMedium
end

function UIConfig.GetBreakpoint(width: number): string
    if width < UIConfig.Breakpoints.mobile then return "mobile" end
    if width < UIConfig.Breakpoints.tablet then return "tablet" end
    if width < UIConfig.Breakpoints.desktop then return "desktop" end
    return "largeDesktop"
end

function UIConfig.LerpColor(a: Color3, b: Color3, t: number): Color3
    return Color3.new(
        a.R + (b.R - a.R) * t,
        a.G + (b.G - a.G) * t,
        a.B + (b.B - a.B) * t
    )
end

return UIConfig