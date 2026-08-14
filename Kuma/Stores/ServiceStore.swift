import Foundation
import Observation
import os

enum ServiceStartError: LocalizedError {
    case kubeResolutionFailed(String)
    case containerRuntimeFailed(String)
    case shellExecutionFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .kubeResolutionFailed(let msg): return "Kubernetes Resolution Failed: \(msg)"
        case .containerRuntimeFailed(let msg): return msg
        case .shellExecutionFailed(let msg): return "Shell Process Failed: \(msg)"
        }
    }
}

@Observable
@MainActor
final class ServiceStore {
    private let logger = os.Logger(subsystem: "com.kuma", category: "ServiceStore")
    
    private let repository: ServiceStoring
    private let providerRepository: ProviderStoring
    
    private(set) var services: [Service] = []
    private(set) var serviceStates: [UUID: ServiceState] = [:]
    private(set) var logs: [UUID: [LogEntry]] = [:]
    private(set) var loadingServiceIDs: Set<UUID> = []
    
    var activeInspectorServiceID: UUID? = nil {
        didSet {
            setActiveInspector(activeInspectorServiceID, oldActive: oldValue)
        }
    }
    
    var hasRunningServices: Bool {
        serviceStates.values.contains { $0 == .running || $0 == .starting }
    }
    
    // Internal process and container tracking
    private var activeProcesses: [UUID: Process] = [:]
    private var activeContainers: [UUID: Provider] = [:]
    private var externallyRunningServiceIDs: Set<UUID> = []
    
    private let maxLogLines = 100
    private let logEncoder = JSONEncoder()
    private let logDecoder = JSONDecoder()
    private let logWriteQueue = DispatchQueue(label: "com.kuma.logWriteQueue", qos: .utility)
    
    private let logCoalescer = LogCoalescer()
    private let kubectl = KubectlService.shared
    private let containerRuntime = ContainerRuntimeService.shared
    
    init(repository: ServiceStoring, providerRepository: ProviderStoring) {
        self.repository = repository
        self.providerRepository = providerRepository
    }
    
    func getLogBuffer(for serviceID: UUID) -> CircularLogBuffer? {
        return nil
    }
    
    func loadServices(forWorkspace workspaceID: UUID) async {
        do {
            self.services = try await repository.fetchAll(forWorkspace: workspaceID)
            
            // Check status of container services in background
            for service in services {
                if let activeProviderID = service.activeProviderID {
                    if let provider = try? await providerRepository.fetch(id: activeProviderID) {
                        if provider.type == .docker || provider.type == .podman {
                            let isRunning = await containerRuntime.isContainerRunning(provider: provider)
                            if isRunning {
                                self.serviceStates[service.id] = .running
                                self.activeContainers[service.id] = provider
                            } else if self.serviceStates[service.id] == .running {
                                self.serviceStates[service.id] = .stopped
                                self.activeContainers.removeValue(forKey: service.id)
                            }
                        }
                    }
                }
            }
        } catch {
            self.services = []
        }
    }
    
    // MARK: - CRUD
    
    func createService(name: String, description: String?, workspaceID: UUID) async throws -> Service {
        let id = UUID()
        let now = Date()
        let service = Service(
            id: id,
            name: name,
            description: description,
            activeProviderID: nil,
            workspaceID: workspaceID,
            isDisabled: false,
            createdAt: now,
            updatedAt: now
        )
        try await repository.insert(service)
        await loadServices(forWorkspace: workspaceID)
        return service
    }
    
    func updateService(_ service: Service) async throws {
        try await repository.update(service)
        if let wsID = service.workspaceID {
            await loadServices(forWorkspace: wsID)
        }
    }
    
    func deleteService(id: UUID, workspaceID: UUID) async throws {
        await stop(serviceID: id)
        try await repository.delete(id: id)
        await loadServices(forWorkspace: workspaceID)
    }
    
    // MARK: - Process execution
    
    func isRunning(_ id: UUID) -> Bool {
        serviceStates[id] == .running || externallyRunningServiceIDs.contains(id)
    }
    
