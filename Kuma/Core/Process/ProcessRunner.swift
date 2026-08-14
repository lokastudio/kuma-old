@preconcurrency import Foundation

private final class PipeBufferState: @unchecked Sendable {
    let lock = NSLock()
    nonisolated(unsafe) var outData = Data()
    nonisolated(unsafe) var errData = Data()

    nonisolated init() {}

    nonisolated func appendOut(_ data: Data) {
        lock.lock()
        defer { lock.unlock() }
        outData.append(data)
    }

    nonisolated func appendErr(_ data: Data) {
        lock.lock()
        defer { lock.unlock() }
        errData.append(data)
    }

    nonisolated func takeAll() -> (out: String, err: String) {
        lock.lock()
        defer { lock.unlock() }
        let out = String(data: outData, encoding: .utf8) ?? ""
        let err = String(data: errData, encoding: .utf8) ?? ""
        return (out, err)
    }

    nonisolated func appendRemaining(outHandle: FileHandle, errHandle: FileHandle) {
        lock.lock()
        defer { lock.unlock() }
        outData.append(outHandle.readDataToEndOfFile())
        errData.append(errHandle.readDataToEndOfFile())
    }
}

private final class PipeStreamState: @unchecked Sendable {
    let lock = NSLock()
    nonisolated(unsafe) var outData = Data()
    nonisolated(unsafe) var errData = Data()
    nonisolated(unsafe) var outLineBuffer = ""
    nonisolated(unsafe) var errLineBuffer = ""
    let onStdoutLine: (@Sendable (String) -> Void)?
    let onStderrLine: (@Sendable (String) -> Void)?

    nonisolated init(onStdoutLine: (@Sendable (String) -> Void)?, onStderrLine: (@Sendable (String) -> Void)?) {
        self.onStdoutLine = onStdoutLine
        self.onStderrLine = onStderrLine
    }

    private nonisolated static func flushLines(buffer: inout String, chunk: String, callback: (@Sendable (String) -> Void)?) {
        buffer += chunk
        while let newlineIndex = buffer.firstIndex(of: "\n") {
            let line = String(buffer[..<newlineIndex])
            buffer.removeSubrange(...newlineIndex)
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                callback?(trimmed)
            }
        }
    }

    nonisolated func appendOut(_ data: Data) {
        lock.lock()
        outData.append(data)
        let str = String(data: data, encoding: .utf8)
        let callback = onStdoutLine
        if let s = str {
            Self.flushLines(buffer: &outLineBuffer, chunk: s, callback: callback)
        }
        lock.unlock()
    }

    nonisolated func appendErr(_ data: Data) {
        lock.lock()
        errData.append(data)
        let str = String(data: data, encoding: .utf8)
        let callback = onStderrLine
        if let s = str {
            Self.flushLines(buffer: &errLineBuffer, chunk: s, callback: callback)
        }
        lock.unlock()
    }

    nonisolated func finish(outHandle: FileHandle, errHandle: FileHandle) {
        lock.lock()
        let outRemain = outHandle.readDataToEndOfFile()
        let errRemain = errHandle.readDataToEndOfFile()
        outData.append(outRemain)
        errData.append(errRemain)
        let outCb = onStdoutLine
        let errCb = onStderrLine
        if let s = String(data: outRemain, encoding: .utf8) {
            Self.flushLines(buffer: &outLineBuffer, chunk: s, callback: outCb)
        }
        let outTail = outLineBuffer
        outLineBuffer = ""
        if let s = String(data: errRemain, encoding: .utf8) {
            Self.flushLines(buffer: &errLineBuffer, chunk: s, callback: errCb)
        }
        let errTail = errLineBuffer
        errLineBuffer = ""
        lock.unlock()
        if !outTail.isEmpty { outCb?(outTail) }
        if !errTail.isEmpty { errCb?(errTail) }
    }

    nonisolated func takeAll() -> (out: String, err: String) {
        lock.lock()
        defer { lock.unlock() }
        let out = String(data: outData, encoding: .utf8) ?? ""
        let err = String(data: errData, encoding: .utf8) ?? ""
        return (out, err)
    }
}

