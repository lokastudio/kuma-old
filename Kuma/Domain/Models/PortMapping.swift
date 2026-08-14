import Foundation

public struct PortMapping: Identifiable, Codable, Equatable, Hashable, Sendable {
    public var id: UUID
    public var providerID: UUID
    public var localPort: Int
    public var remotePort: Int
    
    public init(id: UUID = UUID(), providerID: UUID, localPort: Int, remotePort: Int) {
        self.id = id
        self.providerID = providerID
        self.localPort = localPort
        self.remotePort = remotePort
    }
}
