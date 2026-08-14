import SwiftUI

private struct KumaColorThemeKey: EnvironmentKey {
    static let defaultValue: KumaColorTheme = KumaThemeID.system.theme
}

extension EnvironmentValues {
    public var kumaColors: KumaColorTheme {
        get { self[KumaColorThemeKey.self] }
        set { self[KumaColorThemeKey.self] = newValue }
    }
}
