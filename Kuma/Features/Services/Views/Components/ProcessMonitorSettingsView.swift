import SwiftUI

struct ProcessMonitorSettingsView: View {
    @Binding var provider: Provider
    @State private var processName: String = ""
    
    var body: some View {
        VStack(spacing: KumaSpacing.lg) {
            KumaFormSection(
                icon: "memorychip",
                title: "Process Configuration",
                subtitle: "Monitor a local process by its name (e.g. redis-server)."
            ) {
                KumaTextField(
                    label: "Process Name",
                    value: $processName,
                    placeholder: "redis-server"
                )
                .onChange(of: processName) { oldValue, newValue in
                    provider.monitorProcessName = newValue
                }
            }
        }
        .onAppear {
            if let existing = provider.monitorProcessName {
                self.processName = existing
            }
        }
    }
}
