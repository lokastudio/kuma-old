import Foundation

public struct DependencyStatus: Sendable, Codable {
    public var kubectlInstalled: Bool
    public var kubeconfigExists: Bool
    public var dockerInstalled: Bool
    public var podmanInstalled: Bool
    public var cloudflaredInstalled: Bool
    public var ngrokInstalled: Bool
    
    public init(
        kubectlInstalled: Bool,
        kubeconfigExists: Bool,
        dockerInstalled: Bool,
        podmanInstalled: Bool,
        cloudflaredInstalled: Bool = false,
        ngrokInstalled: Bool = false
    ) {
        self.kubectlInstalled = kubectlInstalled
        self.kubeconfigExists = kubeconfigExists
        self.dockerInstalled = dockerInstalled
        self.podmanInstalled = podmanInstalled
        self.cloudflaredInstalled = cloudflaredInstalled
        self.ngrokInstalled = ngrokInstalled
    }
}

enum DependencyChecker {
    /// Checks if a command executable is available in common macOS path locations or at custom path
    static func isCommandInstalled(_ command: String, customPath: String? = nil) async -> Bool {
        return await resolvedPath(for: command, customPath: customPath) != nil
    }
    
    static func resolvedPath(for command: String, customPath: String? = nil) async -> String? {
        let fm = FileManager.default
        if let customPath = customPath, !customPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if fm.fileExists(atPath: customPath) && fm.isExecutableFile(atPath: customPath) {
                return customPath
            }
        }
        
        let env = ProcessInfo.processInfo.environment
        var customEnv = env
        customEnv["PATH"] = ProcessRunner.pathForSubprocess
        
        let (code, stdout, _) = await ProcessRunner.run(
            executablePath: "/usr/bin/which",
            arguments: [command],
            environment: customEnv
        )
        guard code == 0 else { return nil }
        let path = stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        return (path.isEmpty || !fm.fileExists(atPath: path)) ? nil : path
    }
    
    /// Checks if ~/.kube/config or KUBECONFIG env variable exists or custom path set
    static func isKubeconfigPresent(customPath: String? = nil) -> Bool {
        let fm = FileManager.default
        if let customPath = customPath, !customPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return fm.fileExists(atPath: customPath)
        }
        
        // 1. Env variable KUBECONFIG
        if let envKube = envKubeconfigPath(), !envKube.isEmpty {
            let paths = envKube.split(separator: ":").map(String.init)
            if paths.contains(where: { fm.fileExists(atPath: $0) }) {
                return true
            }
        }
        
        // 2. Default ~/.kube/config path
        if let realHome = realUserHomeDirectory() {
            let kubeconfigPath = (realHome as NSString).appendingPathComponent(".kube/config")
            if fm.fileExists(atPath: kubeconfigPath) { return true }
        }
        
        let homeURL = fm.homeDirectoryForCurrentUser
        let kubeconfigPath = homeURL.appendingPathComponent(".kube/config").path
        return fm.fileExists(atPath: kubeconfigPath)
    }
    
    private static func envKubeconfigPath() -> String? {
        return ProcessInfo.processInfo.environment["KUBECONFIG"]
    }
    
    private static func realUserHomeDirectory() -> String? {
        guard let pw = getpwuid(getuid()) else { return nil }
        return String(cString: pw.pointee.pw_dir)
    }
    
    /// Run all startup check validations at once
    static func checkAll() async -> DependencyStatus {
        let kubectlPath = UserDefaults.standard.string(forKey: SettingsStore.kubectlPathKey)
        let customKubeconfig = UserDefaults.standard.string(forKey: SettingsStore.customKubeconfigPathKey)
        let dockerPath = UserDefaults.standard.string(forKey: SettingsStore.dockerPathKey)
        let podmanPath = UserDefaults.standard.string(forKey: SettingsStore.podmanPathKey)
        let cloudflaredPath = UserDefaults.standard.string(forKey: SettingsStore.cloudflaredPathKey)
        let ngrokPath = UserDefaults.standard.string(forKey: SettingsStore.ngrokPathKey)

        async let kubectl = isCommandInstalled("kubectl", customPath: kubectlPath)
        async let docker = isCommandInstalled("docker", customPath: dockerPath)
        async let podman = isCommandInstalled("podman", customPath: podmanPath)
        async let cloudflared = isCommandInstalled("cloudflared", customPath: cloudflaredPath)
        async let ngrok = isCommandInstalled("ngrok", customPath: ngrokPath)
        let kubeconfig = isKubeconfigPresent(customPath: customKubeconfig)
        
        return await DependencyStatus(
            kubectlInstalled: kubectl,
            kubeconfigExists: kubeconfig,
            dockerInstalled: docker,
            podmanInstalled: podman,
            cloudflaredInstalled: cloudflared,
            ngrokInstalled: ngrok
        )
    }
}
