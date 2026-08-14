import Foundation
import SwiftUI

public enum ProviderType: String, Codable, CaseIterable, Hashable {
    case kubePortForward = "kube_port_forward"
    case docker = "docker"
    case podman = "podman"
    case shell = "shell"
    
    /// Canonical display name for this provider type
    public var name: String {
        switch self {
        case .kubePortForward: return "Kubernetes Port-Forward"
        case .docker:          return "Docker Compose"
        case .podman:          return "Podman Compose"
        case .shell:           return "Shell Script"
        }
    }
    
    public var icon: String {
        switch self {
        case .kubePortForward: return "shippingbox"
        case .docker:          return "cube"
        case .podman:          return "square.stack.3d.up"
        case .shell:           return "terminal"
        }
    }
    
    public var color: Color {
        switch self {
        case .kubePortForward: return Color.blue
        case .docker:          return Color.cyan
        case .podman:          return Color.purple
        case .shell:           return Color.orange
        }
    }
    
    public var gradient: LinearGradient {
        switch self {
        case .kubePortForward:
            return LinearGradient(colors: [Color.blue, Color.cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .docker:
            return LinearGradient(colors: [Color.cyan, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .podman:
            return LinearGradient(colors: [Color.purple, Color.indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .shell:
            return LinearGradient(colors: [Color.orange, Color.red], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
