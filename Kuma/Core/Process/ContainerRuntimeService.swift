import Foundation

final class ContainerRuntimeService: Sendable {
    static let shared = ContainerRuntimeService()
    private init() {}

    private func resolveComposePath(type: ProviderType) -> (executable: String, argumentsPrefix: [String])? {
        let fm = FileManager.default
        if type == .podman {
            let podmanComposeCandidates = ["/opt/homebrew/bin/podman-compose", "/usr/local/bin/podman-compose", "/usr/bin/podman-compose"]
            for path in podmanComposeCandidates where fm.isExecutableFile(atPath: path) {
                return (path, [])
            }
            let podmanCandidates = ["/opt/homebrew/bin/podman", "/usr/local/bin/podman", "/usr/bin/podman"]
            for path in podmanCandidates where fm.isExecutableFile(atPath: path) {
                return (path, ["compose"])
            }
        } else {
            let dockerCandidates = ["/opt/homebrew/bin/docker", "/usr/local/bin/docker", "/usr/bin/docker"]
            for path in dockerCandidates where fm.isExecutableFile(atPath: path) {
                return (path, ["compose"])
            }
        }
        return nil
    }

    private func composeDirectory(for provider: Provider) -> URL? {
        let fm = FileManager.default
        do {
            let appSupportURL = try fm.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let dir = appSupportURL.appendingPathComponent("Kuma", isDirectory: true)
                .appendingPathComponent("containers", isDirectory: true)
                .appendingPathComponent(provider.id.uuidString, isDirectory: true)

            if !fm.fileExists(atPath: dir.path) {
                try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
            }
            return dir
        } catch {
            return nil
        }
    }

    private func writeComposeFile(for provider: Provider) -> URL? {
        guard let yaml = provider.yamlConfig else { return nil }
        guard let dir = composeDirectory(for: provider) else { return nil }
        let fileURL = dir.appendingPathComponent("docker-compose.yml")
        do {
            try yaml.write(to: fileURL, atomically: true, encoding: .utf8)
            return fileURL
        } catch {
            return nil
        }
    }

    func runContainer(
        provider: Provider,
        onLog: (@Sendable (String) -> Void)? = nil
    ) async -> (success: Bool, output: String, stderr: String, binaryResolved: Bool) {
        guard let composeSetup = resolveComposePath(type: provider.type) else {
            return (false, "", "\(provider.type.rawValue) or compose command not found", false)
        }

        guard let composeFile = writeComposeFile(for: provider) else {
            return (false, "", "Failed to write docker-compose.yml file", true)
        }

        let args = composeSetup.argumentsPrefix + ["-f", composeFile.path, "up", "-d"]

        let (code, stdout, stderr) = await ProcessRunner.run(
            executablePath: composeSetup.executable,
            arguments: args,
            onStdoutLine: onLog,
            onStderrLine: onLog
        )

        let out = (stdout + "\n" + stderr).trimmingCharacters(in: .whitespacesAndNewlines)
        return (code == 0, out, stderr, true)
    }

    func stopContainer(provider: Provider) async -> (success: Bool, stderr: String) {
        guard let composeSetup = resolveComposePath(type: provider.type) else {
            return (false, "\(provider.type.rawValue) or compose command not found")
        }

        guard let dir = composeDirectory(for: provider) else {
            return (false, "Failed to locate compose directory")
        }
        let composeFile = dir.appendingPathComponent("docker-compose.yml")
        guard FileManager.default.fileExists(atPath: composeFile.path) else {
            return (true, "")
        }

        let args = composeSetup.argumentsPrefix + ["-f", composeFile.path, "down"]

        let (code, _, stderr) = await ProcessRunner.run(
            executablePath: composeSetup.executable,
            arguments: args
        )

        return (code == 0, stderr)
    }

    func isContainerRunning(provider: Provider) async -> Bool {
        guard let composeSetup = resolveComposePath(type: provider.type) else { return false }
        guard let dir = composeDirectory(for: provider) else { return false }
        let composeFile = dir.appendingPathComponent("docker-compose.yml")
        guard FileManager.default.fileExists(atPath: composeFile.path) else { return false }

        let args = composeSetup.argumentsPrefix + ["-f", composeFile.path, "ps", "-q"]
        let (code, stdout, _) = await ProcessRunner.run(
            executablePath: composeSetup.executable,
            arguments: args
        )
        if code != 0 { return false }
        return !stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func userFacingRunFailureMessage(type: ProviderType, stderr: String, stdout: String) -> String {
        let raw = (stderr + "\n" + stdout).trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = raw.lowercased()
        switch type {
        case .podman:
            if raw.isEmpty { return "Podman isn’t running. In Terminal run: podman machine start" }
            if lower.contains("connection") || lower.contains("machine") || lower.contains("not running") || lower.contains("doesn't exist") || lower.contains("not found") || lower.contains("in path") || lower.contains("operation not permitted") || lower.contains("lstat") {
                return "Podman isn’t running. In Terminal run: podman machine start"
            }
        case .docker:
            if raw.isEmpty { return "Docker isn’t running. Open Docker Desktop or run in Terminal: open -a Docker" }
            if lower.contains("cannot connect") || lower.contains("daemon") || lower.contains("not running") || lower.contains("not found") || lower.contains("operation not permitted") || lower.contains("lstat") {
                return "Docker isn’t running. Open Docker Desktop or run in Terminal: open -a Docker"
            }
        default:
            break
        }
        return raw.isEmpty ? "\(type.rawValue) failed to run compose configuration" : raw
    }
}
