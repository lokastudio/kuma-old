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
    @State private var draftTargetName: String = ""
    @State private var draftKubeTargetType: KubeTargetType = .pod
    @State private var draftUsePattern: Bool = true
    
    // Ports
    @State private var draftPorts: [KumaPortMappingItem] = []
    
    // YAML compose config & initial scripts
    @State private var draftDockerYamlConfig: String = ""
    @State private var draftDockerInitialScript: String = ""
    @State private var draftPodmanYamlConfig: String = ""
    @State private var draftPodmanInitialScript: String = ""
    
    // Shell settings
    @State private var draftRunCommand: String = ""
    @State private var draftWorkingDirectory: String = ""
    
    // SSH Settings
    @State private var draftSSHHost: String = ""
    @State private var draftSSHUser: String = ""
    @State private var draftSSHPort: String = "22"
    
    // HTTP Health Check
    @State private var draftHttpCheckUrl: String = ""
    @State private var draftHttpCheckInterval: String = "5"
    
    // Public Tunnel
    @State private var draftTunnelType: String = "cloudflare"
    @State private var draftTunnelTargetUrl: String = "8080"
    @State private var draftNgrokAuthToken: String = ""
    
    // Process Monitor
    @State private var draftMonitorProcessName: String = ""
    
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
        
        let existingPorts = viewModel.portMappings[service.id] ?? []
        let isPortsDirty = draftPorts.map { "\($0.local):\($0.remote)" } != existingPorts.map { "\($0.localPort):\($0.remotePort)" }
        
        let isProviderDirty: Bool
        switch provider.type {
        case .kubePortForward:
            let originalTargetType = KubeTargetType(rawValue: provider.kubeTargetType ?? "") ?? .pod
            let originalUsePattern = provider.usePattern ?? true
            isProviderDirty = kubeConfigVM.selectedKubeConfigID != draftKubeConfigID ||
                              (provider.kubeNamespace ?? "") != draftKubeNamespace ||
                              (provider.kubeContext ?? "") != draftKubeContext ||
                              (provider.targetName ?? "") != draftTargetName ||
                              originalTargetType != draftKubeTargetType ||
                              originalUsePattern != draftUsePattern
        case .docker:
            isProviderDirty = (provider.yamlConfig ?? "") != draftDockerYamlConfig ||
                              (provider.initialScript ?? "") != draftDockerInitialScript
        case .podman:
            isProviderDirty = (provider.yamlConfig ?? "") != draftPodmanYamlConfig ||
                              (provider.initialScript ?? "") != draftPodmanInitialScript
        case .shell:
            isProviderDirty = (provider.runCommand ?? "") != draftRunCommand ||
                              (provider.workingDirectory ?? "") != draftWorkingDirectory
        case .ssh:
            isProviderDirty = (provider.sshHost ?? "") != draftSSHHost ||
                              (provider.sshUser ?? "") != draftSSHUser ||
                              (provider.sshPort != nil ? "\(provider.sshPort!)" : "22") != draftSSHPort
        case .httpCheck:
            isProviderDirty = (provider.httpCheckUrl ?? "") != draftHttpCheckUrl ||
                              (provider.httpCheckInterval != nil ? "\(provider.httpCheckInterval!)" : "5") != draftHttpCheckInterval
        case .tunnel:
            isProviderDirty = (provider.tunnelType ?? "") != draftTunnelType ||
                              (provider.tunnelTargetUrl ?? "") != draftTunnelTargetUrl ||
                              (provider.ngrokAuthToken ?? "") != draftNgrokAuthToken
        case .processMonitor:
            isProviderDirty = (provider.monitorProcessName ?? "") != draftMonitorProcessName
        }
        
        return isServiceDirty || isProviderDirty || isPortsDirty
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
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    
                    VStack(alignment: .leading, spacing: 20) {
                        // 1. General Section
                        KumaFormSection(
                            icon: "info.circle",
                            title: "General",
                            subtitle: "Basic identification for this service."
                        ) {
                            VStack(alignment: .leading, spacing: 14) {
                                KumaTextField(label: "Service Name", value: $draftName, placeholder: "e.g. Postgres")
                                KumaTextField(label: "Description (Optional)", value: $draftDescription, placeholder: "Briefly explain what this service does...")
                            }
                        }
                        
                        // 2. Providers Section
                        ServiceProvidersSectionView(
                            serviceID: serviceID,
                            workspaceID: workspaceID,
                            viewModel: viewModel,
                            selectedProviderID: Binding(
                                get: { viewModel.activeProviderIDs[serviceID] },
                                set: { if let newID = $0 { viewModel.activeProviderIDs[serviceID] = newID } }
                            ),
                            isRunning: isRunning
                        )
                        
                        // 3. Provider Connection / Execution Settings
                        if let provider = activeProvider {
                            if provider.type == .kubePortForward {
                                KubeConfigConnectionView(
                                    viewModel: kubeConfigVM,
                                    isInlineYamlFocused: $isInlineYamlFocused,
                                    isLocked: isRunning,
                                    contextToTest: draftKubeContext,
                                    onConfigChanged: {
                                        kubeConfigVM.testConnection(context: draftKubeContext)
                                    }
                                )
                                
                                KumaFormSection(
                                    icon: "network",
                                    title: "Cluster Connection",
                                    subtitle: "Kubernetes context and namespace"
                                ) {
                                    KubeConnectionSettingsView(
                                        kubeNamespace: $draftKubeNamespace,
                                        kubeContext: $draftKubeContext
                                    )
                                }
                                .onChange(of: kubeConfigVM.selectedKubeConfigID) {
                                    kubeConfigVM.testConnection(context: draftKubeContext)
                                }
                                
                                KumaFormSection(
                                    icon: "scope",
                                    title: "Target Resource",
                                    subtitle: "Configure target Pod, Service, or Deployment"
                                ) {
                                    KubeTargetSettingsView(
                                        targetName: $draftTargetName,
                                        targetType: $draftKubeTargetType,
                                        usePattern: $draftUsePattern
                                    )
                                }
                            } else {
                                KumaFormSection(
                                    icon: provider.type.icon,
                                    title: "\(provider.displayName) Configuration",
                                    subtitle: "Runner settings"
                                ) {
                                    VStack(alignment: .leading, spacing: 14) {
                                        switch provider.type {
                                        case .kubePortForward:
                                            EmptyView()
                                            
                                        case .docker:
                                            DockerComposeSettingsView(yamlConfig: $draftDockerYamlConfig)
                                            
                                        case .podman:
                                            PodmanComposeSettingsView(yamlConfig: $draftPodmanYamlConfig)
                                            
                                        case .shell:
                                            ShellScriptSettingsView(runCommand: $draftRunCommand, workingDirectory: $draftWorkingDirectory)
                                            
                                        case .ssh:
                                            VStack(alignment: .leading, spacing: 14) {
                                                KumaTextField(label: "Host", value: $draftSSHHost, placeholder: "192.168.1.100")
                                                KumaTextField(label: "User", value: $draftSSHUser, placeholder: "root")
                                                KumaTextField(label: "Port", value: $draftSSHPort, placeholder: "22")
                                            }
                                            
                                        case .httpCheck:
                                            HealthCheckSettingsView(httpCheckUrl: $draftHttpCheckUrl, httpCheckInterval: $draftHttpCheckInterval)
                                            
                                        case .tunnel:
                                            TunnelSettingsView(tunnelType: $draftTunnelType, tunnelTargetUrl: $draftTunnelTargetUrl, ngrokAuthToken: $draftNgrokAuthToken)
                                            
                                        case .processMonitor:
                                            KumaTextField(label: "Process Name", value: $draftMonitorProcessName, placeholder: "redis-server")
                                        }
                                    }
                                }
                            }
                            
                            // 4. Initial Script Section (Docker / Podman)
                            if provider.type == .docker || provider.type == .podman {
                                KumaFormSection(
                                    icon: "scroll.fill",
                                    title: "Initial Script",
                                    subtitle: "Runs before container startup"
                                ) {
                                    KumaCollapsibleScriptField(
                                        label: "Startup Script",
                                        value: provider.type == .docker ? $draftDockerInitialScript : $draftPodmanInitialScript,
                                        placeholder: "e.g. echo 'Running migrations...'",
                                        height: 100,
                                        iconName: "terminal.fill"
                                    )
                                }
                            }
                            
                            // 5. Ports Section (For providers using network ports)
                            if provider.type == .kubePortForward || provider.type == .ssh || provider.type == .docker || provider.type == .podman || provider.type == .shell {
                                KumaFormSection(
                                    icon: "arrow.left.arrow.right",
                                    title: "Ports",
                                    subtitle: "Local → Remote"
                                ) {
                                    KumaPortMappingEditor(label: "", items: $draftPorts)
                                }
                            }
                            
                            // 6. Options Section
                            KumaFormSection(
                                icon: "gearshape",
                                title: "Options",
                                subtitle: nil
                            ) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Toggle("Disabled", isOn: $draftIsDisabled)
                                        .toggleStyle(.switch)
                                        .controlSize(.small)
                                    Text("When disabled, this service will not be started during bulk start operations.")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .padding(20)
                    
                    // 7. Live Logs Section
                    ServiceInspectorLogsSection(serviceID: serviceID)
                }
            }
        }
        .background(.regularMaterial)
        .onAppear {
            loadDraft()
        }
        .onChange(of: serviceID) { _, _ in
            loadDraft()
        }
    }
    
    // MARK: - Logic Helpers
    
    private func loadDraft() {
        guard let service, let provider = activeProvider else { return }
        
        draftName = service.name
        draftDescription = service.description ?? ""
        draftIsDisabled = service.isDisabled
        
        draftKubeConfigID = provider.kubeConfigID
        kubeConfigVM.selectedKubeConfigID = provider.kubeConfigID
        draftKubeNamespace = provider.kubeNamespace ?? ""
        draftKubeContext = provider.kubeContext ?? ""
        draftTargetName = provider.targetName ?? ""
        draftKubeTargetType = KubeTargetType(rawValue: provider.kubeTargetType ?? "") ?? .pod
        draftUsePattern = provider.usePattern ?? true
        
        let existingPorts = viewModel.portMappings[service.id] ?? []
        draftPorts = existingPorts.map { KumaPortMappingItem(id: $0.id, local: "\($0.localPort)", remote: "\($0.remotePort)") }
        if draftPorts.isEmpty && (provider.type == .kubePortForward || provider.type == .ssh) {
            draftPorts = [KumaPortMappingItem()]
        }
        
        draftDockerYamlConfig = provider.type == .docker ? (provider.yamlConfig ?? "") : ""
        draftDockerInitialScript = provider.type == .docker ? (provider.initialScript ?? "") : ""
        draftPodmanYamlConfig = provider.type == .podman ? (provider.yamlConfig ?? "") : ""
        draftPodmanInitialScript = provider.type == .podman ? (provider.initialScript ?? "") : ""
        
        draftRunCommand = provider.runCommand ?? ""
        draftWorkingDirectory = provider.workingDirectory ?? ""
        
        draftSSHHost = provider.sshHost ?? ""
        draftSSHUser = provider.sshUser ?? ""
        draftSSHPort = provider.sshPort != nil ? "\(provider.sshPort!)" : "22"
        
        draftHttpCheckUrl = provider.httpCheckUrl ?? ""
        draftHttpCheckInterval = provider.httpCheckInterval != nil ? "\(provider.httpCheckInterval!)" : "5"
        
        draftTunnelType = provider.tunnelType ?? "cloudflare"
        draftTunnelTargetUrl = provider.tunnelTargetUrl ?? "8080"
        draftNgrokAuthToken = provider.ngrokAuthToken ?? ""
        
        draftMonitorProcessName = provider.monitorProcessName ?? ""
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
            provider.targetName = draftTargetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draftTargetName.trimmingCharacters(in: .whitespacesAndNewlines)
            provider.kubeTargetType = draftKubeTargetType.rawValue
            provider.usePattern = draftUsePattern
        case .docker:
            provider.yamlConfig = draftDockerYamlConfig
            provider.initialScript = draftDockerInitialScript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draftDockerInitialScript.trimmingCharacters(in: .whitespacesAndNewlines)
        case .podman:
            provider.yamlConfig = draftPodmanYamlConfig
            provider.initialScript = draftPodmanInitialScript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draftPodmanInitialScript.trimmingCharacters(in: .whitespacesAndNewlines)
        case .shell:
            provider.runCommand = draftRunCommand
            provider.workingDirectory = draftWorkingDirectory
        case .ssh:
            provider.sshHost = draftSSHHost
            provider.sshUser = draftSSHUser
            provider.sshPort = Int(draftSSHPort) ?? 22
        case .httpCheck:
            provider.httpCheckUrl = draftHttpCheckUrl
            provider.httpCheckInterval = Int(draftHttpCheckInterval) ?? 5
        case .tunnel:
            provider.tunnelType = draftTunnelType
            provider.tunnelTargetUrl = draftTunnelTargetUrl
            provider.ngrokAuthToken = draftNgrokAuthToken
        case .processMonitor:
            provider.monitorProcessName = draftMonitorProcessName
        }
        
        let realPorts = draftPorts.compactMap { item -> PortMapping? in
            guard let local = Int(item.local), let remote = Int(item.remote), local > 0, remote > 0 else { return nil }
            return PortMapping(id: item.id, providerID: provider.id, localPort: local, remotePort: remote)
        }
        
        let s = service
        let p = provider
        let wsID = workspaceID
        Task {
            await viewModel.updateServiceConfig(service: s, provider: p, workspaceID: wsID, ports: realPorts)
            
            // Reload draft state to match database state
            withAnimation {
                loadDraft()
            }
        }
    }
}
