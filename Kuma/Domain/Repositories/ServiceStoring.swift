import Foundation

protocol ServiceStoring: Sendable {
    func fetchAll() async throws -> [Service]
    func fetchAll(forWorkspace workspaceID: UUID) async throws -> [Service]
    func fetch(id: UUID) async throws -> Service?
    func fetchWithProviders(id: UUID) async throws -> (Service, [Provider])?
    func insert(_ service: Service) async throws
    func update(_ service: Service) async throws
    func delete(id: UUID) async throws
}