    func getStatus(_ id: UUID) -> ServiceState {
        serviceStates[id] ?? .stopped
    }
    
    func start(service: Service, provider: Provider, portMappings: [PortMapping]) async throws {
        guard !service.isDisabled else { return }
        if isRunning(service.id) { return }
        
        loadingServiceIDs.insert(service.id)
        defer { loadingServiceIDs.remove(service.id) }
        
        serviceStates[service.id] = .starting
        resetLogFile(for: service.id)
        appendLog(id: service.id, text: "Starting provider '\(provider.displayName)'...", level: .system)
        
        do {
            switch provider.type {
            case .kubePortForward:
                try await startKubePortForward(service: service, provider: provider, portMappings: portMappings)
            case .docker, .podman:
                try await startContainer(service: service, provider: provider)
            case .shell, .ssh:
                try await startShell(service: service, provider: provider, portMappings: portMappings)
            case .httpCheck:
                appendLog(id: service.id, text: "HTTP Health Check target: \(provider.httpCheckUrl ?? "http://localhost:8080")", level: .info)
                serviceStates[service.id] = .running
            case .tunnel:
                try await startTunnel(service: service, provider: provider)
            case .processMonitor:
                appendLog(id: service.id, text: "Monitoring process: \(provider.monitorProcessName ?? "process")", level: .info)
                serviceStates[service.id] = .running
            }
        } catch {
            serviceStates[service.id] = .error
            throw error
        }
    }
    
    func stop(serviceID: UUID) async {
        appendLog(id: serviceID, text: "Stopping...", level: .system)
        serviceStates[serviceID] = .stopping
        
        if let process = activeProcesses[serviceID] {
            ProcessRunner.terminateProcessGroup(process)
            activeProcesses.removeValue(forKey: serviceID)
        }
        
        if let provider = activeContainers[serviceID] {
            _ = await containerRuntime.stopContainer(provider: provider)
            activeContainers.removeValue(forKey: serviceID)
        }
        
        externallyRunningServiceIDs.remove(serviceID)
        serviceStates[serviceID] = .stopped
        appendLog(id: serviceID, text: "Stopped.", level: .system)
    }
    
    func toggle(service: Service, provider: Provider, portMappings: [PortMapping]) async throws {
        if isRunning(service.id) {
            await stop(serviceID: service.id)
        } else {
            try await start(service: service, provider: provider, portMappings: portMappings)
        }
    }
    
    func restart(service: Service, provider: Provider, portMappings: [PortMapping]) async throws {
        await stop(serviceID: service.id)
        try? await Task.sleep(for: .milliseconds(500))
        try await start(service: service, provider: provider, portMappings: portMappings)
    }
    
    func stopAll() async {
        let processes = activeProcesses
        activeProcesses.removeAll()
        for (serviceID, process) in processes {
            ProcessRunner.terminateProcessGroup(process)
            serviceStates[serviceID] = .stopped
            appendLog(id: serviceID, text: "Stopped by stop all request.", level: .system)
        }
        
        let containers = activeContainers
        activeContainers.removeAll()
        
        let runtime = containerRuntime
        await withTaskGroup(of: Void.self) { group in
            for (serviceID, provider) in containers {
                group.addTask {
                    _ = await runtime.stopContainer(provider: provider)
                    await MainActor.run {
                        self.serviceStates[serviceID] = .stopped
                        self.appendLog(id: serviceID, text: "Stopped compose container.", level: .system)
                    }
                }
            }
        }
    }
    
    func stopAllSync() {
        let processes = activeProcesses
        activeProcesses.removeAll()
        for (_, process) in processes {
            if process.isRunning {
                ProcessRunner.terminateProcessGroup(process)
            }
        }
        
        let containers = activeContainers
        activeContainers.removeAll()
        for (_, provider) in containers {
            let exec = provider.type == .docker ? "docker" : "podman"
            let execPath = FileManager.default.fileExists(atPath: "/opt/homebrew/bin/\(exec)") 
                ? "/opt/homebrew/bin/\(exec)" 
                : "/usr/local/bin/\(exec)"
            
            let p = Process()
            p.executableURL = URL(fileURLWithPath: execPath)
            p.arguments = ["compose", "down"]
            
            if let customDir = provider.workingDirectory, !customDir.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let expanded = (customDir as NSString).expandingTildeInPath
                p.currentDirectoryURL = URL(fileURLWithPath: expanded)
            } else {
                p.currentDirectoryURL = URL(fileURLWithPath: ("~" as NSString).expandingTildeInPath)
            }
            
            try? p.run()
            p.waitUntilExit()
        }
    }
    
