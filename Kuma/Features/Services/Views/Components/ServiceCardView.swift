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
        }
    }
    
    // Icon indicating the engine/provider type
    private func providerIcon(for type: ProviderType) -> String {
        switch type {
        case .kubePortForward:
            return "network"
        case .docker:
            return "cube"
        case .podman:
            return "shippingbox"
        case .shell:
            return "terminal"
        }
    }
    
    private func brandBadgeColor(for type: ProviderType) -> (foreground: Color, background: Color) {
        switch type {
        case .kubePortForward:
            return (.blue, Color.blue.opacity(0.12))
        case .docker:
            return (.indigo, Color.indigo.opacity(0.12))
        case .podman:
            return (.purple, Color.purple.opacity(0.12))
        case .shell:
            return (.green, Color.green.opacity(0.12))
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            // Main Service Info Button Area
            Button {
                onSelect()
            } label: {
                HStack(spacing: 12) {
                    // Service Icon with Dynamic Status Indicator Badge
                    ZStack(alignment: .bottomTrailing) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(activeProvider?.type.gradient ?? LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 32, height: 32)
                                .shadow(color: Color.black.opacity(0.04), radius: 1, y: 0.5)
                            
                            Image(systemName: service.icon ?? (activeProvider?.type.icon ?? "cube"))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white)
                        }
                        
                        Circle()
                            .fill(statusColor)
                            .frame(width: 8, height: 8)
                            .overlay(
                                Circle()
                                    .stroke(Color(NSColor.windowBackgroundColor), lineWidth: 1.5)
                            )
                            .offset(x: 2, y: 2)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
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
                        
                        // Static Brand Badge (Clean macOS Native HIG way)
                        if let active = activeProvider {
                            HStack(spacing: 4) {
                                Image(systemName: providerIcon(for: active.type))
                                    .font(.system(size: 8))
                                Text(active.displayName)
                                    .font(.system(size: 8, weight: .bold))
                            }
                            .foregroundStyle(brandBadgeColor(for: active.type).foreground)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2.5)
                            .background(brandBadgeColor(for: active.type).background, in: Capsule())
                            .padding(.top, 2)
                        }
                    }
                    
                    Spacer(minLength: 8)
                    
                    // Elegant Native-like Toggle Action
                    Button(action: onToggle) {
                        ZStack {
                            Circle()
                                .fill(isHovered ? Color.primary.opacity(0.08) : Color.clear)
                                .frame(width: 28, height: 28)
                            
                            if isLoading {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: status == .running ? "stop.fill" : "play.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(status == .running ? .red : .green)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(service.isDisabled)
                    .help(status == .running ? "Stop Service" : "Start Service")
                }
                
                // Port Mappings and Status Footprint (No heavy divider)
                if !portMappings.isEmpty || status != .stopped {
                    HStack(spacing: 6) {
                        if !portMappings.isEmpty {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: 9))
                                .foregroundStyle(.tertiary)
                            
                            // Pro UX: Clickable Port Chips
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
                    .padding(.top, 4)
                }
            }
            .padding(14)
            .background(.regularMaterial) // Apple Way: Transparent Sidebar-like frosted material
            .background(Color.primary.opacity(isHovered ? 0.02 : 0.0)) // Subtle dark overlay on hover
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        isSelected ? Color.accentColor.opacity(0.8) : (isHovered ? Color.primary.opacity(0.15) : Color.primary.opacity(0.06)),
                        lineWidth: isSelected ? 2 : 1
                    )
            }
            .shadow(color: .black.opacity(isSelected ? 0.05 : 0.02), radius: isSelected ? 6 : 2, y: 1)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

