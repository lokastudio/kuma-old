import Foundation
@preconcurrency import GRDB

final class DatabaseManager: Sendable {
    static let shared = DatabaseManager()
    
    let dbQueue: DatabaseQueue
    
    init() {
        do {
            let fileManager = FileManager.default
            let appSupportURL = try fileManager.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let folderURL = appSupportURL.appendingPathComponent("Kuma", isDirectory: true)
            try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true, attributes: nil)
            
            let dbURL = folderURL.appendingPathComponent("db.sqlite")
            
            var config = Configuration()
            // Enable WAL mode for performance/concurrency
            config.journalMode = .wal
            config.prepareDatabase { db in
                try? db.execute(sql: "PRAGMA foreign_keys = ON")
            }
            
            self.dbQueue = try DatabaseQueue(path: dbURL.path, configuration: config)
            try setupMigrations()
        } catch {
            fatalError("Failed to initialize SQLite database: \(error)")
        }
    }
    
    /// Create in-memory database queue for testing purposes
    init(inMemory: Bool) {
        guard inMemory else {
            fatalError("Use parameterless init for file-based database")
        }
        do {
            var config = Configuration()
            config.prepareDatabase { db in
                try? db.execute(sql: "PRAGMA foreign_keys = ON")
            }
            self.dbQueue = try DatabaseQueue(configuration: config)
            try setupMigrations()
        } catch {
            fatalError("Failed to initialize in-memory database: \(error)")
        }
    }
    
    private func setupMigrations() throws {
        var migrator = DatabaseMigrator()
        
        // Register migrations
        registerInitialSchemaMigration(to: &migrator)
        registerServiceIconMigration(to: &migrator)
        
        try migrator.migrate(dbQueue)
    }
}