enum ProcessRunner {

    /// Cached user shell PATH resolved once via interactive login shell.
    /// This captures nvm/fnm/pyenv/rbenv paths from .zshrc/.zprofile.
    private nonisolated(unsafe) static var _cachedUserPath: String?
    private nonisolated static let pathLock = NSLock()

    /// Resolve the user's actual interactive login shell PATH.
    /// Runs `/bin/zsh -ilc 'echo $PATH'` once and caches the result.
    nonisolated static func resolveUserShellPath() -> String {
        pathLock.lock()
        if let cached = _cachedUserPath {
            pathLock.unlock()
            return cached
        }
        pathLock.unlock()

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-ilc", "echo $PATH"]

        var env: [String: String] = [:]
        env["HOME"] = FileManager.default.homeDirectoryForCurrentUser.path
        env["USER"] = ProcessInfo.processInfo.environment["USER"] ?? NSUserName()
        env["SHELL"] = "/bin/zsh"
        process.environment = env

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        var resolved: String?
        do {
            try process.run()
            process.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let output = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
               !output.isEmpty {
                resolved = output
            }
        } catch {
            // Fall through
        }

        let fallback = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]
            .joined(separator: ":")

        let result = resolved ?? fallback

        pathLock.lock()
        _cachedUserPath = result
        pathLock.unlock()

