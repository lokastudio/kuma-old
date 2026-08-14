import Foundation
import ServiceManagement
import OSLog

private let logger = Logger(subsystem: "app.kuma.desktop", category: "LaunchAtLoginHelper")

/// Centralized utility for managing Launch at Login via macOS ServiceManagement (`SMAppService`).
enum LaunchAtLoginHelper {
    /// Returns true if the application is currently registered to launch at login.
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }
    
    /// Enables or disables launch at login for the main application.
    ///
    /// - Parameter enabled: `true` to register, `false` to unregister.
    /// - Throws: An error if the system service call fails.
    static func setEnabled(_ enabled: Bool) throws {
        let currentStatus = SMAppService.mainApp.status
        logger.info("Toggling Launch at Login to \(enabled). Current status: \(String(describing: currentStatus.rawValue))")
        
        if enabled {
            if currentStatus != .enabled {
                try SMAppService.mainApp.register()
                logger.info("Successfully registered main app with SMAppService.")
            }
        } else {
            if currentStatus == .enabled {
                try SMAppService.mainApp.unregister()
                logger.info("Successfully unregistered main app from SMAppService.")
            }
        }
        
        // Sync local settings store
        UserDefaults.standard.set(isEnabled, forKey: SettingsStore.launchAtLoginKey)
    }
    
    /// Syncs `UserDefaults` with the actual system status of `SMAppService.mainApp`.
    static func syncWithUserDefaults() {
        let systemEnabled = isEnabled
        let savedSetting = UserDefaults.standard.bool(forKey: SettingsStore.launchAtLoginKey)
        
        if systemEnabled != savedSetting {
            logger.info("Syncing LaunchAtLogin setting: system is \(systemEnabled), stored was \(savedSetting)")
            UserDefaults.standard.set(systemEnabled, forKey: SettingsStore.launchAtLoginKey)
        }
    }
}