    // MARK: - Log management
    
    func clearLogs(serviceID: UUID) {
        logs[serviceID] = []
        resetLogFile(for: serviceID)
    }
    
    private func setActiveInspector(_ serviceID: UUID?, oldActive: UUID?) {
        if let newID = serviceID {
            loadLogsFromDisk(for: newID)
        }
        
        if let oldID = oldActive, let currentLogs = logs[oldID], currentLogs.count > 10 {
            logs[oldID] = Array(currentLogs.suffix(10))
        }
    }
    
    private func getLogFileUrl(for serviceID: UUID) -> URL {
        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let logsDir = cacheDir.appendingPathComponent("com.kuma.app/logs", isDirectory: true)
        if !FileManager.default.fileExists(atPath: logsDir.path) {
            try? FileManager.default.createDirectory(at: logsDir, withIntermediateDirectories: true)
        }
        return logsDir.appendingPathComponent("\(serviceID.uuidString).log")
    }
    
    private func writeToLogFile(id: UUID, entries: [LogEntry]) {
        let url = getLogFileUrl(for: id)
        let encoder = logEncoder
        
        var data = Data()
        for entry in entries {
            if let entryData = try? encoder.encode(entry) {
                data.append(entryData)
                data.append(10)
            }
        }
        
        logWriteQueue.async {
            if let handle = try? FileHandle(forWritingTo: url) {
                defer { try? handle.close() }
                do {
                    try handle.seekToEnd()
                    try handle.write(contentsOf: data)
                } catch {}
            } else {
                try? data.write(to: url)
            }
        }
    }
    
    func loadLogsFromDisk(for serviceID: UUID) {
        let url = getLogFileUrl(for: serviceID)
        guard let fileHandle = try? FileHandle(forReadingFrom: url) else { return }
        defer { try? fileHandle.close() }
        
        do {
            let fileLength = try fileHandle.seekToEnd()
            let maxBytesToRead: UInt64 = 64 * 1024
            let offset = fileLength > maxBytesToRead ? fileLength - maxBytesToRead : 0
            try fileHandle.seek(toOffset: offset)
            
            guard let data = try fileHandle.readToEnd() else { return }
            guard let content = String(data: data, encoding: .utf8) else { return }
            
            let lines = content.split(separator: "\n")
            let lastLines = lines.suffix(maxLogLines)
            let decoder = logDecoder
            
            var loadedEntries: [LogEntry] = []
            for line in lastLines {
                if let lineData = line.data(using: .utf8),
                   let entry = try? decoder.decode(LogEntry.self, from: lineData) {
                    loadedEntries.append(entry)
                }
            }
            logs[serviceID] = loadedEntries
        } catch {
            logger.error("Failed to load logs from disk: \(error.localizedDescription)")
        }
    }
    
    private func resetLogFile(for serviceID: UUID) {
        let url = getLogFileUrl(for: serviceID)
        try? FileManager.default.removeItem(at: url)
    }
    
    private func appendLog(id: UUID, text: String, level: LogEntry.LogLevel) {
        guard !text.isEmpty else { return }
        let entry = LogEntry(id: UUID(), timestamp: Date(), level: level, message: text)
        
        writeToLogFile(id: id, entries: [entry])
        
        var entries = logs[id] ?? []
        entries.append(entry)
        
        let limit = (id == activeInspectorServiceID) ? maxLogLines : 10
        if entries.count > limit {
            entries.removeFirst(entries.count - limit)
        }
        logs[id] = entries
    }
    