        return result
    }

    /// PATH for subprocesses — uses sniffed user shell PATH.
    nonisolated static var pathForSubprocess: String {
        resolveUserShellPath()
    }

    /// Run binary directly; returns (exitCode, stdout, stderr).
    static func run(
        executablePath: String,
        arguments: [String],
        environment: [String: String]? = nil,
        currentDirectoryURL: URL? = nil
    ) async -> (Int32, String, String) {
        await Task.detached {
            await withCheckedContinuation { cont in
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executablePath)
                process.arguments = arguments
                var env = ProcessInfo.processInfo.environment
                env["PATH"] = Self.pathForSubprocess
                if let custom = environment {
                    custom.forEach { env[$0.key] = $0.value }
                }
                process.environment = env
                if let cwd = currentDirectoryURL {
                    process.currentDirectoryURL = cwd
                }
                let outPipe = Pipe()
                let errPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = errPipe

                let state = PipeBufferState()

                outPipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    guard !data.isEmpty else { return }
                    state.appendOut(data)
                }
                errPipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    guard !data.isEmpty else { return }
                    state.appendErr(data)
                }

                process.terminationHandler = { _ in
                    outPipe.fileHandleForReading.readabilityHandler = nil
                    errPipe.fileHandleForReading.readabilityHandler = nil
                    state.appendRemaining(outHandle: outPipe.fileHandleForReading, errHandle: errPipe.fileHandleForReading)
                    let (out, err) = state.takeAll()
                    cont.resume(returning: (process.terminationStatus, out, err))
                }
                do {
                    try process.run()
                } catch {
                    outPipe.fileHandleForReading.readabilityHandler = nil
                    errPipe.fileHandleForReading.readabilityHandler = nil
                    cont.resume(returning: (-1, "", error.localizedDescription))
                }
            }
        }.value
    }

    /// Run binary with optional line callbacks and stdin; returns full output on exit.
    static func run(
        executablePath: String,
        arguments: [String],
        environment: [String: String]? = nil,
        currentDirectoryURL: URL? = nil,
        stdinData: Data? = nil,
        onStdoutLine: (@Sendable (String) -> Void)? = nil,
        onStderrLine: (@Sendable (String) -> Void)? = nil
    ) async -> (Int32, String, String) {
        await Task.detached {
            await withCheckedContinuation { cont in
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executablePath)
                process.arguments = arguments
                var env = ProcessInfo.processInfo.environment
                env["PATH"] = Self.pathForSubprocess
                if let custom = environment {
                    custom.forEach { env[$0.key] = $0.value }
                }
                process.environment = env
                if let cwd = currentDirectoryURL {
                    process.currentDirectoryURL = cwd
                }
                let outPipe = Pipe()
                let errPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = errPipe
                if let input = stdinData {
                    let inPipe = Pipe()
                    process.standardInput = inPipe
                    DispatchQueue.global(qos: .userInitiated).async {
                        inPipe.fileHandleForWriting.write(input)
                        try? inPipe.fileHandleForWriting.close()
                    }
                }

                let state = PipeStreamState(onStdoutLine: onStdoutLine, onStderrLine: onStderrLine)

                outPipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    guard !data.isEmpty else { return }
                    state.appendOut(data)
                }
                errPipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    guard !data.isEmpty else { return }
                    state.appendErr(data)
                }

                process.terminationHandler = { _ in
                    outPipe.fileHandleForReading.readabilityHandler = nil
                    errPipe.fileHandleForReading.readabilityHandler = nil
                    state.finish(outHandle: outPipe.fileHandleForReading, errHandle: errPipe.fileHandleForReading)
                    let (out, err) = state.takeAll()
                    cont.resume(returning: (process.terminationStatus, out, err))
                }
                do {
                    try process.run()
                } catch {
                    outPipe.fileHandleForReading.readabilityHandler = nil
                    errPipe.fileHandleForReading.readabilityHandler = nil
                    cont.resume(returning: (-1, "", error.localizedDescription))
                }
            }
        }.value
    }

    static func runShell(command: String, environment: [String: String]? = nil) async -> (Int32, String, String) {
        await Task.detached {
            await withCheckedContinuation { cont in
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/bin/zsh")
                process.arguments = ["-l", "-c", command]
                var env = ProcessInfo.processInfo.environment
                env["HOME"] = FileManager.default.homeDirectoryForCurrentUser.path
                env["PATH"] = Self.pathForSubprocess
                environment?.forEach { env[$0.key] = $0.value }
                process.environment = env
                let outPipe = Pipe()
                let errPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = errPipe

                let state = PipeBufferState()

                outPipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    guard !data.isEmpty else { return }
                    state.appendOut(data)
                }
                errPipe.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    guard !data.isEmpty else { return }
                    state.appendErr(data)
                }

                process.terminationHandler = { _ in
                    outPipe.fileHandleForReading.readabilityHandler = nil
                    errPipe.fileHandleForReading.readabilityHandler = nil
                    state.appendRemaining(outHandle: outPipe.fileHandleForReading, errHandle: errPipe.fileHandleForReading)
                    let (out, err) = state.takeAll()
                    cont.resume(returning: (process.terminationStatus, out, err))
                }
                do {
                    try process.run()
                } catch {
                    outPipe.fileHandleForReading.readabilityHandler = nil
                    errPipe.fileHandleForReading.readabilityHandler = nil
                    cont.resume(returning: (-1, "", error.localizedDescription))
                }
            }
        }.value
    }

    /// Run shell command in directory in background; streams by line, onExit when done. Returns Process or nil. pathOverride sets PATH (e.g. for npm/node).
    static func runInBackground(
        currentDirectoryURL: URL,
        shellCommand: String,
        pathOverride: String? = nil,
        onStdoutLine: @escaping @Sendable (String) -> Void,
        onStderrLine: @escaping @Sendable (String) -> Void,
        onExit: @escaping @Sendable (Int32) -> Void
    ) -> Process? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-l", "-c", shellCommand]
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = FileManager.default.homeDirectoryForCurrentUser.path
        env["PATH"] = pathOverride ?? pathForSubprocess
        process.environment = env
        process.currentDirectoryURL = currentDirectoryURL

        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe

        let state = PipeStreamState(onStdoutLine: onStdoutLine, onStderrLine: onStderrLine)

        outPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }
            state.appendOut(data)
        }
        errPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }
            state.appendErr(data)
        }

        process.terminationHandler = { _ in
            outPipe.fileHandleForReading.readabilityHandler = nil
            errPipe.fileHandleForReading.readabilityHandler = nil
            state.finish(outHandle: outPipe.fileHandleForReading, errHandle: errPipe.fileHandleForReading)
            onExit(process.terminationStatus)
        }

        do {
            try process.run()
            return process
        } catch {
            outPipe.fileHandleForReading.readabilityHandler = nil
            errPipe.fileHandleForReading.readabilityHandler = nil
            onExit(-1)
            return nil
        }
    }

    /// Run sync wrapper.
    static func runSync(
        executablePath: String,
        arguments: [String],
        environment: [String: String]? = nil,
        currentDirectoryPath: String? = nil
    ) -> (exitCode: Int32, stdout: String, stderr: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        if let env = environment {
            process.environment = env
        }
        if let dir = currentDirectoryPath {
            process.currentDirectoryURL = URL(fileURLWithPath: dir)
        }
        
        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe
        
        let state = PipeBufferState()
        outPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty {
                outPipe.fileHandleForReading.readabilityHandler = nil
            } else {
                state.appendOut(data)
            }
        }
        errPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty {
                errPipe.fileHandleForReading.readabilityHandler = nil
            } else {
                state.appendErr(data)
            }
        }
        
        do {
            try process.run()
            process.waitUntilExit()
            state.appendRemaining(outHandle: outPipe.fileHandleForReading, errHandle: errPipe.fileHandleForReading)
            let logs = state.takeAll()
            return (process.terminationStatus, logs.out, logs.err)
        } catch {
            let logs = state.takeAll()
            return (-1, logs.out, logs.err + "\nError running process: \(error.localizedDescription)")
        }
    }

    @discardableResult
    static func runAsyncInProcessGroup(
        executablePath: String,
        arguments: [String],
        environment: [String: String]? = nil,
        currentDirectoryPath: String? = nil,
        onStdoutLine: (@Sendable (String) -> Void)? = nil,
        onStderrLine: (@Sendable (String) -> Void)? = nil,
        onExit: @escaping @Sendable (Int32) -> Void
    ) -> Process? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        if let env = environment {
            process.environment = env
        }
        if let dir = currentDirectoryPath {
            process.currentDirectoryURL = URL(fileURLWithPath: dir)
        }
        process.qualityOfService = .userInitiated
        
        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe
        
        let state = PipeStreamState(onStdoutLine: onStdoutLine, onStderrLine: onStderrLine)
        outPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty {
                outPipe.fileHandleForReading.readabilityHandler = nil
            } else {
                state.appendOut(data)
            }
        }
        errPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty {
                errPipe.fileHandleForReading.readabilityHandler = nil
            } else {
                state.appendErr(data)
            }
        }
        process.terminationHandler = { p in
            outPipe.fileHandleForReading.readabilityHandler = nil
            errPipe.fileHandleForReading.readabilityHandler = nil
            state.finish(outHandle: outPipe.fileHandleForReading, errHandle: errPipe.fileHandleForReading)
            onExit(p.terminationStatus)
        }
        
        do {
            try process.run()
            return process
        } catch {
            outPipe.fileHandleForReading.readabilityHandler = nil
            errPipe.fileHandleForReading.readabilityHandler = nil
            onExit(-1)
            return nil
        }
    }

    static func terminateProcessGroup(_ process: Process, escalationTimeout: TimeInterval = 2.0) {
        let pid = process.processIdentifier
        guard pid > 0 else { return }
        kill(-pid, SIGTERM)
        if process.isRunning {
            process.terminate()
        }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + escalationTimeout) {
            if process.isRunning {
                kill(-pid, SIGKILL)
            }
        }
    }
}
