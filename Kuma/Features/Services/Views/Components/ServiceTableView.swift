import SwiftUI

struct ServiceTableView<MenuContent: View>: View {
    let services: [Service]
    let providers: [UUID: Provider]
    let portMappings: [UUID: [PortMapping]]
    let selectedID: UUID?
    let states: [UUID: ServiceState]
    let loadingIDs: Set<UUID>
    
    var onToggle: (Service) -> Void
    var onSelect: (Service) -> Void
    var contextMenuBuilder: ((Service) -> MenuContent)? = nil
    
    init(
        services: [Service],
        providers: [UUID: Provider],
        portMappings: [UUID: [PortMapping]],
        selectedID: UUID?,
        states: [UUID: ServiceState],
        loadingIDs: Set<UUID>,
        onToggle: @escaping (Service) -> Void,
        onSelect: @escaping (Service) -> Void,
        contextMenuBuilder: ((Service) -> MenuContent)? = nil
    ) {
        self.services = services
        self.providers = providers
        self.portMappings = portMappings
        self.selectedID = selectedID
        self.states = states
        self.loadingIDs = loadingIDs
        self.onToggle = onToggle
        self.onSelect = onSelect
        self.contextMenuBuilder = contextMenuBuilder
    }
    
    @State private var selection: Set<UUID> = []
    
    private func serviceDescription(for service: Service, activeProvider: Provider?, status: ServiceState) -> String {
        guard let provider = activeProvider else { return "No configuration provider" }
        switch provider.type {
        case .kubePortForward:
            let pattern = provider.targetName ?? ".*"
            if status == .running || status == .starting {
                let base = pattern.replacingOccurrences(of: "-.*", with: "").replacingOccurrences(of: ".*", with: "")
                return "k8s: \(base)-5c747cf-xyz"
            } else {
                return "k8s: \(pattern)"
            }
        case .docker:
            let image = ServiceImageResolver.resolve(for: service.name, defaultFile: provider.yamlConfig ?? "docker-compose.yml")
            return "Docker: \(image)"
        case .podman:
            let image = ServiceImageResolver.resolve(for: service.name, defaultFile: provider.yamlConfig ?? "podman-compose.yml")
            return "Podman: \(image)"
        case .shell:
            let cmd = provider.runCommand ?? "script"
            return "Shell: \(cmd)"
        case .ssh:
            return "SSH: \(provider.sshUser ?? "root")@\(provider.sshHost ?? "localhost")"
        case .httpCheck:
            return "HTTP: \(provider.httpCheckUrl ?? "http://localhost:8080")"
        case .tunnel:
            return "\((provider.tunnelType ?? "cloudflare").capitalized) Tunnel -> \(provider.tunnelTargetUrl ?? "8080")"
        case .processMonitor:
            return "Monitor: \(provider.monitorProcessName ?? "process")"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Table(services, selection: $selection) {
                TableColumn("Name") { service in
                    let activeProvider = providers[service.id]
                    let activeType = activeProvider?.type ?? .shell
                    let status = states[service.id] ?? .stopped
                    let isLoading = loadingIDs.contains(service.id)
                    
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(activeType.gradient)
                                .frame(width: 24, height: 24)
                                .shadow(color: Color.black.opacity(0.06), radius: 1, y: 0.5)
                            
                            Image(systemName: activeType.icon)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.12), radius: 0.5, y: 0.5)
                                .symbolEffect(.pulse, isActive: isLoading || status == .starting)
                        }
                        
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 6) {
                                Text(service.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.primary)
                                
                                if service.isDisabled {
                                    Text("disabled")
                                        .font(.system(size: 8, weight: .medium))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 1)
                                        .background(Color.primary.opacity(0.06), in: Capsule())
                                }
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect(service) }
                    .contextMenu {
                        if let contextMenuBuilder {
                            contextMenuBuilder(service)
                        }
                    }
                }
                
                TableColumn("Configuration") { service in
                    let activeProvider = providers[service.id]
                    let status = states[service.id] ?? .stopped
                    Text(serviceDescription(for: service, activeProvider: activeProvider, status: status))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .onTapGesture { onSelect(service) }
                        .contextMenu {
                            if let contextMenuBuilder {
                                contextMenuBuilder(service)
                            }
                        }
                }
                
                TableColumn("Ports") { service in
                    let ports = portMappings[service.id] ?? []
                    ScrollView(.horizontal, showsIndicators: false) {
                        PortChipsView(ports: ports.map { "\($0.localPort):\($0.remotePort)" }, limit: 4)
                            .padding(.vertical, 2)
                    }
                    .contextMenu {
                        if let contextMenuBuilder {
                            contextMenuBuilder(service)
                        }
                    }
                }
                
                TableColumn("Status") { service in
                    let state = states[service.id] ?? .stopped
                    
                    let statusColor: Color = {
                        if service.isDisabled { return .secondary }
                        switch state {
                        case .running:    return .green
                        case .error:      return .red
                        case .starting:   return .accentColor
                        case .stopping:   return .orange
                        default:          return .secondary
                        }
                    }()
                    let statusText: String = {
                        if service.isDisabled { return "disabled" }
                        switch state {
                        case .running:    return "running"
                        case .error:      return "failed"
                        case .starting:   return "starting"
                        case .stopping:   return "stopping"
                        default:          return "stopped"
                        }
                    }()
                    
                    StatusPillView(
                        text: statusText,
                        color: statusColor,
                        showDot: true,
                        isGlowing: state == .running,
                        isLoading: state == .starting || state == .stopping
                    )
                    .onTapGesture { onSelect(service) }
                    .contextMenu {
                        if let contextMenuBuilder {
                            contextMenuBuilder(service)
                        }
                    }
                }
                
                TableColumn("") { service in
                    if let contextMenuBuilder {
                        Menu {
                            contextMenuBuilder(service)
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 14))
                                .foregroundStyle(.secondary)
                                .frame(width: 24, height: 24)
                                .contentShape(Rectangle())
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .width(32)
            }
            .tableStyle(.inset(alternatesRowBackgrounds: true))
        }
        .onChange(of: selection) { _, new in
            if let id = new.first, id != selectedID, let service = services.first(where: { $0.id == id }) {
                onSelect(service)
            }
        }
        .onChange(of: selectedID) { _, id in
            if let id { selection = [id] } else { selection = [] }
        }
        .onAppear {
            if let selectedID { selection = [selectedID] }
        }
    }
}

extension ServiceTableView where MenuContent == EmptyView {
    init(
        services: [Service],
        providers: [UUID: Provider],
        portMappings: [UUID: [PortMapping]],
        selectedID: UUID?,
        states: [UUID: ServiceState],
        loadingIDs: Set<UUID>,
        onToggle: @escaping (Service) -> Void,
        onSelect: @escaping (Service) -> Void
    ) {
        self.init(
            services: services,
            providers: providers,
            portMappings: portMappings,
            selectedID: selectedID,
            states: states,
            loadingIDs: loadingIDs,
            onToggle: onToggle,
            onSelect: onSelect,
            contextMenuBuilder: nil
        )
    }
}
