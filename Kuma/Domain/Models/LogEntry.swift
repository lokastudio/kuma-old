import Foundation

struct LogEntry: Identifiable, Equatable, Hashable, Codable {
    let id: UUID
    let timestamp: Date
    let level: LogLevel
    let message: String
    
    enum LogLevel: String, Codable, CaseIterable, Hashable {
        case info, warn, error, debug, system
    }
}
