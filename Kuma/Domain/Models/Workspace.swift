import Foundation

public struct Workspace: Identifiable, Codable, Equatable, Hashable {
    public var id: UUID
    public var name: String
    public var imagePath: String?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        imagePath: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.imagePath = imagePath
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

extension Workspace {
    public nonisolated static var defaultName: String {
        let fullName = NSFullUserName()
        let baseName = fullName.isEmpty ? NSUserName() : fullName
        let firstName = baseName.split(separator: " ").first.map(String.init) ?? "User"
        let capitalizedName = firstName.prefix(1).uppercased() + firstName.dropFirst()
        return "\(capitalizedName)'s Space"
    }
}