    func log(_ text: String, level: LogEntry.LogLevel, for serviceID: UUID) {
        guard !text.isEmpty else { return }
        logCoalescer.queueLog(serviceID: serviceID, text: text, level: level) {
            Task { @MainActor in
                self.flushPendingLogs()
            }
        }
    }
    
    private func flushPendingLogs() {
        let pending = logCoalescer.takePending()
        for (serviceID, entriesToAdd) in pending {
            let newEntries = entriesToAdd.map { LogEntry(id: UUID(), timestamp: Date(), level: $0.level, message: $0.text) }
            writeToLogFile(id: serviceID, entries: newEntries)
            
            var currentEntries = logs[serviceID] ?? []
            currentEntries.append(contentsOf: newEntries)
            
            let limit = (serviceID == activeInspectorServiceID) ? maxLogLines : 10
            if currentEntries.count > limit {
                currentEntries.removeFirst(currentEntries.count - limit)
            }
            logs[serviceID] = currentEntries
        }
    }
    
    // MARK: - Background Starters
    
    private func startKubePortForward(service: Service, provider: Provider, portMappings: [PortMapping]) async throws {
        let pattern = provider.targetName ?? ""
        let namespace = provider.kubeNamespace ?? "default"
        let context = provider.kubeContext ?? ""
        
        let localPorts = portMappings.map(\.localPort)
        if !localPorts.isEmpty {
            await killProcessesOnPorts(localPorts, serviceID: service.id)
        }
        
        appendLog(id: service.id, text: "Resolving pod for pattern '\(pattern)'...", level: .system)
        do {
            let podName = try await kubectl.findPodName(pattern: pattern, namespace: namespace, context: context)
            appendLog(id: service.id, text: "Found pod: \(podName)", level: .system)
            
            let serviceID = service.id
            let process = try kubectl.startPortForward(
                podName: podName,
                namespace: namespace,
                context: context,
                portMappings: portMappings,
                onLog: { [weak self] log in
                    guard let self else { return }
                    Task { @MainActor in
                        self.log(log.message, level: log.level, for: serviceID)
                    }
                },
                onExit: { [weak self] code in
                    guard let self else { return }
                    Task { @MainActor in
                        self.handleExit(serviceID: serviceID, provider: provider, code: code, portMappings: portMappings, service: service)
                    }
                }
            )
            
            activeProcesses[service.id] = process
            serviceStates[service.id] = .running
            appendLog(id: service.id, text: "Started port-forward (PID \(process.processIdentifier))", level: .system)
        } catch {
            serviceStates[service.id] = .error
            appendLog(id: service.id, text: "Error: \(error.localizedDescription)", level: .error)
            throw ServiceStartError.kubeResolutionFailed(error.localizedDescription)
        }
    }
    
    private func startContainer(service: Service, provider: Provider) async throws {
        let serviceID = service.id
        
        // Execute initial script if configured
        if let script = provider.initialScript?.trimmingCharacters(in: .whitespacesAndNewlines), !script.isEmpty {
            appendLog(id: service.id, text: "Running initial script before container startup...", level: .system)
            let tempDir = FileManager.default.temporaryDirectory
            let tempFile = tempDir.appendingPathComponent("init-script-\(UUID().uuidString).sh")
            do {
                try script.write(to: tempFile, atomically: true, encoding: .utf8)
                let chmodProcess = Process()
                chmodProcess.executableURL = URL(fileURLWithPath: "/bin/chmod")
                chmodProcess.arguments = ["+x", tempFile.path]
                try chmodProcess.run()
                chmodProcess.waitUntilExit()
                
                let (code, stdout, stderr) = await ProcessRunner.run(
                    executablePath: "/bin/sh",
                    arguments: [tempFile.path]
                )
                if !stdout.isEmpty { appendLog(id: service.id, text: stdout, level: .info) }
                if !stderr.isEmpty { appendLog(id: service.id, text: stderr, level: code != 0 ? .error : .info) }
                try? FileManager.default.removeItem(at: tempFile)
                
                if code != 0 {
                    appendLog(id: service.id, text: "Initial script exited with code \(code)", level: .error)
                } else {
                    appendLog(id: service.id, text: "Initial script completed successfully.", level: .system)
                }
            } catch {
                appendLog(id: service.id, text: "Failed to execute initial script: \(error.localizedDescription)", level: .error)
            }
        }
        
        let (success, output, stderr, _) = await containerRuntime.runContainer(
            provider: provider,
            onLog: { [weak self] line in
                guard let self else { return }
                Task { @MainActor in
                    self.log(line, level: .info, for: serviceID)
                }
            }
        )
        
        if success {
            activeContainers[service.id] = provider
            serviceStates[service.id] = .running
            appendLog(id: service.id, text: "Compose services started successfully.", level: .system)
        } else {
            serviceStates[service.id] = .error
            let userMsg = containerRuntime.userFacingRunFailureMessage(type: provider.type, stderr: stderr, stdout: output)
            appendLog(id: service.id, text: userMsg, level: .error)
            throw ServiceStartError.containerRuntimeFailed(userMsg)
        }
    }
    
