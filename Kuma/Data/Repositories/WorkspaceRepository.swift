import Foundation
@preconcurrency import GRDB

final class WorkspaceRepository: WorkspaceStoring, @unchecked Sendable {
    private let dbQueue: DatabaseQueue
    
    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }
    
    func fetchAll() async throws -> [Workspace] {
        try await Task.detached { [dbQueue] in
            try dbQueue.read { db in
                try Workspace.order(Column("createdAt").asc).fetchAll(db)
            }
        }.value
    }
    
    func fetch(id: UUID) async throws -> Workspace? {
        try await Task.detached { [dbQueue] in
            try dbQueue.read { db in
                try Workspace.fetchOne(db, key: id)
            }
        }.value
    }
    
    func insert(_ workspace: Workspace) async throws {
        try await Task.detached { [dbQueue] in
            try dbQueue.write { db in
                try workspace.insert(db)
            }
        }.value
    }
    
    func update(_ workspace: Workspace) async throws {
        try await Task.detached { [dbQueue] in
            try dbQueue.write { db in
                try workspace.update(db)
            }
        }.value
    }
    
    func delete(id: UUID) async throws {
        try await Task.detached { [dbQueue] in
            try dbQueue.write { db in
                _ = try Workspace.deleteOne(db, key: id)
            }
        }.value
    }
}
