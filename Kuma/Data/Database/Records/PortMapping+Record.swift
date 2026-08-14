import Foundation
@preconcurrency import GRDB

extension PortMapping: FetchableRecord, TableRecord, PersistableRecord {
    public static let databaseTableName = "portMapping"
    
    public nonisolated func encode(to container: inout PersistenceContainer) throws {
        container["id"] = id
        container["providerID"] = providerID
        container["localPort"] = localPort
        container["remotePort"] = remotePort
    }
}
