import SwiftUI
import UserNotifications
import ServiceManagement

struct PermissionsStepView: View {
    var viewModel: OnboardingViewModel
    
    @AppStorage(SettingsStore.notifyOnCrashKey) private var notifyOnCrash: Bool = false
    @AppStorage(SettingsStore.launchAtLoginKey) private var launchAtLogin: Bool = false
    
    @State private var showPermissionAlert = false
    
    var body: some View {
        VStack(spacing: KumaSpacing.lg) {
            // Header
            VStack(spacing: KumaSpacing.xs) {
                Text("Permissions")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Just a couple of settings before we start")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(.top, KumaSpacing.lg)
            
            // Toggles Container
            VStack(spacing: KumaSpacing.sm) {
                permissionRow(
                    title: "System Notifications",
                    description: "Get alerted if a background service crashes or exits unexpectedly.",
                    icon: "bell.fill",
                    isOn: $notifyOnCrash,
                    onChange: { newValue in
                        handleNotificationToggle(newValue: newValue)
                    }
                )
                
                permissionRow(
                    title: "Launch at Login",
                    description: "Automatically start Kuma when you turn on your Mac.",
                    icon: "power",
                    isOn: $launchAtLogin,
                    onChange: { newValue in
                        updateLaunchAtLogin(enabled: newValue)
                    }
                )
            }
            .padding(.horizontal, KumaSpacing.xs)
            .padding(.top, KumaSpacing.xs)
            
            Spacer()
        }
        .alert("Notification Permission Required", isPresented: $showPermissionAlert) {
            Button("Open System Settings") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
                    NSWorkspace.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Kuma needs permission to send notifications. Please allow notifications for Kuma in macOS System Settings.")
        }
        .task {
            await syncSystemPermissions()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task {
                await syncSystemPermissions()
            }
        }
    }
    
    private func syncSystemPermissions() async {
        // Sync Notification permission state
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        await MainActor.run {
            if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional {
                notifyOnCrash = true
            } else if settings.authorizationStatus == .denied {
                notifyOnCrash = false
            }
        }
        
        // Sync Launch at Login state with SMAppService
        LaunchAtLoginHelper.syncWithUserDefaults()
    }
    
    private func permissionRow(
        title: String,
        description: String,
        icon: String,
        isOn: Binding<Bool>,
        onChange: @escaping (Bool) -> Void
    ) -> some View {
        HStack(spacing: KumaSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.white.opacity(0.1)))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Text(description)
                    .font(KumaFont.caption)
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(2)
            }
            
            Spacer()
            
            Toggle("", isOn: Binding(
                get: { isOn.wrappedValue },
                set: { newValue in
                    onChange(newValue)
                }
            ))
            .labelsHidden()
            .toggleStyle(SwitchToggleStyle(tint: Color.accentColor))
        }
        .padding(KumaSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
        )
    }
    
    private func handleNotificationToggle(newValue: Bool) {
        guard newValue else {
            notifyOnCrash = false
            return
        }
        
        Task {
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            
            switch settings.authorizationStatus {
            case .notDetermined:
                do {
                    let granted = try await center.requestAuthorization(options: [.alert, .sound])
                    await MainActor.run {
                        notifyOnCrash = granted
                        if !granted {
                            showPermissionAlert = true
                        }
                    }
                } catch {
                    print("Error requesting notification authorization: \(error)")
                    await MainActor.run {
                        notifyOnCrash = false
                    }
                }
            case .denied:
                await MainActor.run {
                    notifyOnCrash = false
                    showPermissionAlert = true
                }
            case .authorized, .provisional, .ephemeral:
                await MainActor.run {
                    notifyOnCrash = true
                }
            @unknown default:
                await MainActor.run {
                    notifyOnCrash = true
                }
            }
        }
    }
    
    private func updateLaunchAtLogin(enabled: Bool) {
        do {
            try LaunchAtLoginHelper.setEnabled(enabled)
            launchAtLogin = enabled
        } catch {
            print("Failed to toggle Launch at Login during onboarding: \(error)")
            launchAtLogin = false
        }
    }
}
