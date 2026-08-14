import Foundation
import GRDB

final class KubeConfigRepository: KubeConfigStoring, @unchecked Sendable {
    private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchAll() async throws -> [KubeConfig] {
        try await dbQueue.read { db in
            try KubeConfig.order(Column("createdAt").asc).fetchAll(db)
        }
    }
    
    func fetch(id: UUID) async throws -> KubeConfig? {
        try await dbQueue.read { db in
            try KubeConfig.fetchOne(db, key: id)
        }
    }
    
    func insert(_ kubeConfig: KubeConfig) async throws {
        try await dbQueue.write { db in
            try kubeConfig.insert(db)
        }
    }
    
    func update(_ kubeConfig: KubeConfig) async throws {
        try await dbQueue.write { db in
            try kubeConfig.update(db)
        }
    }
    
    func delete(id: UUID) async throws {
        try await dbQueue.write { db in
            _ = try KubeConfig.deleteOne(db, key: id)
        }
    }
}
