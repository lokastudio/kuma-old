import SwiftUI

struct ContentView: View {
    @State private var store = SidebarStore.makeDefault()

    @Environment(AppStore.self) private var appStore: AppStore
    @State private var createServiceVM = ServicesDeckViewModel()

    var body: some View {
        @Bindable var store = store
        @Bindable var appStore = appStore
        NavigationSplitView {
            SidebarView(store: store)
        } detail: {
            detailView(for: store.selectedID ?? kumaWorkspaceNode.id)
        }
        .navigationSplitViewStyle(.balanced)
        .sheet(isPresented: $store.showCreateSheet) {
            WorkspaceFormSheet(store: store, mode: .create)
        }
        .sheet(item: $store.workspaceToEdit) { ws in
            WorkspaceFormSheet(store: store, mode: .edit(ws))
        }
        .sheet(isPresented: $store.showCreateServiceSheet) {
            let activeWS = store.activeWorkspaceID ?? kumaWorkspaceNode.id
            CreateServiceView(workspaceID: activeWS, viewModel: createServiceVM)
        }
        .sheet(isPresented: $appStore.showOnboardingWizard) {
            OnboardingWizardView()
        }
        .onReceive(NotificationCenter.default.publisher(for: .kumaCreateServiceRequested)) { _ in
            store.selectedID = .stable("services")
            store.showCreateServiceSheet = true
        }
    }

    @ViewBuilder
    private func detailView(for selectedID: UUID?) -> some View {
        if let id = selectedID {
            switch id {
            case .stable("services"):
                ServicesDeckView(workspaceID: store.activeWorkspaceID ?? kumaWorkspaceNode.id)
            case .stable("settings"):
                SettingsView(activeWorkspaceID: store.activeWorkspaceID)
            default:
                ServicesDeckView(workspaceID: store.activeWorkspaceID ?? kumaWorkspaceNode.id)
            }
        } else {
            ServicesDeckView(workspaceID: store.activeWorkspaceID ?? kumaWorkspaceNode.id)
        }
    }
}
