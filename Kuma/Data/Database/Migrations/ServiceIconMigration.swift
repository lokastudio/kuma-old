import Foundation
@preconcurrency import GRDB

func registerServiceIconMigration(to migrator: inout DatabaseMigrator) {
    migrator.registerMigration("v2_add_service_icon_and_color") { db in
        let columns = try db.columns(in: "service").map(\.name)
        if !columns.contains("icon") {
            try db.alter(table: "service") { t in
                t.add(column: "icon", .text)
            }
        }
        if !columns.contains("colorHex") {
            try db.alter(table: "service") { t in
                t.add(column: "colorHex", .text)
            }
        }
    }
}
