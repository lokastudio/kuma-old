import Foundation
import Darwin

private func realUserHomeDirectory() -> String? {
    guard let pw = getpwuid(getuid()) else { return nil }
    return String(cString: pw.pointee.pw_dir)
}

private let kumaCustomKubeconfigKey = "kuma.customKubeconfigPath"

private func importedKubeconfigURL() -> URL {
    let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        .appendingPathComponent("Kuma", isDirectory: true)
    return dir.appendingPathComponent("kubeconfig", isDirectory: false)
}

final class KubectlService: @unchecked Sendable {
    static let shared = KubectlService()
    private init() {}

    static let resolvedEnvironment: ResolvedEnvironment = {
        ResolvedEnvironment()
    }()

    static var customKubeconfigPath: String? {
        get { UserDefaults.standard.string(forKey: kumaCustomKubeconfigKey) }
        set { UserDefaults.standard.set(newValue, forKey: kumaCustomKubeconfigKey) }
    }

    static var resolvedKubeconfigBlockedByPermission: Bool = false

    static var effectiveKubeconfigPath: String? {
        let fm = FileManager.default

        if let custom = customKubeconfigPath, fm.fileExists(atPath: custom) { return custom }
        if resolvedKubeconfigBlockedByPermission { return nil }

        return resolvedEnvironment.kubeconfigPath
    }
    private let contextLock = NSLock()
    private var lastUsedContext: String?

    var isAvailable: Bool { Self.resolvedEnvironment.kubectlPath != nil }
    var kubeconfigExists: Bool { Self.effectiveKubeconfigPath != nil }

    static func importKubeconfig(from sourceURL: URL) throws {
        let destURL = importedKubeconfigURL()
        let fm = FileManager.default
        let dir = destURL.deletingLastPathComponent()

        if !fm.fileExists(atPath: dir.path) {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        let accessing = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessing { sourceURL.stopAccessingSecurityScopedResource() } }

        if fm.fileExists(atPath: destURL.path) { try fm.removeItem(at: destURL) }
        try fm.copyItem(at: sourceURL, to: destURL)

        customKubeconfigPath = destURL.path
        resolvedKubeconfigBlockedByPermission = false
    }


    static var kubeconfigPath: String {
        Self.effectiveKubeconfigPath ?? Self.resolvedEnvironment.kubeconfigPath ?? "~/.kube/config (not found)"
    }

    func findPodName(pattern: String, namespace: String, context: String, kubeconfigPath: String? = nil) async throws -> String {
        var args = ["get", "pods", "-n", namespace, "--no-headers"]
        if !context.isEmpty {
            args = ["--context", context] + args
        }
        let output = try await run(args, customKubeconfigPath: kubeconfigPath)

        let podName = output
            .split(separator: "\n")
            .map(String.init)
            .first { $0.contains(pattern) }
            .flatMap { $0.split(separator: " ").first.map(String.init) }

        guard let name = podName, !name.isEmpty else {
            throw KubectlError.podNotFound(pattern: pattern, namespace: namespace)
        }

        return name
    }

    /// Start a kubectl port-forward process. Uses ProcessRunner infrastructure
    /// for consistent environment, process registry tracking, and lifecycle management.
    func startPortForward(
        podName: String,
        namespace: String,
        context: String,
        portMappings: [PortMapping],
        kubeconfigPath: String? = nil,
        onLog: @escaping @Sendable (LogEntry) -> Void,
        onExit: @escaping @Sendable (Int32) -> Void
    ) throws -> Process {
        guard isAvailable else { throw KubectlError.kubectlNotFound }
        guard !portMappings.isEmpty else { throw KubectlError.noPortMappings }

        let kubectlPath = Self.resolvedEnvironment.kubectlPath ?? "/usr/local/bin/kubectl"
        let portArgs = portMappings.map { "\($0.localPort):\($0.remotePort)" }
        var args = ["port-forward", podName] + portArgs + ["-n", namespace]
        if !context.isEmpty {
            args = ["--context", context] + args
        }
        
        let env = Self.effectiveKubectlEnvironment(customKubeconfigPath: kubeconfigPath)
        
        // Use ProcessRunner.runAsyncInProcessGroup for consistent process management,
        // registry tracking, and environment construction.
        let process = ProcessRunner.runAsyncInProcessGroup(
            executablePath: kubectlPath,
            arguments: args,
            environment: env,
            onStdoutLine: { line in
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                onLog(LogEntry(id: UUID(), timestamp: Date(), level: .info, message: trimmed))
            },
            onStderrLine: { line in
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                let level: LogEntry.LogLevel = trimmed.lowercased().contains("error") ? .error : .info
                onLog(LogEntry(id: UUID(), timestamp: Date(), level: level, message: trimmed))
            },
            onExit: onExit
        )
        
        guard let process else {
            throw KubectlError.commandFailed(output: "Failed to start kubectl port-forward process", code: -1)
        }
        
        return process
    }

