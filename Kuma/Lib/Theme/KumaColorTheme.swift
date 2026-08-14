import SwiftUI

public struct KumaColorTheme: Equatable, Sendable {
    public let id: String
    public let name: String
    public let accent: Color
    public let surfacePrimary: Color
    public let surfaceSecondary: Color
    public let surfaceControl: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let border: Color
    public let sidebarBackground: Color
    public let isDark: Bool
    
    public init(
        id: String,
        name: String,
        accent: Color,
        surfacePrimary: Color,
        surfaceSecondary: Color,
        surfaceControl: Color,
        textPrimary: Color,
        textSecondary: Color,
        border: Color,
        sidebarBackground: Color,
        isDark: Bool
    ) {
        self.id = id
        self.name = name
        self.accent = accent
        self.surfacePrimary = surfacePrimary
        self.surfaceSecondary = surfaceSecondary
        self.surfaceControl = surfaceControl
        self.textPrimary = textPrimary
        self.textSecondary = textSecondary
        self.border = border
        self.sidebarBackground = sidebarBackground
        self.isDark = isDark
    }
}

public enum KumaThemeID: String, CaseIterable, Identifiable, Sendable {
    case system = "system"
    case light = "light"
    case dark = "dark"
    case brownBear = "brownBear"
    case polarBear = "polarBear"
    case panda = "panda"
    
    public var id: String { rawValue }
    
    public var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        case .brownBear: return "Brown Bear 🐻"
        case .polarBear: return "Polar Bear 🐻‍❄️"
        case .panda: return "Panda 🐼"
        }
    }
    
    public var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        case .brownBear: return "pawprint.fill"
        case .polarBear: return "snowflake"
        case .panda: return "leaf.fill"
        }
    }
    
    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .polarBear: return .light
        case .dark, .brownBear, .panda: return .dark
        }
    }
    
    @MainActor
    public func applyNativeAppearance() {
        switch self {
        case .system:
            NSApp.appearance = nil
        case .light, .polarBear:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark, .brownBear, .panda:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
    
    public var theme: KumaColorTheme {
        switch self {
        case .system:
            return KumaColorTheme(
                id: "system",
                name: "System",
                accent: Color.accentColor,
                surfacePrimary: Color(NSColor.windowBackgroundColor),
                surfaceSecondary: Color(NSColor.controlBackgroundColor).opacity(0.5),
                surfaceControl: Color(NSColor.controlBackgroundColor),
                textPrimary: Color.primary,
                textSecondary: Color.secondary,
                border: Color(NSColor.separatorColor).opacity(0.2),
                sidebarBackground: Color(NSColor.windowBackgroundColor),
                isDark: false
            )
            
        case .light:
            return KumaColorTheme(
                id: "light",
                name: "Light",
                accent: Color.accentColor,
                surfacePrimary: Color(white: 0.98),
                surfaceSecondary: Color(white: 0.93),
                surfaceControl: Color.white,
                textPrimary: Color.black.opacity(0.9),
                textSecondary: Color.black.opacity(0.6),
                border: Color.black.opacity(0.1),
                sidebarBackground: Color(white: 0.94),
                isDark: false
            )
            
        case .dark:
            return KumaColorTheme(
                id: "dark",
                name: "Dark",
                accent: Color.accentColor,
                surfacePrimary: Color(white: 0.12),
                surfaceSecondary: Color(white: 0.17),
                surfaceControl: Color(white: 0.20),
                textPrimary: Color.white.opacity(0.95),
                textSecondary: Color.white.opacity(0.65),
                border: Color.white.opacity(0.12),
                sidebarBackground: Color(white: 0.10),
                isDark: true
            )
            
        case .brownBear:
            return KumaColorTheme(
                id: "brownBear",
                name: "Brown Bear",
                accent: Color(hex: "#D97706"), // Warm Amber Gold
                surfacePrimary: Color(hex: "#1C1917"), // Warm Stone Dark
                surfaceSecondary: Color(hex: "#292524"), // Warm Stone Card
                surfaceControl: Color(hex: "#383532"), // Warm Field Control
                textPrimary: Color(hex: "#F5F5F4"), // Soft Cream
                textSecondary: Color(hex: "#A8A29E"), // Muted Warm Grey
                border: Color(hex: "#44403C"),
                sidebarBackground: Color(hex: "#141210"),
                isDark: true
            )
            
        case .polarBear:
            return KumaColorTheme(
                id: "polarBear",
                name: "Polar Bear",
                accent: Color(hex: "#0284C7"), // Arctic Ice Blue
                surfacePrimary: Color(hex: "#F0F9FF"), // Frost White
                surfaceSecondary: Color(hex: "#E0F2FE"), // Ice Card
                surfaceControl: Color(hex: "#FFFFFF"), // Snow Control
                textPrimary: Color(hex: "#0C4A6E"), // Deep Ice Navy
                textSecondary: Color(hex: "#0369A1"), // Arctic Grey
                border: Color(hex: "#BAE6FD"),
                sidebarBackground: Color(hex: "#E0F2FE"),
                isDark: false
            )
            
        case .panda:
            return KumaColorTheme(
                id: "panda",
                name: "Panda",
                accent: Color(hex: "#10B981"), // Bamboo Emerald Green
                surfacePrimary: Color(hex: "#09090B"), // Obsidian Black
                surfaceSecondary: Color(hex: "#18181B"), // High Contrast Card
                surfaceControl: Color(hex: "#27272A"), // Control Field
                textPrimary: Color(hex: "#FAFAFA"), // Pure White
                textSecondary: Color(hex: "#A1A1AA"), // High Contrast Grey
                border: Color(hex: "#3F3F46"),
                sidebarBackground: Color(hex: "#000000"),
                isDark: true
            )
        }
    }
}
