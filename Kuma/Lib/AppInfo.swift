import Foundation

/// Centralized access to application metadata (version, build number, bundle ID).
enum AppInfo {
    /// Marketing version string (e.g., "1.0.0").
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
    
    /// Build version number (e.g., "1").
    static var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
    
    /// User-facing formatted version string (e.g., "Version 1.0.0 (1)").
    static var formattedVersion: String {
        "Version \(version) (\(build))"
    }
    
    /// Application Bundle Identifier (e.g., "app.kuma.desktop").
    static var bundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? "app.kuma.desktop"
    }
}