    private func startShell(service: Service, provider: Provider, portMappings: [PortMapping]) async throws {
        let path: String
        if let customDir = provider.workingDirectory, !customDir.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            path = (customDir as NSString).expandingTildeInPath
        } else {
            path = ("~" as NSString).expandingTildeInPath
        }
        
        var isDir: ObjCBool = false
        if !FileManager.default.fileExists(atPath: path, isDirectory: &isDir) || !isDir.boolValue {
            let errorMsg = "Working directory does not exist: \(path)"
            appendLog(id: service.id, text: "Error: \(errorMsg)", level: .error)
            serviceStates[service.id] = .error
            throw ServiceStartError.shellExecutionFailed(errorMsg)
        }
        
        let cwd = URL(fileURLWithPath: path)
        let localPorts = portMappings.map(\.localPort)
        if !localPorts.isEmpty {
            await killProcessesOnPorts(localPorts, serviceID: service.id)
        }
        
        appendLog(id: service.id, text: "Starting in \(cwd.path): \(provider.runCommand ?? "")", level: .system)
        
        let serviceID = service.id
        let process = ProcessRunner.runInBackground(
            currentDirectoryURL: cwd,
            shellCommand: provider.runCommand ?? "",
            onStdoutLine: { [weak self] line in
                guard let self else { return }
                Task { @MainActor in
                    self.log(line, level: .info, for: serviceID)
                }
            },
            onStderrLine: { [weak self] line in
                guard let self else { return }
                Task { @MainActor in
                    self.log(line, level: .error, for: serviceID)
                }
            },
            onExit: { [weak self] code in
                guard let self else { return }
                Task { @MainActor in
                    self.handleExit(serviceID: serviceID, provider: provider, code: code, portMappings: portMappings, service: service)
                }
            }
        )
        
        guard let p = process else {
            serviceStates[service.id] = .error
            let errorMsg = "Failed to start shell process."
            appendLog(id: service.id, text: errorMsg, level: .error)
            throw ServiceStartError.shellExecutionFailed(errorMsg)
        }
        
