import AppKit

/// Helper for enforcing a single running instance of Kuma on macOS.
final class SingleInstanceHelper {
    
    /// Detects if the current process is running inside an XCTest environment.
    static var isTesting: Bool {
        if NSClassFromString("XCTestCase") != nil {
            return true
        }
        let env = ProcessInfo.processInfo.environment
        if env["XCTestConfigurationFilePath"] != nil || env["XCTestBundlePath"] != nil || env["XCInjectBundleInto"] != nil {
            return true
        }
        return false
    }
    
    /// Checks if another instance of Kuma is already running.
    /// If found, activates and focuses the running instance and returns `false`.
    /// If this is the only instance (or running under XCTest), returns `true`.
    @discardableResult
    static func checkAndEnforceSingleInstance() -> Bool {
        // Bypass single instance enforcement during test execution
        if isTesting {
            return true
        }
        
        guard let bundleID = Bundle.main.bundleIdentifier, !bundleID.isEmpty else {
            // Fallback for unlabeled development binaries
            return true
        }
        
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let runningApps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        
        if let existingApp = runningApps.first(where: { $0.processIdentifier != currentPID }) {
            // Bring existing instance to the front and focus its window
            existingApp.unhide()
            if #available(macOS 14.0, *) {
                existingApp.activate()
            } else {
                existingApp.activate(options: [.activateIgnoringOtherApps])
            }
            return false
        }
        
        return true
    }
}