    func listContexts(customKubeconfigPath: String? = nil) async throws -> [String] {
        let output = try await run(["config", "view", "--output", "jsonpath={.contexts[*].name}"], customKubeconfigPath: customKubeconfigPath)
        return output.split(separator: " ").map(String.init).filter { !$0.isEmpty }
    }

    func parseContexts(from content: String) async throws -> [String] {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("kubeconfig-parse-\(UUID().uuidString)")
        try content.data(using: .utf8)?.write(to: tempFile)
        defer { try? FileManager.default.removeItem(at: tempFile) }
        return try await listContexts(customKubeconfigPath: tempFile.path)
    }

    func testConnection(kubeConfigContent: String, context: String?) async throws -> Bool {
        let tempDir = FileManager.default.temporaryDirectory
        let tempFile = tempDir.appendingPathComponent("kubeconfig-test-\(UUID().uuidString)")
        try kubeConfigContent.data(using: .utf8)?.write(to: tempFile)
        defer { try? FileManager.default.removeItem(at: tempFile) }
        
        let executablePath = Self.resolvedEnvironment.kubectlPath ?? "/usr/bin/kubectl"
        
        var arguments = ["--kubeconfig", tempFile.path, "api-versions", "--request-timeout=5s"]
        if let ctx = context, !ctx.isEmpty {
            arguments.append(contentsOf: ["--context", ctx])
        }
        
        let (code, _, _) = await ProcessRunner.run(
            executablePath: executablePath,
            arguments: arguments
        )
        return code == 0
    }

