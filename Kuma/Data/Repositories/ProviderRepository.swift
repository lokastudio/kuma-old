import Foundation
import GRDB

final class ProviderRepository: ProviderStoring, @unchecked Sendable {
    private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchAll(forService serviceID: UUID) async throws -> [Provider] {
        try await dbQueue.read { db in
            try Provider
                .filter(Column("serviceID") == serviceID)
                .order(Column("createdAt").asc)
                .fetchAll(db)
        }
    }
    
    func fetch(id: UUID) async throws -> Provider? {
        try await dbQueue.read { db in
            try Provider.fetchOne(db, key: id)
        }
    }
    
    func insert(_ provider: Provider) async throws {
        try await dbQueue.write { db in
            try provider.insert(db)
        }
    }
    
    func update(_ provider: Provider) async throws {
        try await dbQueue.write { db in
            try provider.update(db)
        }
    }
    
    func delete(id: UUID) async throws {
        try await dbQueue.write { db in
            _ = try Provider.deleteOne(db, key: id)
        }
    }
    
    func fetchPortMappings(forProvider id: UUID) async throws -> [PortMapping] {
        try await dbQueue.read { db in
            try PortMapping
                .filter(Column("providerID") == id)
                .fetchAll(db)
        }
    }
    
    func replacePortMappings(forProvider id: UUID, _ mappings: [PortMapping]) async throws {
        try await dbQueue.write { db in
            try PortMapping
                .filter(Column("providerID") == id)
                .deleteAll(db)
            for mapping in mappings {
                try mapping.insert(db)
            }
        }
    }
    
    // MARK: - Batch Fetches (Performance)
    
    /// Fetch all providers for a set of service IDs in a single query.
    func fetchAll(forServiceIDs serviceIDs: [UUID]) async throws -> [Provider] {
        guard !serviceIDs.isEmpty else { return [] }
        return try await dbQueue.read { db in
            try Provider
                .filter(serviceIDs.contains(Column("serviceID")))
                .order(Column("createdAt").asc)
                .fetchAll(db)
        }
    }
    
    /// Fetch all port mappings for a set of provider IDs in a single query.
    func fetchAllPortMappings(forProviderIDs providerIDs: [UUID]) async throws -> [PortMapping] {
        guard !providerIDs.isEmpty else { return [] }
        return try await dbQueue.read { db in
            try PortMapping
                .filter(providerIDs.contains(Column("providerID")))
                .fetchAll(db)
        }
    }
}
