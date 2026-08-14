import Foundation

enum ServiceState: String, Codable, Hashable {
    case stopped
    case starting
    case running
    case stopping
    case error
}
