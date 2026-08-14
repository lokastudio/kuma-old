import SwiftUI

enum SettingsStore {
    static let appearanceModeKey = "kuma.appearanceMode"
    static let launchAtLoginKey = "kuma.launchAtLogin"
    static let autoStartServicesKey = "kuma.autoStartServices"
    static let confirmQuitKey = "kuma.confirmQuit"
    static let notifyOnCrashKey = "kuma.notifyOnCrash"
    static let notifySoundKey = "kuma.notifySound"
    static let maxLogLinesKey = "kuma.maxLogLines"
    static let cloudflaredPathKey = "kuma.cloudflaredPath"
    static let ngrokPathKey = "kuma.ngrokPath"
    static let kubectlPathKey = "kuma.kubectlPath"
    static let dockerPathKey = "kuma.dockerPath"
    static let podmanPathKey = "kuma.podmanPath"
    static let defaultShellKey = "kuma.defaultShell"
    static let customKubeconfigPathKey = "kuma.customKubeconfigPath"
    static let lastRunningServiceIDsKey = "kuma.lastRunningServiceIDs"
    
    static var maxLogLines: Int {
        let val = UserDefaults.standard.integer(forKey: maxLogLinesKey)
        return val > 0 ? val : 1000
    }
    
    static var cloudflaredPath: String {
        UserDefaults.standard.string(forKey: cloudflaredPathKey) ?? ""
    }
    
    static var ngrokPath: String {
        UserDefaults.standard.string(forKey: ngrokPathKey) ?? ""
    }
    
    static var kubectlPath: String {
        UserDefaults.standard.string(forKey: kubectlPathKey) ?? ""
    }
    
    static var appearanceMode: AppearanceMode {
        guard let raw = UserDefaults.standard.string(forKey: appearanceModeKey),
              let mode = AppearanceMode(rawValue: raw) else {
            return .system
        }
        return mode
    }
    
    static var confirmQuit: Bool {
        if UserDefaults.standard.object(forKey: confirmQuitKey) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: confirmQuitKey)
    }
    
    static var autoStartServices: Bool {
        return UserDefaults.standard.bool(forKey: autoStartServicesKey)
    }
    
    static var notifyOnCrash: Bool {
        if UserDefaults.standard.object(forKey: notifyOnCrashKey) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: notifyOnCrashKey)
    }
    
    static var notifySound: Bool {
        if UserDefaults.standard.object(forKey: notifySoundKey) == nil {
            return true
        }
        return UserDefaults.standard.bool(forKey: notifySoundKey)
    }
}
