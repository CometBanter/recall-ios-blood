import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

// MARK: - Brand accents (mirrors Android ui/theme/Color.kt)

enum RecallColors {
    static let irisViolet = Color(hex: 0x5B3DF5)
    static let irisVioletBright = Color(hex: 0x7B5CFA)
    static let irisVioletSoft = Color(hex: 0xEBE6FF)
    static let irisVioletDeepInk = Color(hex: 0x2B1896)

    static let acidLime = Color(hex: 0xC9F269)
    static let acidLimeSoft = Color(hex: 0xEBF8C7)
    static let acidLimeInk = Color(hex: 0x2E4705)
    static let acidLimeDark = Color(hex: 0xA9DC38)

    static let coralPeach = Color(hex: 0xF6A593)
    static let coralSoft = Color(hex: 0xFCEAE5)
    static let coralInk = Color(hex: 0x9E2F1B)

    static let skySoft = Color(hex: 0xE3F0FC)
    static let skyInk = Color(hex: 0x1D4E80)

    // JSON syntax colors
    static let jsonBg = Color(hex: 0x151412)
    static let jsonKey = Color(hex: 0xC9F269)
    static let jsonString = Color(hex: 0xEDEBE4)
    static let jsonNumber = Color(hex: 0xA794FF)
    static let jsonBoolNull = Color(hex: 0xF6A593)
    static let jsonPunct = Color(hex: 0x7F7B72)
    static let jsonLineNo = Color(hex: 0x57544D)
}

// MARK: - Palette

struct RecallPalette {
    let background: Color
    let surface: Color
    let subtle: Color
    let surfaceHigh: Color
    let ink: Color
    let muted: Color
    let outline: Color
    let primary: Color
    let onPrimary: Color
    let heroStart: Color
    let heroEnd: Color
    let heroOrb: Color
    let lime: Color
    let limeContainer: Color
    let onLimeContainer: Color
    let coral: Color
    let coralContainer: Color
    let onCoralContainer: Color
    let skyContainer: Color
    let onSkyContainer: Color
    let violetSoft: Color
    let onVioletSoft: Color
    let isDark: Bool
    let isTrueBlack: Bool

    static let light = RecallPalette(
        background: Color(hex: 0xF8F6F1),
        surface: Color(hex: 0xFFFFFF),
        subtle: Color(hex: 0xEFEDE6),
        surfaceHigh: Color(hex: 0xE6E2D8),
        ink: Color(hex: 0x151412),
        muted: Color(hex: 0x6B6860),
        outline: Color(hex: 0xE4E0D6),
        primary: RecallColors.irisViolet,
        onPrimary: .white,
        heroStart: RecallColors.irisViolet,
        heroEnd: RecallColors.irisVioletBright,
        heroOrb: Color(hex: 0x8C72FF),
        lime: RecallColors.acidLime,
        limeContainer: Color(hex: 0xEBF8C7),
        onLimeContainer: RecallColors.acidLimeInk,
        coral: RecallColors.coralPeach,
        coralContainer: Color(hex: 0xFCEAE5),
        onCoralContainer: Color(hex: 0x9E2F1B),
        skyContainer: Color(hex: 0xE3F0FC),
        onSkyContainer: Color(hex: 0x1D4E80),
        violetSoft: Color(hex: 0xEBE6FF),
        onVioletSoft: RecallColors.irisViolet,
        isDark: false,
        isTrueBlack: false
    )

    static let dark = RecallPalette(
        background: Color(hex: 0x111115),
        surface: Color(hex: 0x1B1B22),
        subtle: Color(hex: 0x25252F),
        surfaceHigh: Color(hex: 0x30303C),
        ink: Color(hex: 0xF4F3EE),
        muted: Color(hex: 0x9E9B92),
        outline: Color(hex: 0x2D2D38),
        primary: Color(hex: 0x7B61FF),
        onPrimary: .white,
        heroStart: Color(hex: 0x4F32DE),
        heroEnd: Color(hex: 0x7254F5),
        heroOrb: Color(hex: 0x8F76FF),
        lime: Color(hex: 0xC4F05E),
        limeContainer: Color(hex: 0x263310),
        onLimeContainer: Color(hex: 0xD6F785),
        coral: Color(hex: 0xFF8C74),
        coralContainer: Color(hex: 0x3A1E19),
        onCoralContainer: Color(hex: 0xFFB4A4),
        skyContainer: Color(hex: 0x142A40),
        onSkyContainer: Color(hex: 0x9ACBFF),
        violetSoft: Color(hex: 0x271F52),
        onVioletSoft: Color(hex: 0xBBAEFF),
        isDark: true,
        isTrueBlack: false
    )

