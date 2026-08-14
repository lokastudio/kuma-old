import SwiftUI

struct SettingsCLIToolsSection: View {
    @AppStorage(SettingsStore.kubectlPathKey) private var kubectlPath: String = ""
    @AppStorage(SettingsStore.customKubeconfigPathKey) private var customKubeconfigPath: String = ""
    @AppStorage(SettingsStore.dockerPathKey) private var dockerPath: String = ""
    @AppStorage(SettingsStore.podmanPathKey) private var podmanPath: String = ""
    @AppStorage(SettingsStore.defaultShellKey) private var defaultShellRaw: String = "/bin/zsh"
    
    @State private var status: DependencyStatus? = nil
    
    private var selectedShellBinding: Binding<DefaultShell> {
        Binding(
            get: { DefaultShell(rawValue: defaultShellRaw) ?? .zsh },
            set: { defaultShellRaw = $0.rawValue }
        )
    }
    
    var body: some View {
        KumaFormSection(
            icon: "terminal.fill",
            title: "CLI Tools"
        ) {
            VStack(alignment: .leading, spacing: KumaSpacing.lg) {
                // Kubectl
                VStack(alignment: .leading, spacing: KumaSpacing.xs) {
                    HStack {
                        Text("Kubectl Binary")
                            .font(KumaFont.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        statusBadge(isInstalled: status?.kubectlInstalled ?? false)
                    }
                    KumaFilePickerField(
                        label: "",
                        path: $kubectlPath,
                        placeholder: "Auto-detected (/opt/homebrew/bin/kubectl or PATH)",
                        chooseFiles: true,
                        chooseDirectories: false
                    )
                }
                
                // Default Kubeconfig Path
                VStack(alignment: .leading, spacing: KumaSpacing.xs) {
                    HStack {
                        Text("Default Kubeconfig Path")
                            .font(KumaFont.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        statusBadge(isInstalled: status?.kubeconfigExists ?? false)
                    }
                    KumaFilePickerField(
                        label: "",
                        path: $customKubeconfigPath,
                        placeholder: "Default (~/.kube/config)",
                        chooseFiles: true,
                        chooseDirectories: false
                    )
                }
                .onChange(of: customKubeconfigPath) { _ in
                    Task {
                        status = await DependencyChecker.checkAll()
                    }
                }
                
                // Docker
                VStack(alignment: .leading, spacing: KumaSpacing.xs) {
                    HStack {
                        Text("Docker Binary")
                            .font(KumaFont.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        statusBadge(isInstalled: status?.dockerInstalled ?? false)
                    }
                    KumaFilePickerField(
                        label: "",
                        path: $dockerPath,
                        placeholder: "Auto-detected (/opt/homebrew/bin/docker or PATH)",
                        chooseFiles: true,
                        chooseDirectories: false
                    )
                }
                
                // Podman
                VStack(alignment: .leading, spacing: KumaSpacing.xs) {
                    HStack {
                        Text("Podman Binary")
                            .font(KumaFont.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        statusBadge(isInstalled: status?.podmanInstalled ?? false)
                    }
                    KumaFilePickerField(
                        label: "",
                        path: $podmanPath,
                        placeholder: "Auto-detected (/opt/homebrew/bin/podman or PATH)",
                        chooseFiles: true,
                        chooseDirectories: false
                    )
                }
                
                Divider().opacity(0.3)
                
                // Default Shell
                KumaRowPickerField(
                    label: "Default Shell",
                    description: "The shell to use when executing custom shell processes.",
                    options: DefaultShell.allCases,
                    selection: selectedShellBinding,
                    titleResolver: { $0.label }
                )
            }
        }
        .task {
            status = await DependencyChecker.checkAll()
        }
        .onChange(of: kubectlPath) { _ in Task { status = await DependencyChecker.checkAll() } }
        .onChange(of: dockerPath) { _ in Task { status = await DependencyChecker.checkAll() } }
        .onChange(of: podmanPath) { _ in Task { status = await DependencyChecker.checkAll() } }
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

