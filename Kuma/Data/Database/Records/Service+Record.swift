import Foundation
@preconcurrency import GRDB

extension Service: FetchableRecord, TableRecord, PersistableRecord {
    public static let databaseTableName = "service"
    
    public nonisolated func encode(to container: inout PersistenceContainer) throws {
        container["id"] = id
        container["name"] = name
        container["icon"] = icon
        container["colorHex"] = colorHex
        container["description"] = description
        container["activeProviderID"] = activeProviderID
        container["workspaceID"] = workspaceID
        container["isDisabled"] = isDisabled
        container["createdAt"] = createdAt
        container["updatedAt"] = updatedAt
    }
}