    static let trueBlack = RecallPalette(
        background: Color(hex: 0x000000),
        surface: Color(hex: 0x0D0D10),
        subtle: Color(hex: 0x17171D),
        surfaceHigh: Color(hex: 0x22222B),
        ink: Color(hex: 0xFFFFFF),
        muted: Color(hex: 0xA1A1AA),
        outline: Color(hex: 0x23232C),
        primary: Color(hex: 0x846BFF),
        onPrimary: .white,
        heroStart: Color(hex: 0x4C2FE0),
        heroEnd: Color(hex: 0x6B4CF5),
        heroOrb: Color(hex: 0x896FFF),
        lime: Color(hex: 0xCCF765),
        limeContainer: Color(hex: 0x192408),
        onLimeContainer: Color(hex: 0xD9FA8B),
        coral: Color(hex: 0xFF907A),
        coralContainer: Color(hex: 0x2A120E),
        onCoralContainer: Color(hex: 0xFFB9AA),
        skyContainer: Color(hex: 0x0E2033),
        onSkyContainer: Color(hex: 0x9ED0FF),
        violetSoft: Color(hex: 0x1E1740),
        onVioletSoft: Color(hex: 0xC4B8FF),
        isDark: true,
        isTrueBlack: true
    )

    static func resolve(colorScheme: ColorScheme, settings: AppSettings) -> RecallPalette {
        let isDark: Bool
        switch settings.themeMode {
        case .light: isDark = false
        case .dark: isDark = true
        case .system: isDark = (colorScheme == .dark)
        }
        if isDark {
            return settings.trueBlack ? .trueBlack : .dark
        }
        return .light
    }
}

private struct RecallPaletteKey: EnvironmentKey {
    static let defaultValue: RecallPalette = .light
}

extension EnvironmentValues {
    var recallPalette: RecallPalette {
        get { self[RecallPaletteKey.self] }
        set { self[RecallPaletteKey.self] = newValue }
    }
}

// MARK: - Typography (mirrors Android ui/theme/Type.kt)

/// The Android build ships single-weight TTFs (Space Grotesk Light, Inter Regular,
/// JetBrains Mono Regular) and maps every weight onto that same face, so the app
/// renders those faces at the sizes below. iOS bundles the identical files, which
/// keeps glyphs, metrics and the look the same on both platforms.
enum RecallType {
    /// Font scale multiplier from settings (Android's fontScaleMultiplier).
    static var scale: CGFloat = 1.0

    static func space(_ size: CGFloat) -> Font {
        .custom("SpaceGroteskLight-Regular", size: size * scale)
    }

    static func inter(_ size: CGFloat) -> Font {
        .custom("Inter-Regular", size: size * scale)
    }

    static func mono(_ size: CGFloat) -> Font {
        .custom("JetBrainsMono-Regular", size: size * scale)
    }

    // Material typography tokens used by the Android screens.
    static var displaySmall: Font { space(30) }
    static var headlineMedium: Font { space(24) }
    static var headlineSmall: Font { space(20) }
    static var titleLarge: Font { space(18) }
    static var titleMedium: Font { inter(16) }
    static var titleSmall: Font { inter(14) }
    static var bodyLarge: Font { inter(15) }
    static var bodyMedium: Font { inter(13.5) }
    static var bodySmall: Font { inter(12) }
    static var labelLarge: Font { inter(14) }
    static var labelMedium: Font { mono(11.5) }
    static var labelSmall: Font { mono(11) }
}

// MARK: - Shapes (mirrors Android RecallShapes)

enum RecallShape {
    static func radius(_ value: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: value, style: .continuous)
    }
    static let extraSmall: CGFloat = 10
    static let small: CGFloat = 14
    static let medium: CGFloat = 20
    static let large: CGFloat = 26
    static let extraLarge: CGFloat = 32
}
