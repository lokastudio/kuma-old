@preconcurrency import Foundation
@preconcurrency import GRDB

func registerTargetNameMigration(to migrator: inout DatabaseMigrator) {
    migrator.registerMigration("v2_rename_podPattern_to_targetName") { db in
        if try db.tableExists("provider") {
            let columns = try db.columns(in: "provider")
            let hasPodPattern = columns.contains { $0.name == "podPattern" }
            let hasTargetName = columns.contains { $0.name == "targetName" }
            
            if hasPodPattern && !hasTargetName {
                try db.alter(table: "provider") { t in
                    t.rename(column: "podPattern", to: "targetName")
                }
            } else if !hasTargetName {
                try db.alter(table: "provider") { t in
                    t.add(column: "targetName", .text)
                }
            }
        }
    }
}
