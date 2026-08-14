import SwiftUI
import Observation
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.kuma", category: "AppStore")

@Observable
@MainActor
final class AppStore {
    static var shared: AppStore?
    
    let workspaceStore: WorkspaceStore
    let serviceStore: ServiceStore
    let kubeConfigStore: KubeConfigStore
    let sidebarStore: SidebarStore
    
    private let providerRepository: ProviderStoring
    
    var showOnboardingWizard: Bool = false
    var appPhase: AppPhase = .splash
    var splashStatusText: String = "Starting..."
    var bootstrapError: String? = nil
    var isBootstrapping: Bool = false
    var hasCompletedOnboarding: Bool = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    
    init(dependencies: AppDependencies? = nil) {
        let deps = dependencies ?? AppDependencies(dbQueue: DatabaseManager.shared.dbQueue)

        self.providerRepository = deps.providerRepository
        self.workspaceStore = WorkspaceStore(repository: deps.workspaceRepository, imageStore: .shared)
        self.serviceStore = ServiceStore(repository: deps.serviceRepository, providerRepository: deps.providerRepository)
        self.kubeConfigStore = KubeConfigStore(repository: deps.kubeConfigRepository)
        self.sidebarStore = SidebarStore.makeDefault(workspaceRepository: deps.workspaceRepository)
        
        AppStore.shared = self
    }
    
    /// Bootstraps the application state during splash screen execution.
    func bootstrap() async {
        guard !isBootstrapping else { return }
        isBootstrapping = true
        defer { isBootstrapping = false }
        
        bootstrapError = nil
        let startTime = Date()
        
        do {
            // 1. Load workspaces and sidebar context sequentially to ensure active workspace ID is bound
            splashStatusText = "Loading..."
            await workspaceStore.loadWorkspaces()
            async let kubeLoad: () = kubeConfigStore.loadConfigs()
            sidebarStore.syncWorkspaces(workspaceStore.workspaces)
            _ = await kubeLoad
            
            // 2. Load services for active workspace
            splashStatusText = "Initializing..."
            if let activeWSID = sidebarStore.activeWorkspaceID ?? workspaceStore.workspaces.first?.id {
                await serviceStore.loadServices(forWorkspace: activeWSID)
            }
            
            // 3. Prepare security & tools
            splashStatusText = "Preparing..."
            SecretBox.shared.showKeychainDeniedAlertIfNeeded()
            
            // 4. Auto-start previous running services if enabled
            await performAutoStartServices()
            
            // 5. Ensure minimum splash visibility duration (0.4s) for smooth visual transition
            let elapsed = Date().timeIntervalSince(startTime)
            if elapsed < 0.4 {
                let delayNanoseconds = UInt64((0.4 - elapsed) * 1_000_000_000)
                try await Task.sleep(nanoseconds: delayNanoseconds)
            }
            
            // 6. Transition application phase
            let hasCompleted = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
            self.hasCompletedOnboarding = hasCompleted
            withAnimation(.easeInOut(duration: 0.35)) {
                if !hasCompleted {
                    self.appPhase = .onboarding
                } else {
                    self.appPhase = .mainDeck
                }
            }
        } catch {
            logger.critical("Fatal bootstrap failure: \(error.localizedDescription)")
            withAnimation(.easeInOut(duration: 0.25)) {
                self.bootstrapError = error.localizedDescription
            }
        }
    }
    
    private func performAutoStartServices() async {
        guard SettingsStore.autoStartServices,
              let savedIDs = UserDefaults.standard.stringArray(forKey: SettingsStore.lastRunningServiceIDsKey),
              !savedIDs.isEmpty,
              let _ = sidebarStore.activeWorkspaceID ?? workspaceStore.workspaces.first?.id else {
            return
        }
        
        let uuidSet = Set(savedIDs.compactMap { UUID(uuidString: $0) })
        for svc in serviceStore.services where uuidSet.contains(svc.id) {
            guard let activeProvID = svc.activeProviderID else { continue }
            do {
                guard let provider = try await providerRepository.fetch(id: activeProvID) else { continue }
                let mappings = (try? await providerRepository.fetchPortMappings(forProvider: activeProvID)) ?? []
                try await serviceStore.start(service: svc, provider: provider, portMappings: mappings)
            } catch {
                logger.error("Failed to auto-start service '\(svc.name, privacy: .public)': \(error.localizedDescription)")
            }
        }
    }
    
    func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        hasCompletedOnboarding = true
        showOnboardingWizard = false
        
        Task {
            await workspaceStore.loadWorkspaces()
            await sidebarStore.loadWorkspaces()
            if let activeWSID = sidebarStore.activeWorkspaceID ?? workspaceStore.workspaces.first?.id {
                await serviceStore.loadServices(forWorkspace: activeWSID)
            }
        }
        
        withAnimation(.easeInOut(duration: 0.35)) {
            appPhase = .mainDeck
        }
    }

    func triggerOnboarding() {
        if appPhase == .mainDeck {
            showOnboardingWizard = true
        } else {
            withAnimation(.easeInOut(duration: 0.35)) {
                appPhase = .onboarding
            }
        }
    }
}