    func currentContext(customKubeconfigPath: String? = nil) async throws -> String {
        try await run(["config", "current-context"], customKubeconfigPath: customKubeconfigPath)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func runDiagnostic(customKubeconfigPath: String? = nil) async -> DiagnosticResult {
        let env = Self.resolvedEnvironment
        var effectiveKubeconfig = customKubeconfigPath ?? Self.effectiveKubeconfigPath
        var lines: [String] = []

        lines.append("kubectl: \(env.kubectlPath ?? "NOT FOUND")")
        lines.append("kubeconfig (effective): \(effectiveKubeconfig ?? "NOT FOUND")")

        if let customPath = customKubeconfigPath {
            lines.append("kubeconfig (custom path): \(customPath)")
        } else if Self.customKubeconfigPath != nil {
            lines.append("kubeconfig (custom override): \(Self.customKubeconfigPath!)")
        }

        lines.append("HOME: \(env.home)")
        lines.append("PATH injected: \(env.path)")

        if let kubeconfigPath = effectiveKubeconfig {
            lines.append("kubeconfig exists: \(FileManager.default.fileExists(atPath: kubeconfigPath))")
        }

        var contexts: [String] = []
        do {
            contexts = try await listContexts(customKubeconfigPath: effectiveKubeconfig)
            lines.append("contexts (\(contexts.count)): \(contexts.joined(separator: ", "))")
        } catch {
            let errText = error.localizedDescription
            lines.append("contexts error: \(errText)")

            if errText.contains("operation not permitted") {
                Self.resolvedKubeconfigBlockedByPermission = true
                effectiveKubeconfig = nil
                lines.append("→ App cannot read this path (sandbox). Use \"Import\" to use a copy inside the app.")
            }
        }

        var currentCtx = ""
        if effectiveKubeconfig != nil {
            do {
                currentCtx = try await currentContext(customKubeconfigPath: effectiveKubeconfig)
                lines.append("current context: \(currentCtx)")
            } catch {
                lines.append("current context error: \(error.localizedDescription)")
            }
        }

        return DiagnosticResult(
            kubectlPath: env.kubectlPath,
            kubeconfigPath: effectiveKubeconfig,
            contexts: contexts,
            currentContext: currentCtx,
            log: lines.joined(separator: "\n")
        )
    }

    func run(_ arguments: [String], customKubeconfigPath: String? = nil) async throws -> String {
        guard let kubectlPath = Self.resolvedEnvironment.kubectlPath else {
            throw KubectlError.kubectlNotFound
        }
        let env = Self.effectiveKubectlEnvironment(customKubeconfigPath: customKubeconfigPath)
        let (code, stdout, stderr) = await ProcessRunner.run(
            executablePath: kubectlPath,
            arguments: arguments,
            environment: env
        )
        if code == 0 {
            return stdout
        }
        throw KubectlError.commandFailed(
            output: (stderr.isEmpty ? stdout : stderr).trimmingCharacters(in: .whitespacesAndNewlines),
            code: code
        )
    }

    private static func effectiveKubectlEnvironment(customKubeconfigPath: String? = nil) -> [String: String] {
        var env: [String: String] = [:]
        if let kc = customKubeconfigPath ?? Self.effectiveKubeconfigPath {
            env["KUBECONFIG"] = kc
        }
        return env
    }
}

struct ResolvedEnvironment: Sendable {
    let home: String
    let path: String
    let kubectlPath: String?
    let kubeconfigPath: String?

    init() {
        let fm = FileManager.default
        let homeURL = fm.homeDirectoryForCurrentUser
        home = homeURL.path

        path = ProcessRunner.pathForSubprocess

        let kubectlCandidates = [
            "/opt/homebrew/bin/kubectl",
            "/usr/local/bin/kubectl",
            "/usr/bin/kubectl",
            homeURL.appendingPathComponent(".rd/bin/kubectl").path,
            homeURL.appendingPathComponent("bin/kubectl").path
        ]
        kubectlPath = kubectlCandidates.first { fm.fileExists(atPath: $0) }

        let kubeconfigCandidates: [String] = {
            var candidates: [String] = []
            if let envKubeconfig = ProcessInfo.processInfo.environment["KUBECONFIG"], !envKubeconfig.isEmpty {
                candidates.append(contentsOf: envKubeconfig.split(separator: ":").map(String.init))
            }
            if let realHome = realUserHomeDirectory() {
                candidates.append((realHome as NSString).appendingPathComponent(".kube/config"))
            }
            candidates.append(homeURL.appendingPathComponent(".kube/config").path)
            if let realHome = realUserHomeDirectory() {
                candidates.append((realHome as NSString).appendingPathComponent(".kube/config.rancher"))
            }
            candidates.append(homeURL.appendingPathComponent(".kube/config.rancher").path)
            return candidates
        }()
        kubeconfigPath = kubeconfigCandidates.first { fm.fileExists(atPath: $0) }
    }
}

struct DiagnosticResult: Sendable {
    let kubectlPath: String?
    let kubeconfigPath: String?
    let contexts: [String]
    let currentContext: String
    let log: String
}

enum KubectlError: LocalizedError {
    case podNotFound(pattern: String, namespace: String)
    case commandFailed(output: String, code: Int32)
    case kubectlNotFound
    case noPortMappings

    var errorDescription: String? {
        switch self {
        case .podNotFound(let p, let ns):
            return "No pod matching '\(p)' in namespace '\(ns)'"
        case .commandFailed(let out, let code):
            return "kubectl exited (\(code)): \(out)"
        case .kubectlNotFound:
            return "kubectl not found. Install: brew install kubectl"
        case .noPortMappings:
            return "No port mappings configured"
        }
    }
}