        activeProcesses[service.id] = p
        serviceStates[service.id] = .running
        appendLog(id: service.id, text: "Service process started (PID \(p.processIdentifier))", level: .system)
    }
    
    private func startTunnel(service: Service, provider: Provider) async throws {
        let engine = provider.tunnelType ?? "cloudflare"
        let rawTarget = (provider.tunnelTargetUrl ?? "8080").trimmingCharacters(in: .whitespacesAndNewlines)
        let target = rawTarget.isEmpty ? "8080" : rawTarget
        
        let shellCmd: String
        if engine == "ngrok" {
            let ngrokExe = SettingsStore.ngrokPath.isEmpty ? "ngrok" : SettingsStore.ngrokPath
            if let token = provider.ngrokAuthToken?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty {
                shellCmd = "\(ngrokExe) config add-authtoken '\(token)' && \(ngrokExe) http \(target)"
            } else {
                shellCmd = "\(ngrokExe) http \(target)"
            }
        } else {
            let cloudflaredExe = SettingsStore.cloudflaredPath.isEmpty ? "cloudflared" : SettingsStore.cloudflaredPath
            shellCmd = "\(cloudflaredExe) tunnel --url \(target)"
        }
        
        let serviceID = service.id
        let cwd = URL(fileURLWithPath: NSHomeDirectory())
        let process = ProcessRunner.runInBackground(
            currentDirectoryURL: cwd,
            shellCommand: shellCmd,
            onStdoutLine: { [weak self] line in
                guard let self else { return }
                Task { @MainActor in
                    self.log(line, level: .info, for: serviceID)
                }
            },
            onStderrLine: { [weak self] line in
                guard let self else { return }
                Task { @MainActor in
                    self.log(line, level: .error, for: serviceID)
                }
            },
            onExit: { [weak self] code in
                guard let self else { return }
                Task { @MainActor in
                    self.handleExit(serviceID: serviceID, provider: provider, code: code, portMappings: [], service: service)
                }
            }
        )
        
        guard let p = process else {
            serviceStates[service.id] = .error
            let errorMsg = "Failed to start tunnel process."
            appendLog(id: service.id, text: errorMsg, level: .error)
            throw ServiceStartError.shellExecutionFailed(errorMsg)
        }
        
        activeProcesses[service.id] = p
        serviceStates[service.id] = .running
        appendLog(id: service.id, text: "Tunnel started (PID \(p.processIdentifier))", level: .system)
    }
    
    private func handleExit(serviceID: UUID, provider: Provider, code: Int32, portMappings: [PortMapping], service: Service) {
        activeProcesses.removeValue(forKey: serviceID)
        guard serviceStates[serviceID] != .stopped else { return }
        
        appendLog(id: serviceID, text: "Process exited (code \(code))", level: code == 0 ? .system : .error)
        serviceStates[serviceID] = code == 0 ? .stopped : .error
    }
    
    private func killProcessesOnPorts(_ ports: [Int], serviceID: UUID? = nil) async {
        for port in ports {
            let (_, stdout, _) = await ProcessRunner.run(
                executablePath: "/usr/sbin/lsof",
                arguments: ["-ti", "tcp:\(port)"]
            )
            let pids = stdout.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
            
            if !pids.isEmpty, let sid = serviceID {
                for pidStr in pids {
                    let (_, psOut, _) = await ProcessRunner.run(
                        executablePath: "/bin/ps",
                        arguments: ["-p", pidStr, "-o", "comm="]
                    )
                    let processName = psOut.trimmingCharacters(in: .whitespacesAndNewlines)
                    let displayName = processName.isEmpty ? "PID \(pidStr)" : "\(processName) (PID \(pidStr))"
                    appendLog(id: sid, text: "Port \(port) occupied by \(displayName) — freeing...", level: .warn)
                }
            }
            
            for pidStr in pids {
                _ = await ProcessRunner.run(executablePath: "/bin/kill", arguments: ["-9", pidStr])
            }
        }
    }
}

// MARK: - Coalescing helper

final class LogCoalescer: @unchecked Sendable {
    private let lock = NSLock()
    private var pendingLogs: [UUID: [(level: LogEntry.LogLevel, text: String)]] = [:]
    private var isFlushScheduled = false
    
    func queueLog(serviceID: UUID, text: String, level: LogEntry.LogLevel, triggerFlush: @escaping () -> Void) {
        lock.lock()
        var list = pendingLogs[serviceID] ?? []
        list.append((level, text))
        pendingLogs[serviceID] = list
        
        let shouldSchedule = !isFlushScheduled
        if shouldSchedule {
            isFlushScheduled = true
        }
        lock.unlock()
        
        if shouldSchedule {
            Task {
                try? await Task.sleep(for: .milliseconds(400))
                triggerFlush()
            }
        }
    }
    
    func takePending() -> [UUID: [(level: LogEntry.LogLevel, text: String)]] {
        lock.lock()
        defer { lock.unlock() }
        let taken = pendingLogs
        pendingLogs.removeAll()
        isFlushScheduled = false
        return taken
    }
}
