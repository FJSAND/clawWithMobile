import SwiftUI
import Combine

// MARK: - Theme Manager

enum AppTheme: String, CaseIterable {
    case dark = "dark"
    case light = "light"

    var displayName: String {
        switch self {
        case .dark: return LanguageManager.shared.current == .en ? "Dark" : "深色"
        case .light: return LanguageManager.shared.current == .en ? "Light" : "浅色"
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .dark: return .dark
        case .light: return .light
        }
    }
}

final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    private static let storageKey = "app_theme"

    @Published var current: AppTheme {
        didSet {
            UserDefaults.standard.set(current.rawValue, forKey: Self.storageKey)
        }
    }
    var isDark: Bool { current == .dark }

    private init() {
        if let raw = UserDefaults.standard.string(forKey: Self.storageKey),
           let saved = AppTheme(rawValue: raw) {
            self.current = saved
        } else {
            // First launch — default to light
            self.current = .light
        }
    }
}

// MARK: - "Digital Obsidian" Design System

enum DS {
    private static var t: ThemeManager { ThemeManager.shared }

    // MARK: - Surface Hierarchy
    static var surface: Color { t.isDark ? Color(hex: 0x060e20) : Color(hex: 0xf5f5fa) }
    static var surfaceContainerLow: Color { t.isDark ? Color(hex: 0x091328) : Color(hex: 0xeeeef4) }
    static var surfaceContainer: Color { t.isDark ? Color(hex: 0x0f1930) : Color(hex: 0xe6e6ee) }
    static var surfaceContainerHigh: Color { t.isDark ? Color(hex: 0x141f38) : Color(hex: 0xdddde8) }
    static var surfaceContainerHighest: Color { t.isDark ? Color(hex: 0x192540) : Color(hex: 0xd5d5e2) }
    static var surfaceVariant: Color { t.isDark ? Color(hex: 0x192540) : Color(hex: 0xdddde8) }
    static var surfaceBright: Color { t.isDark ? Color(hex: 0x1f2b49) : Color(hex: 0xffffff) }
    static var surfaceContainerLowest: Color { t.isDark ? Color.black : Color(hex: 0xfafafe) }

    // MARK: - Primary Colors
    static var primary: Color { t.isDark ? Color(hex: 0xbd9dff) : Color(hex: 0x7c4dff) }
    static var primaryDim: Color { t.isDark ? Color(hex: 0x8a4cfc) : Color(hex: 0x6200ea) }
    static var primaryContainer: Color { t.isDark ? Color(hex: 0xb28cff) : Color(hex: 0xd1c4e9) }

    // MARK: - Secondary Colors
    static var secondary: Color { t.isDark ? Color(hex: 0x34b5fa) : Color(hex: 0x0288d1) }
    static var secondaryDim: Color { t.isDark ? Color(hex: 0x17a8ec) : Color(hex: 0x01579b) }
    static var secondaryContainer: Color { t.isDark ? Color(hex: 0x006591) : Color(hex: 0xb3e5fc) }

    // MARK: - Tertiary Colors
    static var tertiary: Color { t.isDark ? Color(hex: 0xffa5d9) : Color(hex: 0xc2185b) }
    static var tertiaryDim: Color { t.isDark ? Color(hex: 0xef81c4) : Color(hex: 0x880e4f) }

    // MARK: - Text Colors
    static var onSurface: Color { t.isDark ? Color(hex: 0xdee5ff) : Color(hex: 0x1a1a2e) }
    static var onSurfaceVariant: Color { t.isDark ? Color(hex: 0xa3aac4) : Color(hex: 0x5c5c7a) }
    static var onPrimaryFixed: Color { t.isDark ? Color.black : Color.white }
    static var outline: Color { t.isDark ? Color(hex: 0x6d758c) : Color(hex: 0xb0b0c0) }
    static var outlineVariant: Color { t.isDark ? Color(hex: 0x40485d) : Color(hex: 0xc8c8d8) }

    // MARK: - Error Colors
    static var error: Color { t.isDark ? Color(hex: 0xff6e84) : Color(hex: 0xd32f2f) }
    static var errorContainer: Color { t.isDark ? Color(hex: 0xa70138) : Color(hex: 0xffcdd2) }

    // MARK: - Gradients
    static var primaryGradient: LinearGradient {
        LinearGradient(colors: [primary, primaryDim], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var aiAvatarGradient: LinearGradient {
        LinearGradient(colors: [primary, secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var fadeToSurface: LinearGradient {
        LinearGradient(colors: [surface.opacity(0), surface.opacity(0.95), surface], startPoint: .top, endPoint: .bottom)
    }

    // MARK: - Corner Radii
    static let radiusSM: CGFloat = 8
    static let radiusMD: CGFloat = 12
    static let radiusLG: CGFloat = 16
    static let radiusXL: CGFloat = 24

    // MARK: - Shadows
    static var ambientGlow: Color { t.isDark ? Color(hex: 0xbd9dff).opacity(0.08) : Color(hex: 0x7c4dff).opacity(0.06) }
    static var primaryGlow: Color { t.isDark ? Color(hex: 0xbd9dff).opacity(0.3) : Color(hex: 0x7c4dff).opacity(0.2) }
    static var navShadow: Color { t.isDark ? Color(hex: 0x060e20).opacity(0.5) : Color.black.opacity(0.08) }
}

// MARK: - Color Hex Initializer

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

// MARK: - Glass Panel Modifier

struct GlassPanel: ViewModifier {
    var cornerRadius: CGFloat = DS.radiusXL
    
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(DS.surfaceContainerLow.opacity(0.6))
                    .background(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .fill(.ultraThinMaterial)
                    )
            )
    }
}

extension View {
    func glassPanel(cornerRadius: CGFloat = DS.radiusXL) -> some View {
        modifier(GlassPanel(cornerRadius: cornerRadius))
    }
    
    /// Ghost border (outline-variant at 15% opacity)
    func ghostBorder(cornerRadius: CGFloat = DS.radiusXL) -> some View {
        overlay(
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(DS.outlineVariant.opacity(0.15), lineWidth: 1)
        )
    }
}
