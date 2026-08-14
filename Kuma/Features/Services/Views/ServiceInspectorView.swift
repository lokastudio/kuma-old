import SwiftUI

// MARK: - ServiceInspectorView

struct ServiceInspectorView: View {
    @Environment(AppStore.self) private var appStore
    let serviceID: UUID
    let workspaceID: UUID
    var viewModel: ServicesDeckViewModel
    
    @State private var kubeConfigVM = KubeConfigViewModel()
    @FocusState private var isInlineYamlFocused: Bool
    
    @State private var draftName: String = ""
    @State private var draftDescription: String = ""
    @State private var draftIsDisabled: Bool = false
    
    // Kubernetes Settings
    @State private var draftKubeConfigID: UUID? = nil
    @State private var draftKubeNamespace: String = ""
    @State private var draftKubeContext: String = ""
    @State private var draftPodPattern: String = ""
    
    // YAML compose config
    @State private var draftDockerYamlConfig: String = ""
    @State private var draftPodmanYamlConfig: String = ""
    
    // Shell settings
    @State private var draftRunCommand: String = ""
    @State private var draftWorkingDirectory: String = ""
    
    private var service: Service? {
        viewModel.services.first(where: { $0.id == serviceID })
    }
    
    private var activeProvider: Provider? {
        guard let activeID = viewModel.activeProviderIDs[serviceID] else { return nil }
        return viewModel.providersList.first(where: { $0.id == activeID })
    }
    
    private var logs: [LogEntry] {
        appStore.serviceStore.logs[serviceID] ?? []
    }
    
    private var isRunning: Bool {
        appStore.serviceStore.isRunning(serviceID)
    }
    
