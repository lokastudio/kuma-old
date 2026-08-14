import SwiftUI
import AppKit
import UserNotifications
import ServiceManagement

class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    
    func applicationWillFinishLaunching(_ notification: Notification) {
        // Enforce single instance check before any stores, windows, or background services initialize
        if !SingleInstanceHelper.checkAndEnforceSingleInstance() {
            exit(0)
        }
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
        
        // Sync custom notification sound to ~/Library/Sounds/ for macOS notification daemon
        _ = KumaSoundManager.shared
        
        // Sync SMAppService state with UserDefaults on launch
        LaunchAtLoginHelper.syncWithUserDefaults()
        
        // Request permission on launch if the setting is enabled
        if SettingsStore.notifyOnCrash {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        }
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // Force the notification to show even if the app is active/in the foreground
        completionHandler([.banner, .sound])
    }

    @MainActor
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let appStore = AppStore.shared else {
            return .terminateNow
        }
        
        if appStore.serviceStore.hasRunningServices {
            if SettingsStore.confirmQuit {
                let alert = NSAlert()
                alert.messageText = "Quit Kuma?"
                alert.informativeText = "Active services are still running. Would you like to stop all running services and quit, or cancel?"
                alert.alertStyle = .warning
                alert.addButton(withTitle: "Quit and Stop Services")
                alert.addButton(withTitle: "Cancel")
                
                let response = alert.runModal()
                if response == .alertFirstButtonReturn {
                    Task {
                        await appStore.serviceStore.stopAll()
                        await MainActor.run {
                            sender.reply(toApplicationShouldTerminate: true)
                        }
                    }
                    return .terminateLater
                } else {
                    return .terminateCancel
                }
            } else {
                Task {
                    await appStore.serviceStore.stopAll()
                    await MainActor.run {
                        sender.reply(toApplicationShouldTerminate: true)
                    }
                }
                return .terminateLater
            }
        }
        
        appStore.serviceStore.stopAllSync()
        return .terminateNow
    }

    @MainActor
    func applicationWillTerminate(_ notification: Notification) {
        AppStore.shared?.serviceStore.stopAllSync()
    }
}

@main
struct KumaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    @State private var appStore: AppStore
    
    init() {
        let store = AppStore()
        _appStore = State(initialValue: store)
        AppStore.shared = store
    }
    
    var body: some Scene {
        // 1. Splash Window Scene (Opens first on cold startup)
        Window("Kuma", id: "splash") {
            SplashWindowContainerView()
                .environment(appStore)
        }
        .windowStyle(.plain)
        .windowResizability(.contentSize)
        .restorationBehavior(.disabled)
        
        // 2. Onboarding Window Scene (Opens on first launch)
        Window("Kuma", id: "onboarding") {
            OnboardingWindowContainerView()
                .environment(appStore)
                .gesture(WindowDragGesture())
        }
        .windowStyle(.plain)
        .windowResizability(.contentSize)
        .restorationBehavior(.disabled)
        .windowBackgroundDragBehavior(.enabled)
        
        // 3. Main Workspace Window Scene (Opens when app is ready)
        WindowGroup(id: "main-workspace") {
            ContentView()
                .environment(appStore)
                .containerBackground(.thickMaterial, for: .window)
                .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        }
        .defaultSize(width: 1100, height: 750)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .help) {
                Button("Kuma Onboarding Guide") {
                    appStore.triggerOnboarding()
                }
            }
        }
        
        // 4. Log Monitor Window Scene
        WindowGroup("Live Monitor", id: "log-monitor", for: UUID.self) { $serviceID in
            if let serviceID {
                LogMonitorWindowView(serviceID: serviceID)
                    .environment(appStore)
                    .containerBackground(.thickMaterial, for: .window)
                    .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            }
        }
        .defaultSize(width: 720, height: 480)
        .windowResizability(.contentMinSize)
    }
}
