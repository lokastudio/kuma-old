import Foundation
@preconcurrency import GRDB

extension Workspace: FetchableRecord, TableRecord, PersistableRecord {
    public static let databaseTableName = "workspace"
    
    public nonisolated func encode(to container: inout PersistenceContainer) throws {
        container["id"] = id
        container["name"] = name
        container["imagePath"] = imagePath
        container["createdAt"] = createdAt
        container["updatedAt"] = updatedAt
    }
}
