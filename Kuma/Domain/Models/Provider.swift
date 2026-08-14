import Foundation

public struct Provider: Identifiable, Codable, Sendable, Equatable, Hashable {
    public var id: UUID
    public var serviceID: UUID
    public var type: ProviderType
    public var label: String?
    
    // Kube Port Forward
    public var kubeConfigID: UUID?
    public var kubeContext: String?
    public var kubeNamespace: String?
    public var targetName: String?
    public var kubeTargetType: String?
    public var usePattern: Bool?
    
    // Docker / Podman / Compose
    public var yamlConfig: String?
    public var initialScript: String?
    
    // Shell
    public var runCommand: String?
    public var workingDirectory: String?
    
    // SSH
    public var sshHost: String?
    public var sshUser: String?
    public var sshPort: Int?
    public var sshKeyPath: String?
    public var sshPassword: String?
    
    // Health Check & Tunnel
    public var httpCheckUrl: String?
    public var httpCheckInterval: Int?
    public var tunnelType: String?
    public var tunnelTargetUrl: String?
    public var ngrokAuthToken: String?
    
    // Process Monitor
    public var monitorProcessName: String?
    public var monitorInterval: Int?
    
    public var createdAt: Date
    public var updatedAt: Date
    
    public var displayName: String {
        if let label, !label.trimmingCharacters(in: .whitespaces).isEmpty {
            return label
        }
        return type.name
    }
}
