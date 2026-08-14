import SwiftUI

struct ServicesDeckView: View {
    @Environment(AppStore.self) private var appStore
    
    let workspaceID: UUID
    
    @State var viewModel = ServicesDeckViewModel()
    
    var body: some View {
        let providersGrouped = Dictionary(grouping: viewModel.providersList, by: { $0.serviceID })
        let activeProviders: [UUID: Provider] = {
            var dict: [UUID: Provider] = [:]
            let providersByID = Dictionary(uniqueKeysWithValues: viewModel.providersList.map { ($0.id, $0) })
            for (serviceID, activeID) in viewModel.activeProviderIDs {
                if let provider = providersByID[activeID] {
                    dict[serviceID] = provider
                }
            }
            return dict
        }()
        
        VStack(spacing: 0) {
            contentBody(
                activeProviders: activeProviders,
                providersGrouped: providersGrouped
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Services Manager")
        .searchable(text: $viewModel.searchText, placement: .toolbar, prompt: "Search services")
        .toolbar { toolbar() }
        .onAppear {
            viewModel.load(workspaceID: workspaceID)
        }
        .onChange(of: workspaceID) { _, _ in
            viewModel.load(workspaceID: workspaceID)
        }
        .onChange(of: viewModel.searchText) { _, _ in viewModel.recomputeFiltered() }
        .onChange(of: viewModel.selectedStatuses) { _, _ in viewModel.recomputeFiltered() }
        .onChange(of: viewModel.selectedProviderTypes) { _, _ in viewModel.recomputeFiltered() }
        .onChange(of: viewModel.sortBy) { _, _ in viewModel.recomputeFiltered() }
        .onChange(of: viewModel.services) { _, _ in viewModel.recomputeFiltered() }
        .inspector(isPresented: $viewModel.isInspectorPresented) {
            if let selectedID = viewModel.selectedServiceID {
                ServiceInspectorView(
                    serviceID: selectedID,
                    workspaceID: workspaceID,
                    viewModel: viewModel
                )
                .inspectorColumnWidth(min: 335, ideal: 450, max: 565)
            } else {
                KumaEmptyStateView(
                    iconName: "sidebar.right",
                    title: "No Selection",
                    description: "Select a service to view configuration details and live logs."
                )
                .inspectorColumnWidth(min: 335, ideal: 450, max: 565)
            }
        }
        .alert("Delete Service", isPresented: Bindable(viewModel).showDeleteAlert, presenting: viewModel.serviceToDelete) { service in
            Button("Delete", role: .destructive) {
                viewModel.deleteService(service, workspaceID: workspaceID)
            }
            Button("Cancel", role: .cancel) {}
        } message: { service in
            Text("Are you sure you want to delete '\(service.name)'? This action cannot be undone.")
        }
        .alert("Service Execution Error", isPresented: Bindable(viewModel).showValidationErrorAlert, presenting: viewModel.activeErrorAlertMessage) { _ in
            Button("OK", role: .cancel) {}
        } message: { errorMsg in
            Text(errorMsg)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("kumaServiceAdded"))) { _ in
            viewModel.load(workspaceID: workspaceID)
        }
    }
    
    var deckViewModel: ServicesDeckViewModel {
        viewModel
    }
    
    @ViewBuilder
    private func serviceCard(
        _ service: Service,
        activeProviders: [UUID: Provider],
        providersGrouped: [UUID: [Provider]]
    ) -> some View {
        let activeProvider = activeProviders[service.id]
        let serviceProviders = providersGrouped[service.id] ?? []
        let status = appStore.serviceStore.getStatus(service.id)
        let isLoading = appStore.serviceStore.loadingServiceIDs.contains(service.id)
        
        ServiceCardView(
            service: service,
            activeProvider: activeProvider,
            portMappings: viewModel.portMappings[service.id] ?? [],
            isSelected: viewModel.selectedServiceID == service.id,
            status: status,
            isLoading: isLoading,
            onToggle: { viewModel.toggleService(service) },
            onSelect: {
                viewModel.selectedServiceID = service.id
                viewModel.isInspectorPresented = true
            }
        )
        
    }
    
    @ViewBuilder
    private func contentBody(
        activeProviders: [UUID: Provider],
        providersGrouped: [UUID: [Provider]]
    ) -> some View {
        if viewModel.filteredServices.isEmpty {
            emptyStateView()
        } else if viewModel.listViewMode == .card {
            cardView(activeProviders: activeProviders, providersGrouped: providersGrouped)
        } else {
            tableView(activeProviders: activeProviders, providersGrouped: providersGrouped)
        }
    }
    
    @ViewBuilder
    private func emptyStateView() -> some View {
        if viewModel.services.isEmpty {
            KumaEmptyStateView(
                iconName: "square.stack.3d.up.slash",
                title: "No Services Yet",
                description: "Create a service to start port-forwarding, container, or shell runs.",
                actionButtonTitle: "Create Service",
                action: {
                    NotificationCenter.default.post(name: Notification.Name("kumaCreateServiceRequested"), object: nil)
                }
            )
        } else {
            KumaEmptyStateView(
                iconName: "magnifyingglass",
                title: "No Services Found",
                description: "Try refining your search text or active filter options."
            )
        }
    }
    
    @ViewBuilder
    private func cardView(
        activeProviders: [UUID: Provider],
        providersGrouped: [UUID: [Provider]]
    ) -> some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 300, maximum: 380), spacing: 18)],
                spacing: 18
            ) {
                ForEach(viewModel.filteredServices) { service in
                    serviceCard(
                        service,
                        activeProviders: activeProviders,
                        providersGrouped: providersGrouped
                    )
                }
            }
            .padding(20)
        }
    }
    
    @ViewBuilder
    private func tableView(
        activeProviders: [UUID: Provider],
        providersGrouped: [UUID: [Provider]]
    ) -> some View {
        let serviceStates: [UUID: ServiceState] = Dictionary(
            uniqueKeysWithValues: viewModel.filteredServices.map { ($0.id, appStore.serviceStore.getStatus($0.id)) }
        )
        ServiceTableView(
            services: viewModel.filteredServices,
            providers: activeProviders,
            portMappings: viewModel.portMappings,
            selectedID: viewModel.selectedServiceID,
            states: serviceStates,
            loadingIDs: appStore.serviceStore.loadingServiceIDs,
            onToggle: { viewModel.toggleService($0) },
            onSelect: {
                viewModel.selectedServiceID = $0.id
                viewModel.isInspectorPresented = true
            }
        )
    }
}