    private var isDirty: Bool {
        guard let service, let provider = activeProvider else { return false }
        
        let isServiceDirty = service.name != draftName ||
                            (service.description ?? "") != draftDescription ||
                            service.isDisabled != draftIsDisabled
        
        let isProviderDirty: Bool
        switch provider.type {
        case .kubePortForward:
            isProviderDirty = kubeConfigVM.selectedKubeConfigID != draftKubeConfigID ||
                              (provider.kubeNamespace ?? "") != draftKubeNamespace ||
                              (provider.kubeContext ?? "") != draftKubeContext ||
                              (provider.targetName ?? "") != draftPodPattern
        case .docker:
            isProviderDirty = (provider.yamlConfig ?? "") != draftDockerYamlConfig
        case .podman:
            isProviderDirty = (provider.yamlConfig ?? "") != draftPodmanYamlConfig
        case .shell:
            isProviderDirty = (provider.runCommand ?? "") != draftRunCommand ||
                              (provider.workingDirectory ?? "") != draftWorkingDirectory
        }
        
        return isServiceDirty || isProviderDirty
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Status Header
            ServiceInspectorStatusHeaderView(serviceID: serviceID, viewModel: viewModel, appStore: appStore)
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Configuration Header Row
                    HStack {
                        Text("Configuration")
                            .font(.subheadline).fontWeight(.semibold).foregroundStyle(.secondary)
                        Spacer()
                        if isDirty {
                            HStack(spacing: 10) {
                                Button("Discard") {
                                    loadDraft()
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.secondary)
                                .font(.caption)
                                
                                Button("Save") {
                                    saveChanges()
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 8)
                    
                    // Configuration Form Content (Identical to CreateServiceView)
                    Group {
                        if isRunning {
                            HStack(spacing: 8) {
                                Image(systemName: "lock.fill")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("Stop the runner to edit configuration")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                        }
                        
                        // Form Sections
                        if let provider = activeProvider {
                            VStack(spacing: 20) {
                                // 1. Service Identity Section
                                KumaFormSection(icon: "tag.fill", title: "Service", subtitle: "Basic information") {
                                    VStack(alignment: .leading, spacing: 14) {
                                        KumaTextField(label: "Name", value: $draftName, placeholder: "PostgreSQL")
                                        KumaTextAreaField(label: "Description", value: $draftDescription, placeholder: "Database connection for staging environment")
                                    }
                                }
                                
                                // 2. Kube Config Section (Only shown if Kubernetes is selected)
                                if provider.type == .kubePortForward {
                                    KubeConfigConnectionView(
                                        viewModel: kubeConfigVM,
                                        isInlineYamlFocused: $isInlineYamlFocused,
                                        isLocked: isRunning,
                                        contextToTest: draftKubeContext,
                                        onConfigChanged: {}
                                    )
                                }
                                
                                // 3. Runner Configuration Section
                                KumaFormSection(
                                    icon: provider.type.icon,
                                    title: provider.type == .kubePortForward ? "Connection" : ((provider.type == .docker || provider.type == .podman) ? "Config" : "\(providerLabel(for: provider.type)) Configuration"),
                                    subtitle: provider.type == .kubePortForward ? "Pod connection details" : ((provider.type == .docker || provider.type == .podman) ? "YAML compose content" : "Runner settings")
                                ) {
                                    VStack(alignment: .leading, spacing: 14) {
                                        switch provider.type {
                                        case .kubePortForward:
                                            ConnectionSettingsView(
                                                podPattern: $draftPodPattern,
                                                kubeNamespace: $draftKubeNamespace,
                                                kubeContext: $draftKubeContext
                                            )
                                            
                                        case .docker:
                                            DockerComposeSettingsView(yamlConfig: $draftDockerYamlConfig)
                                            
                                        case .podman:
                                            PodmanComposeSettingsView(yamlConfig: $draftPodmanYamlConfig)
                                            
                                        case .shell:
                                            ShellScriptSettingsView(runCommand: $draftRunCommand, workingDirectory: $draftWorkingDirectory)
                                        }
                                    }
                                }
                                
                                // 4. Options Section
                                KumaFormSection(
                                    icon: "gearshape",
                                    title: "Options",
                                    subtitle: nil
                                ) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Toggle("Disabled", isOn: $draftIsDisabled)
                                            .toggleStyle(.checkbox)
                                            .help("When disabled, this service is excluded from starting and cannot be run.")
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                    .disabled(isRunning)
                    .opacity(isRunning ? 0.7 : 1.0)
                    
                    ServiceInspectorLogsSection(serviceID: serviceID)
                }
            }
        }
        .frame(minWidth: 280, maxWidth: .infinity)
        .onAppear {
            kubeConfigVM.loadConfigs()
            loadDraft()
        }
        .onChange(of: serviceID) { _, _ in
            loadDraft()
        }
    }
    
    // MARK: - Logic Helpers
    
    private func providerLabel(for type: ProviderType) -> String {
        switch type {
        case .kubePortForward: return "Kubernetes"
        case .docker:          return "Docker"
        case .podman:          return "Podman"
        case .shell:           return "Shell Script"
        }
    }
    
    private func loadDraft() {
        guard let service, let provider = activeProvider else { return }
        
        draftName = service.name
        draftDescription = service.description ?? ""
        draftIsDisabled = service.isDisabled
        
        draftKubeConfigID = provider.kubeConfigID
        kubeConfigVM.selectedKubeConfigID = provider.kubeConfigID
        draftKubeNamespace = provider.kubeNamespace ?? ""
        draftKubeContext = provider.kubeContext ?? ""
        draftPodPattern = provider.targetName ?? ""
        
        draftDockerYamlConfig = provider.type == .docker ? (provider.yamlConfig ?? "") : ""
        draftPodmanYamlConfig = provider.type == .podman ? (provider.yamlConfig ?? "") : ""
        
        draftRunCommand = provider.runCommand ?? ""
        draftWorkingDirectory = provider.workingDirectory ?? ""
    }
    
    private func saveChanges() {
        guard var service, var provider = activeProvider else { return }
        
        service.name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        service.description = draftDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draftDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        service.isDisabled = draftIsDisabled
        service.updatedAt = Date()
        
        provider.updatedAt = Date()
        switch provider.type {
        case .kubePortForward:
            provider.kubeConfigID = kubeConfigVM.selectedKubeConfigID
            provider.kubeNamespace = draftKubeNamespace.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draftKubeNamespace.trimmingCharacters(in: .whitespacesAndNewlines)
            provider.kubeContext = draftKubeContext.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draftKubeContext.trimmingCharacters(in: .whitespacesAndNewlines)
            provider.targetName = draftPodPattern.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draftPodPattern.trimmingCharacters(in: .whitespacesAndNewlines)
        case .docker:
            provider.yamlConfig = draftDockerYamlConfig
        case .podman:
            provider.yamlConfig = draftPodmanYamlConfig
        case .shell:
            provider.runCommand = draftRunCommand
            provider.workingDirectory = draftWorkingDirectory
        }
        
        let s = service
        let p = provider
        let wsID = workspaceID
        Task {
            await viewModel.updateServiceConfig(service: s, provider: p, workspaceID: wsID)
            
            // Reload draft state to match database state
            withAnimation {
                loadDraft()
            }
        }
    }
}

