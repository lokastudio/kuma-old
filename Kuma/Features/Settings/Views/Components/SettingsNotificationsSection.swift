import SwiftUI
import UserNotifications

struct SettingsNotificationsSection: View {
    @AppStorage(SettingsStore.notifyOnCrashKey) private var notifyOnCrash: Bool = true
    @AppStorage(SettingsStore.notifySoundKey) private var notifySound: Bool = true
    
    @State private var showPermissionAlert = false
    
    var body: some View {
        KumaFormSection(
            icon: "bell.fill",
            title: "Notifications"
        ) {
            VStack(alignment: .leading, spacing: KumaSpacing.lg) {
                KumaToggleField(
                    label: "Notify on Service Failure",
                    value: $notifyOnCrash,
                    description: "Send a macOS system notification when a service crashes or exits unexpectedly."
                )
                .onChange(of: notifyOnCrash) { _, newValue in
                    handleNotifyOnCrashToggle(newValue: newValue)
                }
                
                Divider().opacity(0.3)
                
                KumaToggleField(
                    label: "Play Sound on Notification",
                    value: $notifySound,
                    description: "Play an alert sound when notifications are delivered."
                )
                .disabled(!notifyOnCrash)
                .opacity(notifyOnCrash ? 1.0 : 0.5)
                .onChange(of: notifySound) { _, newValue in
                    if newValue {
                        sendTestNotification()
                    }
                }
            }
        }
        .alert("Notification Permission Required", isPresented: $showPermissionAlert) {
            Button("Open System Settings") {
                openSystemSettings()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Kuma needs permission to send notifications. Please allow it in macOS System Settings.")
        }
    }
    
    private func handleNotifyOnCrashToggle(newValue: Bool) {
        guard newValue else { return }
        
        // Auto-enable sound or trigger test notification if sound was already ON
        if !notifySound {
            notifySound = true
        } else {
            sendTestNotification()
        }
        
        Task {
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            
            if settings.authorizationStatus == .notDetermined {
                do {
                    let granted = try await center.requestAuthorization(options: [.alert, .sound])
                    if !granted {
                        await MainActor.run { notifyOnCrash = false }
                    }
                } catch {
                    await MainActor.run { notifyOnCrash = false }
                }
            } else if settings.authorizationStatus == .denied {
                await MainActor.run {
                    notifyOnCrash = false
                    showPermissionAlert = true
                }
            }
        }
    }
    
    private func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Kuma Test Notification"
        content.body = "This is what an alert will look like."
        if SettingsStore.notifySound {
            content.sound = UNNotificationSound(named: UNNotificationSoundName("kuma-alert.caf"))
        }
        
        let request = UNNotificationRequest(
            identifier: "kuma.notification.test.\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
    
    private func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
            NSWorkspace.shared.open(url)
        }
    }
}
