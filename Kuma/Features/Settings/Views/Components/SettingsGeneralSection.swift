import SwiftUI
import ServiceManagement

struct SettingsGeneralSection: View {
    @AppStorage(SettingsStore.launchAtLoginKey) private var launchAtLogin: Bool = false
    @AppStorage(SettingsStore.autoStartServicesKey) private var autoStartServices: Bool = false
    @AppStorage(SettingsStore.confirmQuitKey) private var confirmQuit: Bool = true
    
    var body: some View {
        KumaFormSection(
            icon: "gearshape.fill",
            title: "General"
        ) {
            VStack(alignment: .leading, spacing: KumaSpacing.lg) {
                KumaToggleField(
                    label: "Launch at Login",
                    value: $launchAtLogin,
                    description: "Automatically open Kuma when you log into your Mac."
                )
                .onChange(of: launchAtLogin) { _, newValue in
                    updateLaunchAtLogin(enabled: newValue)
                }
                
                Divider().opacity(0.3)
                
                KumaToggleField(
                    label: "Auto-start Services",
                    value: $autoStartServices,
                    description: "Automatically resume services that were active when Kuma was last quit."
                )
                
                Divider().opacity(0.3)
                
                KumaToggleField(
                    label: "Confirm Before Quitting",
                    value: $confirmQuit,
                    description: "Show a confirmation prompt when quitting Kuma while services are running."
                )
            }
        }
    }
    
    private func updateLaunchAtLogin(enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("Failed to toggle Launch at Login: \(error)")
        }
    }
}
