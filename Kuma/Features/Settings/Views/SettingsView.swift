import SwiftUI

struct SettingsView: View {
    let activeWorkspaceID: UUID?
    
    var body: some View {
        ScrollView {
            VStack(spacing: KumaSpacing.xxl) {
                SettingsGeneralSection()
                SettingsAppearanceSection()
                SettingsCLIToolsSection()
                SettingsTunnelingToolsSection()
                SettingsNotificationsSection()
                SettingsLogsSection()
                SettingsDataSection()
            }
            .padding(.horizontal, KumaSpacing.xxl)
            .padding(.vertical, KumaSpacing.xl)
            .frame(maxWidth: 800)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Settings")
    }
}

