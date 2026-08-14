import Foundation

protocol ProviderStoring: Sendable {
    func fetchAll(forService serviceID: UUID) async throws -> [Provider]
    func fetch(id: UUID) async throws -> Provider?
    func insert(_ provider: Provider) async throws
    func update(_ provider: Provider) async throws
    func delete(id: UUID) async throws
    
    func fetchPortMappings(forProvider id: UUID) async throws -> [PortMapping]
    func replacePortMappings(forProvider id: UUID, _ mappings: [PortMapping]) async throws
    
    // Batch Fetch Declarations
    func fetchAll(forServiceIDs serviceIDs: [UUID]) async throws -> [Provider]
    func fetchAllPortMappings(forProviderIDs providerIDs: [UUID]) async throws -> [PortMapping]
}
