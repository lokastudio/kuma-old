import SwiftUI
import AppKit

struct ServiceCardView: View {
    let service: Service
    let activeProvider: Provider?
    let portMappings: [PortMapping]
    let isSelected: Bool
    let status: ServiceState
    let isLoading: Bool
    
    var onToggle: () -> Void
    var onSelect: () -> Void
    
    @State private var isHovered = false
    @State private var isPortHovered: [Int: Bool] = [:]
    
    // Status colors following standard Apple design guidelines
    private var statusColor: Color {
        switch status {
        case .running:    return .green
        case .starting:   return .blue
        case .stopping:   return .orange
        case .error:      return .red
        case .stopped:    return .secondary
        }
    }
    
    private var statusText: String {
        switch status {
        case .running:    return "Running"
        case .starting:   return "Starting"
        case .stopping:   return "Stopping"
        case .error:      return "Error"
        case .stopped:    return "Stopped"
        }
    }
    
    // Dynamic description based on active provider configuration
    private var serviceDescription: String {
        guard let provider = activeProvider else { return "No configuration provider" }
        switch provider.type {
        case .kubePortForward:
            let ns = provider.kubeNamespace ?? "default"
            let pattern = provider.targetName ?? ".*"
            return "k8s: \(ns) / \(pattern)"
        case .docker:
            return "Docker: \(provider.yamlConfig ?? "docker-compose.yml")"
        case .podman:
            return "Podman: \(provider.yamlConfig ?? "podman-compose.yml")"
        case .shell:
            return provider.runCommand ?? "Shell script"
        case .ssh:
            let user = provider.sshUser ?? "root"
            let host = provider.sshHost ?? "localhost"
            let port = provider.sshPort ?? 22
            return "SSH: \(user)@\(host):\(port)"
        case .httpCheck:
            return "HTTP: \(provider.httpCheckUrl ?? "http://localhost:8080")"
        case .tunnel:
            let engine = (provider.tunnelType ?? "cloudflare").capitalized
            let target = provider.tunnelTargetUrl ?? "8080"
            return "\(engine) Tunnel -> \(target)"
        case .processMonitor:
            return "Monitor: \(provider.monitorProcessName ?? "process")"
        }
    }
    
    // Icon indicating the engine/provider type
    private func providerIcon(for type: ProviderType) -> String {
        type.icon
    }
    
    private func providerGradient(for type: ProviderType) -> LinearGradient {
        type.gradient
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                // Service Icon
                let providerType = activeProvider?.type ?? .kubePortForward
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(providerGradient(for: providerType))
                        .frame(width: 34, height: 34)
                        .shadow(color: Color.black.opacity(0.04), radius: 1, y: 0.5)
                    
                    Image(systemName: providerIcon(for: providerType))
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white)
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(service.name)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(service.isDisabled ? .secondary : .primary)
                            .lineLimit(1)
                        
