import Foundation
import GRDB

enum SeedService {
    /// Seeds default workspace into database if empty.
    static func seedInitialData(dbQueue: DatabaseQueue) throws {
        try dbQueue.write { db in
            let now = Date()
            
            // Fetch existing workspace or generate default workspace
            if try Workspace.fetchOne(db) == nil {
                let workspaceID = UUID()
                let newWorkspace = Workspace(
                    id: workspaceID,
                    name: Workspace.defaultName,
                    imagePath: nil,
                    createdAt: now,
                    updatedAt: now
                )
                try newWorkspace.insert(db)
            }
        }
    }
}

