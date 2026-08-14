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
    @FocusState private var isInlineYamlFocused: Bool
    @State private var isDisabled: Bool = false
    
    // Docker/Podman settings
    @State private var dockerYamlConfig: String = ""
    @State private var podmanYamlConfig: String = ""
    
    // Shell settings
    @State private var projectPath: String = ""
    @State private var runCommand: String = ""
    
    // Dynamic Ports
    @State private var temporaryPorts: [PortMappingDraft] = [PortMappingDraft()]
    
    struct PortMappingDraft: Identifiable, Equatable {
        let id = UUID()
        var localPort: String = ""
        var remotePort: String = ""
        
        var isValid: Bool {
            guard let local = Int(localPort), let remote = Int(remotePort) else { return false }
            return local > 0 && local <= 65535 && remote > 0 && remote <= 65535
        }
    }
    
    var isFormValid: Bool {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        
        switch providerType {
        case .kubePortForward:
            guard temporaryPorts.allSatisfy(\.isValid) else { return false }
            if kubeConfigVM.isLoadingNamespaces { return false }
            let isKubeConfigValid: Bool
            if kubeConfigVM.showInlineNewConfigForm {
                isKubeConfigValid = !kubeConfigVM.newKubeConfigName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                                    !kubeConfigVM.newKubeConfigContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            } else {
                isKubeConfigValid = kubeConfigVM.selectedKubeConfigID != nil
            }
            return isKubeConfigValid && !podPattern.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .docker:
            return !dockerYamlConfig.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .podman:
            return !podmanYamlConfig.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .shell:
            return !runCommand.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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
                width: currentStep == .selectEngine ? 480 : FormSheetLayout.minWidth,
                height: currentStep == .selectEngine ? 300 : FormSheetLayout.minHeight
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
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                engineCard(type: .kubePortForward, title: "Kubernetes", desc: "Port-forward service pods")
                engineCard(type: .docker, title: "Docker Compose", desc: "Docker desktop stack")
                engineCard(type: .podman, title: "Podman Compose", desc: "Podman compose engine")
                engineCard(type: .shell, title: "Shell Script", desc: "Local CLI shell daemon")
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
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(providerType == type ? Color.accentColor.opacity(0.08) : Color.primary.opacity(0.04))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        providerType == type ? Color.accentColor : Color.primary.opacity(0.06),
                        lineWidth: providerType == type ? 1.5 : 0.5
                    )
            }
        }
        .buttonStyle(.plain)
    }
    
    private var fillDetailsStepView: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    KumaFormSection(icon: "tag.fill", title: "Service", subtitle: "Basic information") {
                        VStack(alignment: .leading, spacing: 14) {
                            KumaTextField(label: "Name", value: $name, placeholder: "PostgreSQL")
                            KumaTextAreaField(label: "Description", value: $serviceDescription, placeholder: "Database connection for staging environment")
                        }
                    }
                    
                    if providerType == .kubePortForward {
                        KubeConfigConnectionView(
                            viewModel: kubeConfigVM,
                            isInlineYamlFocused: $isInlineYamlFocused,
                            isLocked: false,
                            contextToTest: kubeContext,
                            onConfigChanged: {}
                        )
                    }
                    
                    KumaFormSection(
                        icon: providerType.icon,
                        title: providerType == .kubePortForward ? "Connection" : ((providerType == .docker || providerType == .podman) ? "Config" : "\(providerType.name) Configuration"),
                        subtitle: providerType == .kubePortForward ? "Pod connection details" : ((providerType == .docker || providerType == .podman) ? "YAML compose content" : "Provider settings")
                    ) {
                        VStack(alignment: .leading, spacing: 14) {
                            switch providerType {
                            case .kubePortForward:
                                ConnectionSettingsView(
                                    podPattern: $podPattern,
                                    kubeNamespace: $kubeNamespace,
                                    kubeContext: $kubeContext
                                )
                                
                            case .docker:
                                DockerComposeSettingsView(yamlConfig: $dockerYamlConfig)
                                
                            case .podman:
                                PodmanComposeSettingsView(yamlConfig: $podmanYamlConfig)
                                
                            case .shell:
                                ShellScriptSettingsView(runCommand: $runCommand, workingDirectory: $projectPath)
                            }
                        }
                    }
                    .onChange(of: kubeConfigVM.selectedKubeConfigID) {
                        kubeConfigVM.testConnection(context: kubeContext)
                    }
                    
                    if providerType == .kubePortForward {
                        KumaFormSection(
                            icon: "arrow.left.arrow.right",
                            title: "Ports",
                            subtitle: "Local → remote"
                        ) {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(Array(temporaryPorts.enumerated()), id: \.element.id) { index, port in
                                    HStack(spacing: 10) {
                                        TextField("Local", text: Binding(
                                            get: { temporaryPorts[index].localPort },
                                            set: { temporaryPorts[index].localPort = $0 }
                                        ))
                                        .textFieldStyle(.plain)
                                        .multilineTextAlignment(.center)
                                        .frame(minWidth: 80)
                                        .padding(.vertical, 8)
                                        .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                                        
                                        Image(systemName: "arrow.right")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.tertiary)
                                        
                                        TextField("Remote", text: Binding(
                                            get: { temporaryPorts[index].remotePort },
                                            set: { temporaryPorts[index].remotePort = $0 }
                                        ))
                                        .textFieldStyle(.plain)
                                        .multilineTextAlignment(.center)
                                        .frame(minWidth: 80)
                                        .padding(.vertical, 8)
                                        .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                                        
                                        if temporaryPorts.count > 1 {
                                            Button {
                                                temporaryPorts.remove(at: index)
                                            } label: {
                                                Image(systemName: "minus.circle.fill")
                                                    .font(.body)
                                                    .foregroundStyle(.red.opacity(0.8))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                
                                Button {
                                    temporaryPorts.append(PortMappingDraft())
                                } label: {
                                    Label("Add port pair", systemImage: "plus.circle.fill")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(Color.accentColor)
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 4)
                                
                                let hasAnyInput = temporaryPorts.contains { !$0.localPort.isEmpty || !$0.remotePort.isEmpty }
                                if hasAnyInput && !temporaryPorts.allSatisfy(\.isValid) {
                                    Text("Enter numbers 1–65535 for each port")
                                        .font(.caption)
                                        .foregroundStyle(.red)
                                }
                            }
                        }
                    }
                    
                    KumaFormSection(
                        icon: "gearshape",
                        title: "Options",
                        subtitle: nil
                    ) {
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle("Disabled", isOn: $isDisabled)
                                .toggleStyle(.checkbox)
                                .help("When disabled, this service is excluded from starting and cannot be run.")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(20)
            }
            
            Divider()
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
                    let realPorts = temporaryPorts.compactMap { draft -> PortMapping? in
                        guard let local = Int(draft.localPort), let remote = Int(draft.remotePort) else { return nil }
                        return PortMapping(id: UUID(), providerID: UUID(), localPort: local, remotePort: remote)
                    }
                    
                    let configIDToUse = providerType == .kubePortForward ? kubeConfigVM.selectedKubeConfigID : nil
                    let configToUse = providerType == .docker ? dockerYamlConfig : (providerType == .podman ? podmanYamlConfig : nil)
                    
                    viewModel.addService(
                        name: name,
                        description: serviceDescription.isEmpty ? nil : serviceDescription,
                        providerType: providerType,
                        kubeConfigID: configIDToUse,
                        kubeContext: providerType == .kubePortForward ? kubeContext : nil,
                        kubeNamespace: providerType == .kubePortForward ? kubeNamespace : nil,
                        targetName: providerType == .kubePortForward ? podPattern : nil,
                        yamlConfig: configToUse,
                        runCommand: providerType == .shell ? runCommand : nil,
                        ports: realPorts,
                        workspaceID: workspaceID,
                        isDisabled: isDisabled,
                        workingDirectory: providerType == .shell ? projectPath : nil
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

struct FlowLayout: Layout {
    var spacing: CGFloat
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        var width: CGFloat = proposal.width ?? 0
        if width == 0 { width = 300 }
        
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        
        for size in sizes {
            if currentX + size.width > width {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: width, height: currentY + lineHeight)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX: CGFloat = bounds.minX
        var currentY: CGFloat = bounds.minY
        var lineHeight: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: currentX, y: currentY), proposal: ProposedViewSize(size))
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
