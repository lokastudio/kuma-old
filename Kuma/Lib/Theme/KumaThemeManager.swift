import SwiftUI
import Observation

@Observable
@MainActor
public final class KumaThemeManager {
    public var currentThemeID: KumaThemeID {
        didSet {
            UserDefaults.standard.set(currentThemeID.rawValue, forKey: SettingsStore.appearanceModeKey)
            applyNativeAppearance()
        }
    }
    
    public var activeTheme: KumaColorTheme {
        currentThemeID.theme
    }
    
    public var colorScheme: ColorScheme? {
        currentThemeID.colorScheme
    }
    
    public init() {
        let savedRaw = UserDefaults.standard.string(forKey: SettingsStore.appearanceModeKey) ?? KumaThemeID.system.rawValue
        self.currentThemeID = KumaThemeID(rawValue: savedRaw) ?? .system
        applyNativeAppearance()
    }
    
    public func selectTheme(_ themeID: KumaThemeID) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            self.currentThemeID = themeID
        }
    }
    
    public func applyNativeAppearance() {
        switch currentThemeID {
        case .system:
            NSApp.appearance = nil
        case .light, .polarBear:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark, .brownBear, .panda:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
