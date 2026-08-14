import Foundation
import GRDB

func registerInitialSchemaMigration(to migrator: inout DatabaseMigrator) {
    let defaultWorkspaceName = Workspace.defaultName
    
    migrator.registerMigration("v1_initial_schema") { db in
        try db.create(table: "source") { t in
            t.column("id", .text).primaryKey()
            t.column("name", .text).notNull()
            t.column("icon", .text)
            t.column("colorHex", .text)
            t.column("activeProviderID", .text)
            t.column("isDisabled", .boolean).notNull().defaults(to: false)
            t.column("createdAt", .datetime).notNull()
            t.column("updatedAt", .datetime).notNull()
        }
        
        try db.create(table: "provider") { t in
            t.column("id", .text).primaryKey()
            t.column("sourceID", .text).notNull().references("source", onDelete: .cascade)
            t.column("label", .text).notNull()
            t.column("type", .text).notNull()
            
            // Kube Port Forward fields
            t.column("kubeContext", .text)
            t.column("kubeNamespace", .text)
            t.column("podPattern", .text)
            
            // Docker / Podman fields (YAML compose config)
            t.column("yamlConfig", .text)
            
            // Shell fields
            t.column("runCommand", .text)
            
            t.column("createdAt", .datetime).notNull()
            t.column("updatedAt", .datetime).notNull()
        }
        
        try db.create(table: "portMapping") { t in
            t.column("id", .text).primaryKey()
            t.column("providerID", .text).notNull().references("provider", onDelete: .cascade)
            t.column("localPort", .integer).notNull()
            t.column("remotePort", .integer).notNull()
        }
    }
    
    migrator.registerMigration("v2_multi_workspace") { db in
        try db.create(table: "workspace") { t in
            t.column("id", .text).primaryKey()
            t.column("name", .text).notNull()
            t.column("createdAt", .datetime).notNull()
            t.column("updatedAt", .datetime).notNull()
        }
        
        // Insert a default workspace row so there is always a clean context
        let defaultWorkspaceID = UUID()
        let now = Date()
        try db.execute(sql: """
            INSERT INTO workspace (id, name, createdAt, updatedAt)
            VALUES (?, ?, ?, ?)
            """, arguments: [defaultWorkspaceID, defaultWorkspaceName, now, now])
        
        // Alter source table to add reference
        try db.alter(table: "source") { t in
            t.add(column: "workspaceID", .text).references("workspace", onDelete: .cascade)
        }
        
        // Backfill existing sources to point to the Default Workspace
        try db.execute(sql: "UPDATE source SET workspaceID = ?", arguments: [defaultWorkspaceID])
    }
    
    migrator.registerMigration("v3_workspace_image") { db in
        try db.alter(table: "workspace") { t in
            t.add(column: "imagePath", .text)
        }
    }
    
    migrator.registerMigration("v4_default_workspace_name") { db in
        try db.execute(sql: """
            UPDATE workspace
            SET name = ?
            WHERE name = 'Default Workspace'
            """, arguments: [defaultWorkspaceName])
    }
    
    migrator.registerMigration("v5_rebrand_to_services") { db in
        try db.execute(sql: "ALTER TABLE source RENAME TO service")
        try db.execute(sql: "ALTER TABLE provider RENAME COLUMN sourceID TO serviceID")
    }
    
    migrator.registerMigration("v6_kube_config") { db in
        try db.create(table: "kube_config") { t in
            t.column("id", .text).primaryKey()
            t.column("name", .text).notNull()
            t.column("configContent", .text).notNull()
            t.column("createdAt", .datetime).notNull()
            t.column("updatedAt", .datetime).notNull()
        }
        
        try db.alter(table: "provider") { t in
            t.add(column: "kubeConfigID", .text).references("kube_config", onDelete: .setNull)
        }
    }
    
    migrator.registerMigration("v7_fix_provider_foreign_key") { db in
        // 1. Rename old provider table
        try db.execute(sql: "ALTER TABLE provider RENAME TO provider_old")
        
        // 2. Re-create provider table with correct reference to service (Clean schema)
        try db.create(table: "provider") { t in
            t.column("id", .text).primaryKey()
            t.column("serviceID", .text).notNull().references("service", onDelete: .cascade)
            t.column("label", .text).notNull()
            t.column("type", .text).notNull()
            t.column("kubeContext", .text)
            t.column("kubeNamespace", .text)
            t.column("podPattern", .text)
            t.column("yamlConfig", .text)
            t.column("runCommand", .text)
            t.column("createdAt", .datetime).notNull()
            t.column("updatedAt", .datetime).notNull()
            t.column("kubeConfigID", .text).references("kube_config", onDelete: .setNull)
        }
        
        // 3. Copy records
        try db.execute(sql: """
            INSERT INTO provider (id, serviceID, label, type, kubeContext, kubeNamespace, podPattern, yamlConfig, runCommand, createdAt, updatedAt, kubeConfigID)
            SELECT id, serviceID, label, type, kubeContext, kubeNamespace, podPattern, yamlConfig, runCommand, createdAt, updatedAt, kubeConfigID
            FROM provider_old
            """)
        
        // 4. Drop old table
        try db.drop(table: "provider_old")
    }
    
    migrator.registerMigration("v8_service_description") { db in
        try db.alter(table: "service") { t in
            t.add(column: "description", .text)
        }
    }
    
    migrator.registerMigration("v9_startup_templates") { db in
        try db.create(table: "startup_template") { t in
            t.column("id", .text).primaryKey()
            t.column("workspaceID", .text).notNull().references("workspace", onDelete: .cascade)
            t.column("name", .text).notNull()
            t.column("description", .text)
            t.column("createdAt", .datetime).notNull()
            t.column("updatedAt", .datetime).notNull()
        }
        
        try db.create(table: "startup_template_item") { t in
            t.column("id", .text).primaryKey()
            t.column("templateID", .text).notNull().references("startup_template", onDelete: .cascade)
            t.column("serviceID", .text).notNull().references("service", onDelete: .cascade)
            t.column("providerID", .text).notNull().references("provider", onDelete: .cascade)
            t.column("createdAt", .datetime).notNull()
        }
    }
    
    migrator.registerMigration("v10_drop_legacy_identity_columns") { db in
        // Drop icon and colorHex from service table
        // SQLite 3.35.0+ supports DROP COLUMN
        try db.alter(table: "service") { t in
            t.drop(column: "icon")
            t.drop(column: "colorHex")
        }
        
        // Drop label from provider table
        // Provider identity is now derived from ProviderType.name
        try db.alter(table: "provider") { t in
            t.drop(column: "label")
        }
    }
    
    migrator.registerMigration("v11_add_provider_label") { db in
        // Re-add label as optional user-given disambiguation name
        // (Different purpose from v10 drop: now it's a custom alias, not a redundant type copy)
        try db.alter(table: "provider") { t in
            t.add(column: "label", .text)
        }
    }
    
    migrator.registerMigration("v12_add_provider_working_directory") { db in
        // Add workingDirectory as an optional column for Shell Script providers
        let columns = try db.columns(in: "provider").map(\.name)
        if !columns.contains("workingDirectory") {
            try db.alter(table: "provider") { t in
                t.add(column: "workingDirectory", .text)
            }
        }
    }
    
    migrator.registerMigration("v13_provider_modern_schema") { db in
        let columns = try db.columns(in: "provider").map(\.name)
        
        // Target Name & Pattern fields
        if columns.contains("podPattern") && !columns.contains("targetName") {
            try db.alter(table: "provider") { t in
                t.rename(column: "podPattern", to: "targetName")
            }
        } else if !columns.contains("targetName") {
            try db.alter(table: "provider") { t in
                t.add(column: "targetName", .text)
            }
        }
        
        if !columns.contains("kubeTargetType") {
            try db.alter(table: "provider") { t in
                t.add(column: "kubeTargetType", .text)
            }
        }
        
        if !columns.contains("usePattern") {
            try db.alter(table: "provider") { t in
                t.add(column: "usePattern", .boolean)
            }
        }
        
        if !columns.contains("initialScript") {
            try db.alter(table: "provider") { t in
                t.add(column: "initialScript", .text)
            }
        }
        
        // SSH fields
        if !columns.contains("sshHost") {
            try db.alter(table: "provider") { t in
                t.add(column: "sshHost", .text)
            }
        }
        if !columns.contains("sshUser") {
            try db.alter(table: "provider") { t in
                t.add(column: "sshUser", .text)
            }
        }
        if !columns.contains("sshPort") {
            try db.alter(table: "provider") { t in
                t.add(column: "sshPort", .integer)
            }
        }
        if !columns.contains("sshKeyPath") {
            try db.alter(table: "provider") { t in
                t.add(column: "sshKeyPath", .text)
            }
        }
        if !columns.contains("sshPasswordEncrypted") {
            try db.alter(table: "provider") { t in
                t.add(column: "sshPasswordEncrypted", .blob)
            }
        }
        
        // HTTP Check & Tunnel
        if !columns.contains("httpCheckUrl") {
            try db.alter(table: "provider") { t in
                t.add(column: "httpCheckUrl", .text)
            }
        }
        if !columns.contains("httpCheckInterval") {
            try db.alter(table: "provider") { t in
                t.add(column: "httpCheckInterval", .integer)
            }
        }
        if !columns.contains("tunnelType") {
            try db.alter(table: "provider") { t in
                t.add(column: "tunnelType", .text)
            }
        }
        if !columns.contains("tunnelTargetUrl") {
            try db.alter(table: "provider") { t in
                t.add(column: "tunnelTargetUrl", .text)
            }
        }
        if !columns.contains("ngrokAuthTokenEncrypted") {
            try db.alter(table: "provider") { t in
                t.add(column: "ngrokAuthTokenEncrypted", .blob)
            }
        }
        
        // Process Monitor
        if !columns.contains("monitorProcessName") {
            try db.alter(table: "provider") { t in
                t.add(column: "monitorProcessName", .text)
            }
        }
        if !columns.contains("monitorInterval") {
            try db.alter(table: "provider") { t in
                t.add(column: "monitorInterval", .integer)
            }
        }
    }
}
