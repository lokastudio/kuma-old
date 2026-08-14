import Foundation
import GRDB

struct KeychainMigrationService: Sendable {
    nonisolated static func migrateSecretsToKeychain(db: Database) throws {
        // 1. Migrate provider secrets
        let providerCols = try db.columns(in: "provider").map(\.name)
        if providerCols.contains("sshPasswordEncrypted") {
            let sql = "SELECT id FROM provider WHERE sshPasswordEncrypted IS NULL OR ngrokAuthTokenEncrypted IS NULL"
            if let rows = try? Row.fetchAll(db, sql: sql), !rows.isEmpty {
                for row in rows {
                    let providerID: UUID?
                    if let uuid: UUID = row["id"] {
                        providerID = uuid
                    } else if let idString: String = row["id"], let uuid = UUID(uuidString: idString) {
                        providerID = uuid
                    } else {
                        providerID = nil
                    }
                    guard let providerID else { continue }
                    
                    // Read legacy Keychain item if present
                    if let oldPass = KeychainHelper.shared.read(key: "provider.\(providerID).sshPassword") {
                        let encData = SecretBox.shared.encrypt(oldPass)
                        try? db.execute(sql: "UPDATE provider SET sshPasswordEncrypted = ? WHERE id = ?", arguments: [encData, row["id"]])
                        KeychainHelper.shared.delete(key: "provider.\(providerID).sshPassword")
                    }
                    
                    if let oldToken = KeychainHelper.shared.read(key: "provider.\(providerID).ngrokAuthToken") {
                        let encData = SecretBox.shared.encrypt(oldToken)
                        try? db.execute(sql: "UPDATE provider SET ngrokAuthTokenEncrypted = ? WHERE id = ?", arguments: [encData, row["id"]])
                        KeychainHelper.shared.delete(key: "provider.\(providerID).ngrokAuthToken")
                    }
                }
            }
        }
        
        // 2. Migrate kube_config secrets
        let kubeCols = try db.columns(in: "kube_config").map(\.name)
        if kubeCols.contains("configContentEncrypted") {
            let sql = "SELECT id FROM kube_config WHERE configContentEncrypted IS NULL"
            if let rows = try? Row.fetchAll(db, sql: sql), !rows.isEmpty {
                for row in rows {
                    let kubeConfigID: UUID?
                    if let uuid: UUID = row["id"] {
                        kubeConfigID = uuid
                    } else if let idString: String = row["id"], let uuid = UUID(uuidString: idString) {
                        kubeConfigID = uuid
                    } else {
                        kubeConfigID = nil
                    }
                    guard let kubeConfigID else { continue }
                    
                    if let oldContent = KeychainHelper.shared.read(key: "kubeconfig.\(kubeConfigID).configContent") {
                        let encData = SecretBox.shared.encrypt(oldContent)
                        try? db.execute(sql: "UPDATE kube_config SET configContentEncrypted = ? WHERE id = ?", arguments: [encData, row["id"]])
                        KeychainHelper.shared.delete(key: "kubeconfig.\(kubeConfigID).configContent")
                    }
                }
            }
        }
    }
    
    nonisolated static func migrateSecretsToKeychain(dbQueue: DatabaseQueue) {
        let migrationKey = "hasMigratedLegacySecretsToKeychainV2"
        guard !UserDefaults.standard.bool(forKey: migrationKey) else {
            return
        }
        
        do {
            try dbQueue.write { db in
                try migrateSecretsToKeychain(db: db)
            }
            UserDefaults.standard.set(true, forKey: migrationKey)
        } catch {
            print("[KeychainMigrationService] Migration warning: \(error.localizedDescription)")
        }
    }
}