                        if service.isDisabled {
                            Text("Disabled")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Color.secondary.opacity(0.15), in: Capsule())
                        }
                    }
                    
                    // Universal Dynamic Detail Label
                    Text(serviceDescription)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    
                    // Feature Badges (Health Check, Tunnel, Process Monitor)
                    if let active = activeProvider {
                        let hasHealth = active.httpCheckUrl?.trimmingCharacters(in: .whitespaces).isEmpty == false
                        let hasTunnel = active.tunnelType?.trimmingCharacters(in: .whitespaces).isEmpty == false
                        let hasProc = active.monitorProcessName?.trimmingCharacters(in: .whitespaces).isEmpty == false
                        
                        if hasHealth || hasTunnel || hasProc {
                            HStack(spacing: 4) {
                                // HTTP Health Check Badge
                                if let url = active.httpCheckUrl, !url.trimmingCharacters(in: .whitespaces).isEmpty {
                                    HStack(spacing: 3) {
                                        Image(systemName: "heart.fill")
                                            .font(.system(size: 7))
                                        Text("HTTP Check")
                                            .font(.system(size: 8, weight: .bold))
                                    }
                                    .foregroundStyle(Color.red)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.red.opacity(0.1), in: Capsule())
                                }
                                
                                // Public Tunnel Badge
                                if let tunnel = active.tunnelType, !tunnel.trimmingCharacters(in: .whitespaces).isEmpty {
                                    HStack(spacing: 3) {
                                        Image(systemName: tunnel == "cloudflare" ? "cloud.bolt.fill" : "globe")
                                            .font(.system(size: 7))
                                        Text(tunnel == "cloudflare" ? "Cloudflare" : "Ngrok")
                                            .font(.system(size: 8, weight: .bold))
                                    }
                                    .foregroundStyle(Color.orange)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.orange.opacity(0.12), in: Capsule())
                                }
                                
                                // Process Monitor Badge
                                if let proc = active.monitorProcessName, !proc.trimmingCharacters(in: .whitespaces).isEmpty {
                                    HStack(spacing: 3) {
                                        Image(systemName: "cpu")
                                            .font(.system(size: 7))
                                        Text(proc)
                                            .font(.system(size: 8, weight: .bold))
                                    }
                                    .foregroundStyle(Color.purple)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.purple.opacity(0.1), in: Capsule())
                                }
                            }
                            .padding(.top, 2)
                        }
                    }
                }
                
                Spacer(minLength: 8)
                
                // Native macOS Toggle Switch
                if service.isDisabled {
                    Image(systemName: "lock.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.tertiary)
                        .accessibilityLabel("Service disabled")
                } else {
                    let isOnBinding = Binding<Bool>(
                        get: { status == .running || status == .starting },
                        set: { _ in onToggle() }
                    )
                    Toggle("Toggle Service State", isOn: isOnBinding)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .labelsHidden()
                        .disabled(isLoading || status == .starting || status == .stopping)
                        .help(status == .running ? "Stop Service" : "Start Service")
                        .accessibilityLabel(status == .running ? "Stop \(service.name)" : "Start \(service.name)")
                        .accessibilityHint("Toggles execution state of \(service.name)")
                }
            }
            
            // Port Mappings and Status Footprint
            if !portMappings.isEmpty || status != .stopped {
                HStack(spacing: 6) {
                    if !portMappings.isEmpty {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                        
                        // Clickable Port Chips
                        HStack(spacing: 4) {
                            ForEach(portMappings) { mapping in
                                let port = mapping.localPort
                                Button {
                                    if let url = URL(string: "http://localhost:\(port)") {
                                        NSWorkspace.shared.open(url)
                                    }
                                } label: {
                                    HStack(spacing: 3) {
                                        Text("\(port)")
                                            .font(.system(size: 10, design: .monospaced))
                                        if isPortHovered[port] == true {
                                            Image(systemName: "link")
                                                .font(.system(size: 8))
                                        }
                                    }
                                    .foregroundStyle(isPortHovered[port] == true ? Color.accentColor : Color.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(isPortHovered[port] == true ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 4))
                                }
                                .buttonStyle(.plain)
                                .onHover { hovering in
                                    isPortHovered[port] = hovering
                                }
                                .help("Open http://localhost:\(port) in browser")
                            }
                        }
                    }
                    
                    Spacer()
                    
                    StatusPillView(
                        text: statusText,
                        color: statusColor,
                        showDot: true,
                        isGlowing: status == .running
                    )
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial)
        .background(Color.primary.opacity(isHovered ? 0.02 : 0.0))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    isSelected ? Color.accentColor.opacity(0.8) : (isHovered ? Color.primary.opacity(0.15) : Color.primary.opacity(0.06)),
                    lineWidth: isSelected ? 2 : 1
                )
        }
        .shadow(color: .black.opacity(isSelected ? 0.05 : 0.02), radius: isSelected ? 6 : 2, y: 1)
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture {
            onSelect()
        }
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}
