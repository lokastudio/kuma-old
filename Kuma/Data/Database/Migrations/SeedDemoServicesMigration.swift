@preconcurrency import Foundation
@preconcurrency import GRDB

func registerSeedDemoServicesMigration(to migrator: inout DatabaseMigrator) {
    migrator.registerMigration("v3_seed_demo_services") { db in
        // Seed demo services for existing default workspace if empty
        guard let defaultWorkspace = try Workspace.fetchOne(db, sql: "SELECT * FROM workspace ORDER BY createdAt ASC LIMIT 1") else {
            return
        }
        
        let existingServiceCount = try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM service WHERE workspaceID = ?", arguments: [defaultWorkspace.id.uuidString]) ?? 0
        if existingServiceCount > 0 {
            return
        }
        
        let now = Date()
        
        // 1. Cloudflare DNS Monitor (HTTP Check)
        let s1ID = UUID()
        let p1ID = UUID()
        try db.execute(sql: """
            INSERT INTO service (id, name, description, activeProviderID, workspaceID, isDisabled, createdAt, updatedAt)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """, arguments: [s1ID.uuidString, "Cloudflare DNS Monitor", "Public HTTP health check monitoring 1.1.1.1 endpoint", p1ID.uuidString, defaultWorkspace.id.uuidString, false, now, now])
        
        try db.execute(sql: """
            INSERT INTO provider (id, serviceID, label, type, httpCheckUrl, httpCheckInterval, createdAt, updatedAt)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """, arguments: [p1ID.uuidString, s1ID.uuidString, "HTTP Check", "httpCheck", "https://1.1.1.1", 10, now, now])
        
        // 2. Public Connectivity Ping (Shell)
        let s2ID = UUID()
        let p2ID = UUID()
        try db.execute(sql: """
            INSERT INTO service (id, name, description, activeProviderID, workspaceID, isDisabled, createdAt, updatedAt)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """, arguments: [s2ID.uuidString, "Public Connectivity Ping", "Native shell ping runner monitoring internet connectivity", p2ID.uuidString, defaultWorkspace.id.uuidString, false, now, now])
        
        try db.execute(sql: """
            INSERT INTO provider (id, serviceID, label, type, runCommand, createdAt, updatedAt)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """, arguments: [p2ID.uuidString, s2ID.uuidString, "Shell Ping", "shell", "ping -c 100 1.1.1.1", now, now])
    }
}
