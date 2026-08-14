import Foundation

public struct WorkspaceExportPayload: Codable, Sendable {
    public struct ServiceExport: Codable, Sendable {
        public let name: String
        public let description: String?
        public let isDisabled: Bool
        public let providers: [ProviderExport]
        
        public init(name: String, description: String?, isDisabled: Bool, providers: [ProviderExport]) {
            self.name = name
            self.description = description
            self.isDisabled = isDisabled
            self.providers = providers
        }
    }
    
    public struct ProviderExport: Codable, Sendable {
        public let type: String
        public let label: String?
        public let kubeContext: String?
        public let kubeNamespace: String?
        public let targetName: String?
        public let yamlConfig: String?
        public let initialScript: String?
        public let runCommand: String?
        public let workingDirectory: String?
        public let sshHost: String?
        public let sshUser: String?
        public let sshPort: Int?
        public let sshKeyPath: String?
        public let sshPassword: String?
        public let ports: [PortMappingExport]
        
        public init(
            type: String,
            label: String?,
            kubeContext: String?,
            kubeNamespace: String?,
            targetName: String?,
            yamlConfig: String?,
            initialScript: String?,
            runCommand: String?,
            workingDirectory: String?,
            sshHost: String?,
            sshUser: String?,
            sshPort: Int?,
            sshKeyPath: String?,
            sshPassword: String?,
            ports: [PortMappingExport]
        ) {
            self.type = type
            self.label = label
            self.kubeContext = kubeContext
            self.kubeNamespace = kubeNamespace
            self.targetName = targetName
            self.yamlConfig = yamlConfig
            self.initialScript = initialScript
            self.runCommand = runCommand
            self.workingDirectory = workingDirectory
            self.sshHost = sshHost
            self.sshUser = sshUser
            self.sshPort = sshPort
            self.sshKeyPath = sshKeyPath
            self.sshPassword = sshPassword
            self.ports = ports
        }
    }
    
    public struct PortMappingExport: Codable, Sendable {
        public let localPort: Int
        public let remotePort: Int
        
        public init(localPort: Int, remotePort: Int) {
            self.localPort = localPort
            self.remotePort = remotePort
        }
    }
    
    public let services: [ServiceExport]
    
    public init(services: [ServiceExport]) {
        self.services = services
    }
}
