import Foundation

@MainActor
final class ProcessMonitorChecker {
    let serviceID: UUID
    let processName: String
    let intervalSeconds: Int
    
    private var monitorTask: Task<Void, Never>?
    private var onStatusChange: ((ServiceState, String) -> Void)?
    
    init(serviceID: UUID, processName: String, intervalSeconds: Int = 5, onStatusChange: ((ServiceState, String) -> Void)? = nil) {
        self.serviceID = serviceID
        self.processName = processName
        self.intervalSeconds = max(1, intervalSeconds)
        self.onStatusChange = onStatusChange
    }
    
    deinit {
        monitorTask?.cancel()
    }
    
    func start() {
        stop()
        
        let trimmedName = processName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            onStatusChange?(.error, "Invalid process name (empty).")
            return
        }
        
        let initialJitterMs = Int.random(in: 0...1200)
        monitorTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(initialJitterMs))
            while !Task.isCancelled {
                await self?.performCheck(processName: trimmedName)
                
                try? await Task.sleep(for: .seconds(self?.intervalSeconds ?? 5))
            }
        }
    }
    
    func stop() {
        monitorTask?.cancel()
        monitorTask = nil
    }
    
    private func performCheck(processName: String) async {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        process.arguments = [processName]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                process.terminationHandler = { _ in
                    continuation.resume()
                }
                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
            
            let dateStr = Date.now.formatted(date: .omitted, time: .standard)
            
            if process.terminationStatus == 0 {
                // pgrep found the process
                let data = (try? pipe.fileHandleForReading.readToEnd()) ?? Data()
                let pids = String(data: data, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "\n", with: ", ") ?? ""
                
                onStatusChange?(.running, "[\(dateStr)] Process '\(processName)' is running (PID: \(pids))")
            } else {
                // pgrep didn't find the process (status 1)
                onStatusChange?(.error, "[\(dateStr)] Process '\(processName)' is not running.")
            }
        } catch {
            let dateStr = Date.now.formatted(date: .omitted, time: .standard)
            onStatusChange?(.error, "[\(dateStr)] Failed to check process: \(error.localizedDescription)")
        }
    }
}
