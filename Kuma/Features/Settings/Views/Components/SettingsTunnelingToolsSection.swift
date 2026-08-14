import SwiftUI

struct SettingsTunnelingToolsSection: View {
    @AppStorage(SettingsStore.cloudflaredPathKey) private var cloudflaredPath: String = ""
    @AppStorage(SettingsStore.ngrokPathKey) private var ngrokPath: String = ""
    
    @State private var status: DependencyStatus? = nil
    
    var body: some View {
        KumaFormSection(
            icon: "cloud.bolt.fill",
            title: "Tunneling Tools",
            subtitle: "Optional CLI tools for exposing local services publicly"
        ) {
            VStack(alignment: .leading, spacing: KumaSpacing.lg) {
                // Cloudflare Tunnel
                VStack(alignment: .leading) {
                    HStack {
                        Text("Cloudflare Tunnel Binary (cloudflared)")
                            .font(KumaFont.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        statusBadge(isInstalled: status?.cloudflaredInstalled ?? false)
                    }
                    KumaFilePickerField(
                        label: "",
                        path: $cloudflaredPath,
                        placeholder: "Auto-detected (/opt/homebrew/bin/cloudflared or PATH)",
                        chooseFiles: true,
                        chooseDirectories: false
                    )
                }
                
                // ngrok Tunnel
                VStack(alignment: .leading) {
                    HStack {
                        Text("ngrok Binary")
                            .font(KumaFont.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        statusBadge(isInstalled: status?.ngrokInstalled ?? false)
                    }
                    KumaFilePickerField(
                        label: "",
                        path: $ngrokPath,
                        placeholder: "Auto-detected (/opt/homebrew/bin/ngrok or PATH)",
                        chooseFiles: true,
                        chooseDirectories: false
                    )
                }
            }
        }
        .task {
            status = await DependencyChecker.checkAll()
        }
        .onChange(of: cloudflaredPath) {
            Task { status = await DependencyChecker.checkAll() }
        }
        .onChange(of: ngrokPath) {
            Task { status = await DependencyChecker.checkAll() }
        }
    }
    
    @ViewBuilder
    private func statusBadge(isInstalled: Bool) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(isInstalled ? Color.green : Color.red.opacity(0.8))
                .frame(width: 6, height: 6)
            Text(isInstalled ? "Available" : "Not Found")
                .font(KumaFont.caption)
                .foregroundStyle(isInstalled ? Color.secondary : Color.red.opacity(0.8))
        }
    }
}
