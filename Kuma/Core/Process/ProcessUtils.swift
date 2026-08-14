import Foundation

/// Process utility functions for child discovery and lifecycle management.
enum ProcessUtils {
    /// Discovers all child process IDs (PIDs) for a given parent PID using `/usr/bin/pgrep -P <parentPid>`.
    nonisolated static func discoverChildPids(parentPid: Int32) -> [Int32] {
        guard parentPid > 0 else { return [] }
        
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
            // Fallback to empty list on error
        }
        return []
    }
}
