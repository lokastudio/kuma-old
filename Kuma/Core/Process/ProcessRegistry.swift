import Foundation

/// Centralized registry for all child processes spawned by the app.
/// Ensures no orphaned processes on app quit — every spawned process is tracked
/// and can be terminated cleanly via `terminateAll()`.
///
/// Thread-safe via NSLock. All process-spawning code should register here.
final class ProcessRegistry: @unchecked Sendable {
    static let shared = ProcessRegistry()
    
    private let lock = NSLock()
    private var processes: [UUID: Process] = [:]
    
    private init() {}
    
    /// Register a running process. Returns a tracking ID for later unregistration.
    @discardableResult
    func register(_ process: Process) -> UUID {
        let id = UUID()
        lock.lock()
        defer { lock.unlock() }
        processes[id] = process
        return id
    }
    
    /// Unregister a process by its tracking ID (e.g. after it exits normally).
    func unregister(_ id: UUID) {
        lock.lock()
        defer { lock.unlock() }
        processes.removeValue(forKey: id)
    }
    
    /// Terminate all tracked processes. Sends SIGTERM to process groups first,
    /// then escalates to SIGKILL after `escalationTimeout`.
    /// Called from `applicationWillTerminate` — must be synchronous and fast.
    func terminateAll(escalationTimeout: TimeInterval = 2.0) {
        lock.lock()
        let snapshot = processes
        processes.removeAll()
        lock.unlock()
        
        guard !snapshot.isEmpty else { return }
        
        // Track child PIDs to clean up
        var childPidMap: [Int32: [Int32]] = [:]
        
        // Phase 1: SIGTERM all process groups and find direct children
        for (_, process) in snapshot {
            let pid = process.processIdentifier
            guard pid > 0 else { continue }
            
            kill(-pid, SIGTERM)
            if process.isRunning {
                process.terminate()
            }
            
            // Gather children for direct termination
            let children = discoverChildPids(parentPid: pid)
            childPidMap[pid] = children
            for child in children {
                kill(child, SIGTERM)
            }
        }
        
        // Phase 2: Wait briefly, then SIGKILL any survivors
        // Use Thread.sleep since this is called during app termination — no runloop available.
        Thread.sleep(forTimeInterval: min(escalationTimeout, 2.0))
        
        for (_, process) in snapshot {
            let pid = process.processIdentifier
            guard pid > 0 else { continue }
            
            if process.isRunning {
                kill(-pid, SIGKILL)
            }
            
            if let children = childPidMap[pid] {
                for child in children {
                    kill(child, SIGKILL)
                }
            }
        }
    }
    
    private func discoverChildPids(parentPid: Int32) -> [Int32] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        process.arguments = ["-P", String(parentPid)]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        
        do {
            try process.run()
            process.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let output = String(data: data, encoding: .utf8) {
                return output.components(separatedBy: .newlines)
                    .compactMap { Int32($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
            }
        } catch {
            // Silence errors on shutdown
        }
        return []
    }
    
    /// Number of currently tracked processes (for diagnostics/testing).
    var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return processes.count
    }
}
