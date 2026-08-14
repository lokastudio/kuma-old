import Foundation
import GRDB

enum AppMigrations {
    static func register(in migrator: inout DatabaseMigrator) {
        migrator.registerMigration("v1_schema") { db in
            // Workspace Table
            try db.create(table: "workspace") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("imagePath", .text)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
            }
            
            // Service Table
            try db.create(table: "service") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("icon", .text)
                t.column("colorHex", .text)
                t.column("description", .text)
                t.column("activeProviderID", .text)
                t.column("workspaceID", .text).references("workspace", onDelete: .cascade)
                t.column("isDisabled", .boolean).notNull().defaults(to: false)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
            }
            
            // Kube Config Table
            try db.create(table: "kube_config") { t in
                t.column("id", .text).primaryKey()
                t.column("name", .text).notNull()
                t.column("configContentEncrypted", .blob)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
            }
            
            // Provider Table
            try db.create(table: "provider") { t in
                t.column("id", .text).primaryKey()
                t.column("serviceID", .text).notNull().references("service", onDelete: .cascade)
                t.column("label", .text)
                t.column("type", .text).notNull()
                t.column("kubeConfigID", .text).references("kube_config", onDelete: .setNull)
                t.column("kubeContext", .text)
                t.column("kubeNamespace", .text)
                t.column("targetName", .text)
                t.column("kubeTargetType", .text)
                t.column("usePattern", .boolean)
                
                t.column("yamlConfig", .text)
                t.column("initialScript", .text)
                t.column("runCommand", .text)
                t.column("workingDirectory", .text)
                
                t.column("sshHost", .text)
                t.column("sshUser", .text)
                t.column("sshPort", .integer)
                t.column("sshKeyPath", .text)
                t.column("sshPasswordEncrypted", .blob)
                
                t.column("httpCheckUrl", .text)
                t.column("httpCheckInterval", .integer)
                
                t.column("tunnelType", .text)
                t.column("tunnelTargetUrl", .text)
                t.column("ngrokAuthTokenEncrypted", .blob)
                
                t.column("monitorProcessName", .text)
                t.column("monitorInterval", .integer)
                
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
            }
            
            // Port Mapping Table (Normalized snake_case: port_mapping)
            try db.create(table: "port_mapping") { t in
                t.column("id", .text).primaryKey()
                t.column("providerID", .text).notNull().references("provider", onDelete: .cascade)
                t.column("localPort", .integer).notNull()
                t.column("remotePort", .integer).notNull()
            }
        }
    }
}
