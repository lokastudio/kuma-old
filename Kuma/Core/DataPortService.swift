@preconcurrency import Foundation
@preconcurrency import AppKit
@preconcurrency import GRDB

enum DataPortService {

    nonisolated static let currentVersion = 1
    
    enum DataPortError: Error, LocalizedError {
        case unsupportedFutureVersion(backupVersion: Int, currentVersion: Int)
        case importFailed(underlyingError: Error)
        
        var errorDescription: String? {
            switch self {
            case .unsupportedFutureVersion(let backupVersion, let currentVersion):
                return "The backup file was created by a newer version of Kuma (Backup version \(backupVersion), App current version \(currentVersion)). Please update Kuma to import this backup."
            case .importFailed(let underlyingError):
                return "Failed to import data backup.\n\nDetails: \(underlyingError.localizedDescription)"
            }
        }
    }
    
    struct KumaBackup: Codable, Sendable {
        let version: Int
        let exportedAt: Date
        let workspaces: [Workspace]
        let services: [Service]
        let providers: [Provider]
        let portMappings: [PortMapping]
        let kubeConfigs: [KubeConfig]
        
        enum CodingKeys: String, CodingKey {
            case version, exportedAt, workspaces, services, providers, portMappings, kubeConfigs
        }
        
        init(version: Int = 1, exportedAt: Date = Date(), workspaces: [Workspace] = [], services: [Service] = [], providers: [Provider] = [], portMappings: [PortMapping] = [], kubeConfigs: [KubeConfig] = []) {
            self.version = version
            self.exportedAt = exportedAt
            self.workspaces = workspaces
            self.services = services
            self.providers = providers
            self.portMappings = portMappings
            self.kubeConfigs = kubeConfigs
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
            self.exportedAt = try container.decodeIfPresent(Date.self, forKey: .exportedAt) ?? Date()
            self.workspaces = try container.decodeIfPresent([Workspace].self, forKey: .workspaces) ?? []
            self.services = try container.decodeIfPresent([Service].self, forKey: .services) ?? []
            self.providers = try container.decodeIfPresent([Provider].self, forKey: .providers) ?? []
            self.portMappings = try container.decodeIfPresent([PortMapping].self, forKey: .portMappings) ?? []
            self.kubeConfigs = try container.decodeIfPresent([KubeConfig].self, forKey: .kubeConfigs) ?? []
        }
    }
    
    static func exportAll(dbQueue: DatabaseQueue? = nil) async throws -> Data {
        let queue = dbQueue ?? DatabaseManager.shared.dbQueue
        let backup = try await Task.detached { @Sendable in
            try queue.read { db in
                let workspaces = try Workspace.fetchAll(db)
                let services = try Service.fetchAll(db)
                let providers = try Provider.fetchAll(db)
                let portMappings = try PortMapping.fetchAll(db)
                let kubeConfigs = try KubeConfig.fetchAll(db)
                
                return KumaBackup(
                    version: currentVersion,
                    exportedAt: Date(),
                    workspaces: workspaces,
                    services: services,
                    providers: providers,
                    portMappings: portMappings,
                    kubeConfigs: kubeConfigs
                )
            }
        }.value
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(backup)
    }
    
    static func importAll(from data: Data, dbQueue: DatabaseQueue? = nil) async throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup = try decoder.decode(KumaBackup.self, from: data)
        
        guard backup.version <= currentVersion else {
            throw DataPortError.unsupportedFutureVersion(backupVersion: backup.version, currentVersion: currentVersion)
        }
        
        let queue = dbQueue ?? DatabaseManager.shared.dbQueue
        
        try await Task.detached { @Sendable in
            try queue.write { db in
                try db.execute(sql: "PRAGMA foreign_keys = OFF")
                defer {
                    try? db.execute(sql: "PRAGMA foreign_keys = ON")
                }
                
                for ws in backup.workspaces {
                    try ws.save(db)
                }
                for kc in backup.kubeConfigs {
                    try kc.save(db)
                }
                for svc in backup.services {
                    try svc.save(db)
                }
                for prov in backup.providers {
                    try prov.save(db)
                }
                for pm in backup.portMappings {
                    try pm.save(db)
                }
            }
        }.value
    }
    
    static func resetAll(dbQueue: DatabaseQueue? = nil) async throws {
        let queue = dbQueue ?? DatabaseManager.shared.dbQueue
        try await Task.detached { @Sendable in
            try queue.write { db in
                try db.execute(sql: "PRAGMA foreign_keys = OFF")
                defer {
                    try? db.execute(sql: "PRAGMA foreign_keys = ON")
                }
                
                try db.execute(sql: "DELETE FROM portMapping")
                _ = try Provider.deleteAll(db)
                _ = try Service.deleteAll(db)
                _ = try KubeConfig.deleteAll(db)
                _ = try Workspace.deleteAll(db)
                
                // Always recreate default workspace so the app remains in a usable state
                let defaultWorkspace = Workspace(id: UUID(), name: Workspace.defaultName, createdAt: Date(), updatedAt: Date())
                try defaultWorkspace.insert(db)
            }
        }.value
        
        // Clear all UserDefaults settings and onboarding flags
        if let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
        }
        UserDefaults.standard.synchronize()
    }
    
    @MainActor
    static func relaunchApp() {
        let bundlePath = Bundle.main.bundlePath
        let pid = ProcessInfo.processInfo.processIdentifier
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            "-c",
            "while kill -0 \(pid) 2>/dev/null; do sleep 0.1; done; open \"\(bundlePath)\""
        ]
        
        do {
            try process.run()
            NSApp.terminate(nil)
            exit(0)
        } catch {
            // Fallback to NSWorkspace if spawn fails
            let url = URL(fileURLWithPath: bundlePath)
            let config = NSWorkspace.OpenConfiguration()
            NSWorkspace.shared.openApplication(at: url, configuration: config) { _, _ in
                DispatchQueue.main.async {
                    NSApp.terminate(nil)
                }
            }
        }
    }
}

