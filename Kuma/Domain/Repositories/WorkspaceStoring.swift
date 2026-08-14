import Foundation

public protocol WorkspaceStoring: Sendable {
    func fetchAll() async throws -> [Workspace]
    func fetch(id: UUID) async throws -> Workspace?
    func insert(_ workspace: Workspace) async throws
    func update(_ workspace: Workspace) async throws
    func delete(id: UUID) async throws
}
