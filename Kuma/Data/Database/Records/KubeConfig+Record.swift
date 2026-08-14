import Foundation
@preconcurrency import GRDB

extension KubeConfig: FetchableRecord, TableRecord, PersistableRecord {
    public static let databaseTableName = "kube_config"
    
    public nonisolated init(row: Row) throws {
        id = row["id"]
        name = row["name"]
        
        // Decrypt AES-256-GCM ciphertext data in-memory via SecretBox
        if let decrypted = SecretBox.shared.decrypt(row["configContentEncrypted"]) {
            configContent = decrypted
        } else if let legacyPlaintext: String = row["configContent"] {
            configContent = legacyPlaintext
        } else {
            configContent = ""
        }
        
        createdAt = row["createdAt"]
        updatedAt = row["updatedAt"]
    }
    
    public nonisolated func encode(to container: inout PersistenceContainer) throws {
        container["id"] = id
        container["name"] = name
        
        // Encrypt YAML config string into AES-256-GCM ciphertext data via SecretBox
        container["configContentEncrypted"] = SecretBox.shared.encrypt(configContent)
        
        container["createdAt"] = createdAt
        container["updatedAt"] = updatedAt
    }
}
