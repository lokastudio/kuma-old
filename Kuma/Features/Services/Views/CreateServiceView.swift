import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct CreateServiceView: View {
    let workspaceID: UUID
    let viewModel: ServicesDeckViewModel
    
    @Environment(\.dismiss) private var dismiss
    
    enum CreationStep {
        case selectEngine
        case fillDetails
    }
    
    @State private var currentStep: CreationStep = .selectEngine
    @State private var providerType: ProviderType = .kubePortForward
    @State private var name: String = ""
    @State private var serviceDescription: String = ""
    
    // Kubernetes Settings
    @State private var kubeConfigVM = KubeConfigViewModel()
    @State private var kubeNamespace: String = ""
    @State private var kubeContext: String = ""
    @State private var podPattern: String = ""
    @State private var kubeTargetType: KubeTargetType = .pod
    @State private var usePattern: Bool = true
    @FocusState private var isInlineYamlFocused: Bool
    @State private var isDisabled: Bool = false
    
    // Docker/Podman settings
    @State private var dockerYamlConfig: String = ""
    @State private var dockerInitialScript: String = ""
    @State private var podmanYamlConfig: String = ""
    @State private var podmanInitialScript: String = ""
    
    // Shell settings
    @State private var projectPath: String = ""
    @State private var runCommand: String = ""
    
    // SSH Settings
    @State private var sshHost: String = ""
    @State private var sshUser: String = ""
    @State private var sshPort: String = "22"
    
    // HTTP Health Check
    @State private var httpCheckUrl: String = ""
    @State private var httpCheckInterval: String = "5"
    
    // Public Tunnel
    @State private var tunnelType: String = "cloudflare"
    @State private var tunnelTargetUrl: String = "8080"
    @State private var ngrokAuthToken: String = ""
    
    // Process Monitor
    @State private var monitorProcessName: String = ""
    
    // Dynamic Ports
    @State private var temporaryPorts: [KumaPortMappingItem] = [KumaPortMappingItem()]
    
    var isFormValid: Bool {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        
        switch providerType {
        case .kubePortForward:
            if kubeConfigVM.isLoadingNamespaces { return false }
            let isKubeConfigValid: Bool
            if kubeConfigVM.showInlineNewConfigForm {
                isKubeConfigValid = !kubeConfigVM.newKubeConfigName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                                    !kubeConfigVM.newKubeConfigContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            } else {
                isKubeConfigValid = true
            }
            return isKubeConfigValid && !podPattern.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .docker:
            return !dockerYamlConfig.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .podman:
            return !podmanYamlConfig.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .shell:
            return !runCommand.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .ssh:
            return !sshHost.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .httpCheck:
            return !httpCheckUrl.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .tunnel:
            return !tunnelTargetUrl.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .processMonitor:
            return !monitorProcessName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                switch currentStep {
                case .selectEngine:
                    selectEngineStepView
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                case .fillDetails:
                    fillDetailsStepView
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .trailing).combined(with: .opacity)
                        ))
                }
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: currentStep)
            .frame(
                width: currentStep == .selectEngine ? 520 : FormSheetLayout.minWidth,
                height: currentStep == .selectEngine ? 440 : FormSheetLayout.minHeight
            )
            .onAppear {
                kubeConfigVM.loadConfigs()
            }
        }
    }
    
    private var selectEngineStepView: some View {
        VStack(spacing: 20) {
            VStack(spacing: 4) {
                Text("Select Provider Engine")
                    .font(.title3.weight(.bold))
                Text("Choose how this service will be configured on your Mac")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 24)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                engineCard(type: .kubePortForward, title: "Kubernetes", desc: "Port-forward service pods")
                engineCard(type: .docker, title: "Docker Compose", desc: "Docker desktop stack")
                engineCard(type: .podman, title: "Podman Compose", desc: "Podman compose engine")
                engineCard(type: .shell, title: "Shell Script", desc: "Local CLI shell daemon")
                engineCard(type: .ssh, title: "SSH Connection", desc: "Remote SSH host runner")
                engineCard(type: .httpCheck, title: "HTTP Health Check", desc: "Ping endpoint health")
                engineCard(type: .tunnel, title: "Public Tunnel", desc: "Cloudflare / Ngrok tunnel")
                engineCard(type: .processMonitor, title: "Process Monitor", desc: "Track OS process state")
            }
            .padding(.horizontal, 24)
            
            Spacer()
            
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                
                Spacer()
                
                Button("Continue") {
                    withAnimation {
                        currentStep = .fillDetails
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
    }
    
    @ViewBuilder
    private func engineCard(type: ProviderType, title: String, desc: String) -> some View {
        Button {
            providerType = type
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(type.gradient)
                        .frame(width: 32, height: 32)
                        .shadow(color: .black.opacity(0.06), radius: 1, y: 0.5)
                    
                    Image(systemName: type.icon)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary)
                    Text(desc)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(providerType == type ? Color.accentColor.opacity(0.08) : Color.primary.opacity(0.04))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        providerType == type ? Color.accentColor : Color.primary.opacity(0.06),
                        lineWidth: providerType == type ? 1.5 : 1
                    )
            }
        }
        .buttonStyle(.plain)
    }
    
    private var fillDetailsStepView: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header with back button to reselect engine
                    HStack(spacing: 10) {
                        Button {
                            withAnimation {
                                currentStep = .selectEngine
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.secondary)
                        }
                        .buttonStyle(.plain)
                        
                        Text("Service Details (\(providerType.name))")
                            .font(.title3.weight(.bold))
                    }
                    .padding(.top, 16)
                    
                    // 1. General Section
                    KumaFormSection(
                        icon: "info.circle",
                        title: "General",
                        subtitle: "Basic identification for this service."
                    ) {
                        VStack(alignment: .leading, spacing: 14) {
                            KumaTextField(
                                label: "Service Name",
                                value: $name,
                                placeholder: "e.g. Postgres"
                            )
                            
                            KumaTextField(
                                label: "Description (Optional)",
                                value: $serviceDescription,
                                placeholder: "Briefly explain what this service does..."
                            )
                        }
                    }
                    
                    // 2. Provider Engine Configuration
                    if providerType == .kubePortForward {
                        KubeConfigConnectionView(
                            viewModel: kubeConfigVM,
                            isInlineYamlFocused: $isInlineYamlFocused,
                            isLocked: false,
                            contextToTest: kubeContext,
                            onConfigChanged: {
                                kubeConfigVM.testConnection(context: kubeContext)
                            }
                        )
                        
                        KumaFormSection(
                            icon: "network",
                            title: "Cluster Connection",
                            subtitle: "Kubernetes context and namespace"
                        ) {
                            KubeConnectionSettingsView(
                                kubeNamespace: $kubeNamespace,
                                kubeContext: $kubeContext
                            )
                        }
                        .onChange(of: kubeConfigVM.selectedKubeConfigID) {
                            kubeConfigVM.testConnection(context: kubeContext)
                        }
                        
                        KumaFormSection(
                            icon: "scope",
                            title: "Target Resource",
                            subtitle: "Configure target Pod, Service, or Deployment"
                        ) {
                            KubeTargetSettingsView(
                                targetName: $podPattern,
                                targetType: $kubeTargetType,
                                usePattern: $usePattern
                            )
                        }
                    } else {
                        KumaFormSection(
                            icon: providerType.icon,
                            title: "\(providerType.name) Configuration",
                            subtitle: "Configuration settings"
                        ) {
                            VStack(alignment: .leading, spacing: 14) {
                                switch providerType {
                                case .kubePortForward:
                                    EmptyView()
                                    
                                case .docker:
                                    DockerComposeSettingsView(yamlConfig: $dockerYamlConfig)
                                    
                                case .podman:
                                    PodmanComposeSettingsView(yamlConfig: $podmanYamlConfig)
                                    
                                case .shell:
                                    ShellScriptSettingsView(runCommand: $runCommand, workingDirectory: $projectPath)
                                    
                                case .ssh:
                                    VStack(alignment: .leading, spacing: 14) {
                                        KumaTextField(label: "Host", value: $sshHost, placeholder: "192.168.1.100")
                                        KumaTextField(label: "User", value: $sshUser, placeholder: "root")
                                        KumaTextField(label: "Port", value: $sshPort, placeholder: "22")
                                    }
                                    
                                case .httpCheck:
                                    HealthCheckSettingsView(httpCheckUrl: $httpCheckUrl, httpCheckInterval: $httpCheckInterval)
                                    
                                case .tunnel:
                                    TunnelSettingsView(tunnelType: $tunnelType, tunnelTargetUrl: $tunnelTargetUrl, ngrokAuthToken: $ngrokAuthToken)
                                    
                                case .processMonitor:
                                    KumaTextField(label: "Process Name", value: $monitorProcessName, placeholder: "redis-server")
                                }
                            }
                        }
                    }
                    
                    // 3. Initial Script Section (Docker / Podman)
                    if providerType == .docker || providerType == .podman {
                        KumaFormSection(
                            icon: "scroll.fill",
                            title: "Initial Script",
                            subtitle: "Runs before container startup"
                        ) {
                            KumaCollapsibleScriptField(
                                label: "Startup Script",
                                value: providerType == .docker ? $dockerInitialScript : $podmanInitialScript,
                                placeholder: "e.g. echo 'Running migrations...'",
                                height: 100,
                                iconName: "terminal.fill"
                            )
                        }
                    }
                    
                    // 4. Port Mappings Section
                    if providerType == .kubePortForward || providerType == .ssh || providerType == .docker || providerType == .podman || providerType == .shell {
                        KumaFormSection(
                            icon: "arrow.left.arrow.right",
                            title: "Ports",
                            subtitle: "Local → Remote"
                        ) {
                            KumaPortMappingEditor(label: "", items: $temporaryPorts)
                        }
                    }
                    
                    // 5. Options Section
                    KumaFormSection(
                        icon: "gearshape",
                        title: "Options",
                        subtitle: nil
                    ) {
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle("Disabled", isOn: $isDisabled)
                                .toggleStyle(.switch)
                                .controlSize(.small)
                            Text("When disabled, this service will not be started automatically.")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
            
            Divider()
            
            // Bottom Action Bar
            HStack {
                Button("Back") {
                    withAnimation {
                        currentStep = .selectEngine
                    }
                }
                
                Spacer()
                
                Button("Cancel") { dismiss() }
                    .padding(.trailing, 8)
                
                Button("Create") {
                    let realPorts = temporaryPorts.compactMap { item -> PortMapping? in
                        guard let local = Int(item.local), let remote = Int(item.remote), local > 0, remote > 0 else { return nil }
                        return PortMapping(id: item.id, providerID: UUID(), localPort: local, remotePort: remote)
                    }
                    
                    let configIDToUse = providerType == .kubePortForward ? kubeConfigVM.selectedKubeConfigID : nil
                    let configToUse = providerType == .docker ? dockerYamlConfig : (providerType == .podman ? podmanYamlConfig : nil)
                    let initialScriptToUse = providerType == .docker ? dockerInitialScript : (providerType == .podman ? podmanInitialScript : nil)
                    
                    viewModel.addService(
                        name: name,
                        description: serviceDescription.isEmpty ? nil : serviceDescription,
                        providerType: providerType,
                        kubeConfigID: configIDToUse,
                        kubeContext: providerType == .kubePortForward ? kubeContext : nil,
                        kubeNamespace: providerType == .kubePortForward ? kubeNamespace : nil,
                        targetName: providerType == .kubePortForward ? podPattern : nil,
                        kubeTargetType: providerType == .kubePortForward ? kubeTargetType.rawValue : nil,
                        usePattern: providerType == .kubePortForward ? usePattern : nil,
                        yamlConfig: configToUse,
                        initialScript: initialScriptToUse,
                        runCommand: providerType == .shell ? runCommand : nil,
                        ports: realPorts,
                        workspaceID: workspaceID,
                        isDisabled: isDisabled,
                        workingDirectory: providerType == .shell ? projectPath : nil,
                        sshHost: providerType == .ssh ? sshHost : nil,
                        sshUser: providerType == .ssh ? sshUser : nil,
                        sshPort: providerType == .ssh ? Int(sshPort) : nil,
                        httpCheckUrl: providerType == .httpCheck ? httpCheckUrl : nil,
                        httpCheckInterval: providerType == .httpCheck ? Int(httpCheckInterval) : nil,
                        tunnelType: providerType == .tunnel ? tunnelType : nil,
                        tunnelTargetUrl: providerType == .tunnel ? tunnelTargetUrl : nil,
                        ngrokAuthToken: providerType == .tunnel ? ngrokAuthToken : nil,
                        monitorProcessName: providerType == .processMonitor ? monitorProcessName : nil
                    )
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isFormValid)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color(.windowBackgroundColor))
        }
    }
}
