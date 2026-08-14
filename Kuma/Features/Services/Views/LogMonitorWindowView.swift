import SwiftUI

struct LogMonitorWindowView: View {
    let serviceID: UUID
    
    @State private var serviceName: String = "Service"
    @State private var searchText = ""
    
    private let serviceRepo = ServiceRepository()
    
    var body: some View {
        KumaEmptyStateView(
            iconName: "terminal",
            title: "Coming Soon",
            description: "Dedicated multi-window log monitoring is under development."
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            if let svc = try? await serviceRepo.fetch(id: serviceID) {
                serviceName = svc.name
            }
        }
        .navigationTitle("\(serviceName) — Live Monitor")
        .searchable(text: $searchText, prompt: "Search logs")
    }
}
