import Foundation

public struct KubeConfig: Identifiable, Codable, Equatable, Hashable {
    public var id: UUID
    public var name: String
    public var configContent: String // YAML content
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        configContent: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.configContent = configContent
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
