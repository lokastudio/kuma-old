import Foundation
@preconcurrency import GRDB

extension Provider: FetchableRecord, TableRecord, PersistableRecord {
    public static let databaseTableName = "provider"
    
    public nonisolated init(row: Row) throws {
        id = row["id"]
        serviceID = row["serviceID"]
        type = ProviderType(rawValue: row["type"]) ?? .shell
        label = row["label"]
        kubeConfigID = row["kubeConfigID"]
        kubeContext = row["kubeContext"]
        kubeNamespace = row["kubeNamespace"]
        targetName = row["targetName"]
        kubeTargetType = row["kubeTargetType"]
        usePattern = row["usePattern"]
        yamlConfig = row["yamlConfig"]
        initialScript = row["initialScript"]
        runCommand = row["runCommand"]
        workingDirectory = row["workingDirectory"]
        
        // Decrypt AES-256-GCM ciphertext data in-memory via SecretBox
        sshPassword = SecretBox.shared.decrypt(row["sshPasswordEncrypted"])
        
        httpCheckUrl = row["httpCheckUrl"]
        httpCheckInterval = row["httpCheckInterval"]
        tunnelType = row["tunnelType"]
        tunnelTargetUrl = row["tunnelTargetUrl"]
        
        // Decrypt AES-256-GCM ciphertext data in-memory via SecretBox
        ngrokAuthToken = SecretBox.shared.decrypt(row["ngrokAuthTokenEncrypted"])
        
        monitorProcessName = row["monitorProcessName"]
        monitorInterval = row["monitorInterval"]
        createdAt = row["createdAt"]
        updatedAt = row["updatedAt"]
    }
    
    public nonisolated func encode(to container: inout PersistenceContainer) throws {
        container["id"] = id
        container["serviceID"] = serviceID
        container["type"] = type.rawValue
        container["label"] = label
        container["kubeConfigID"] = kubeConfigID
        container["kubeContext"] = kubeContext
        container["kubeNamespace"] = kubeNamespace
        container["targetName"] = targetName
        container["kubeTargetType"] = kubeTargetType
        container["usePattern"] = usePattern
        container["yamlConfig"] = yamlConfig
        container["initialScript"] = initialScript
        container["runCommand"] = runCommand
        container["workingDirectory"] = workingDirectory
        container["httpCheckUrl"] = httpCheckUrl
        container["httpCheckInterval"] = httpCheckInterval
        container["tunnelType"] = tunnelType
        container["tunnelTargetUrl"] = tunnelTargetUrl
        
        // Encrypt secret string into AES-256-GCM ciphertext data via SecretBox
        container["sshPasswordEncrypted"] = SecretBox.shared.encrypt(sshPassword)
        container["ngrokAuthTokenEncrypted"] = SecretBox.shared.encrypt(ngrokAuthToken)
        
        container["monitorProcessName"] = monitorProcessName
        container["monitorInterval"] = monitorInterval
        container["createdAt"] = createdAt
        container["updatedAt"] = updatedAt
    }
}
