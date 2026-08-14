import Foundation
import GRDB

final class ServiceRepository: ServiceStoring, @unchecked Sendable {
    private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchAll() async throws -> [Service] {
        try await Task.detached { [dbQueue] in
            try dbQueue.read { db in
                try Service.order(Column("createdAt").asc).fetchAll(db)
            }
        }.value
    }
    
    func fetchAll(forWorkspace workspaceID: UUID) async throws -> [Service] {
        try await Task.detached { [dbQueue] in
            try dbQueue.read { db in
                try Service
                    .filter(Column("workspaceID") == workspaceID)
                    .order(Column("createdAt").asc)
                    .fetchAll(db)
            }
        }.value
    }
    
    func fetch(id: UUID) async throws -> Service? {
        try await Task.detached { [dbQueue] in
            try dbQueue.read { db in
                try Service.fetchOne(db, key: id)
            }
        }.value
    }
    
    func fetchWithProviders(id: UUID) async throws -> (Service, [Provider])? {
        try await Task.detached { [dbQueue] in
            try dbQueue.read { db in
                guard let service = try Service.fetchOne(db, key: id) else {
                    return nil
                }
                let providers = try Provider
                    .filter(Column("serviceID") == id)
                    .order(Column("createdAt").asc)
                    .fetchAll(db)
                return (service, providers)
            }
        }.value
    }
    
    func insert(_ service: Service) async throws {
        try await Task.detached { [dbQueue] in
            try dbQueue.write { db in
                try service.insert(db)
            }
        }.value
    }
    
    func update(_ service: Service) async throws {
        try await Task.detached { [dbQueue] in
            try dbQueue.write { db in
                try service.update(db)
            }
        }.value
    }
    
    func delete(id: UUID) async throws {
        try await Task.detached { [dbQueue] in
            try dbQueue.write { db in
                _ = try Service.deleteOne(db, key: id)
            }
        }.value
    }
}
