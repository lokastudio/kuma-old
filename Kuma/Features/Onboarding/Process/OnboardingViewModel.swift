import SwiftUI
import Foundation
import Observation
@Observable
@MainActor
final class OnboardingViewModel {
    var currentStep: Int = 0
    var isScanningDependencies: Bool = false

    /// Core service engine dependencies (Step 1)
    var engineDependencies: [SystemDependency] = []
    /// Optional tunneling dependencies (Step 2)
    var tunnelingDependencies: [SystemDependency] = []

    let totalSteps: Int = 4  // Welcome, Engines, Tunneling, Ready

    init() {}

    func startDependencyScan(isManualRescan: Bool = false) async {
        isScanningDependencies = true

        let status = await DependencyChecker.checkAll()

        // Resolve actual paths for display
        async let kubectlPath = DependencyChecker.resolvedPath(for: "kubectl")
        async let dockerPath = DependencyChecker.resolvedPath(for: "docker")
        async let podmanPath = DependencyChecker.resolvedPath(for: "podman")
        async let cloudflaredPath = DependencyChecker.resolvedPath(for: "cloudflared")
        async let ngrokPath = DependencyChecker.resolvedPath(for: "ngrok")

        let paths = await (kubectlPath, dockerPath, podmanPath, cloudflaredPath, ngrokPath)

        if isManualRescan {
            // Only add a slight duration (450ms) when user explicitly clicks Re-scan
            try? await Task.sleep(nanoseconds: 450_000_000)
        }

        engineDependencies = [
            SystemDependency(
                id: "kubectl",
                name: "Kubernetes CLI (kubectl)",
                iconName: "network",
                isInstalled: status.kubectlInstalled,
                path: paths.0,
                category: .engine,
                description: "Enables Kubernetes Port-Forward provider",
                settingsKey: SettingsStore.kubectlPathKey
            ),
            SystemDependency(
                id: "kubeconfig",
                name: "Kubeconfig File",
                iconName: "doc.text.fill",
                isInstalled: status.kubeconfigExists,
                path: status.kubeconfigExists ? "~/.kube/config" : nil,
                category: .engine,
                description: "Cluster configuration for Kubernetes",
                settingsKey: SettingsStore.customKubeconfigPathKey
            ),
            SystemDependency(
                id: "docker",
                name: "Docker Engine & Compose",
                iconName: "shippingbox.fill",
                isInstalled: status.dockerInstalled,
                path: paths.1,
                category: .engine,
                description: "Enables Docker Compose provider",
                settingsKey: SettingsStore.dockerPathKey
            ),
            SystemDependency(
                id: "podman",
                name: "Podman Engine",
                iconName: "cylinder.split.1x2.fill",
                isInstalled: status.podmanInstalled,
                path: paths.2,
                category: .engine,
                description: "Enables Podman Compose provider",
                settingsKey: SettingsStore.podmanPathKey
            )
        ]

        tunnelingDependencies = [
            SystemDependency(
                id: "cloudflared",
                name: "Cloudflare Tunnel (cloudflared)",
                iconName: "cloud.bolt.fill",
                isInstalled: status.cloudflaredInstalled,
                path: paths.3,
                category: .tunneling,
                description: "Enables Public Tunnel via Cloudflare",
                settingsKey: SettingsStore.cloudflaredPathKey
            ),
            SystemDependency(
                id: "ngrok",
                name: "ngrok Tunnel",
                iconName: "globe",
                isInstalled: status.ngrokInstalled,
                path: paths.4,
                category: .tunneling,
                description: "Enables Public Tunnel via ngrok",
                settingsKey: SettingsStore.ngrokPathKey
            )
        ]

        isScanningDependencies = false
    }

    /// Called when user manually sets a path via Browse button
    func setCustomPath(for dependency: SystemDependency, path: String) {
        UserDefaults.standard.set(path, forKey: dependency.settingsKey)
        // Re-scan to update status
        Task { await startDependencyScan() }
    }

    func nextStep() {
        if currentStep < totalSteps - 1 { currentStep += 1 }
    }

    func prevStep() {
        if currentStep > 0 { currentStep -= 1 }
    }
}
