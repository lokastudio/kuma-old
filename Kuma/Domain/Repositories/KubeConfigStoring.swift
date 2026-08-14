import Foundation

public protocol KubeConfigStoring: Sendable {
    func fetchAll() async throws -> [KubeConfig]
    func fetch(id: UUID) async throws -> KubeConfig?
    func insert(_ kubeConfig: KubeConfig) async throws
    func update(_ kubeConfig: KubeConfig) async throws
    func delete(id: UUID) async throws
}
