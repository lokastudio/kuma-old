import SwiftUI

struct ServiceInspectorStatusHeaderView: View {
    let serviceID: UUID
    let viewModel: ServicesDeckViewModel
    let appStore: AppStore
    
    private var service: Service? {
        viewModel.services.first(where: { $0.id == serviceID })
    }
    
    private var activeProvider: Provider? {
        guard let activeID = viewModel.activeProviderIDs[serviceID] else { return nil }
        return viewModel.providersList.first(where: { $0.id == activeID })
    }
    
    private var status: ServiceState {
        appStore.serviceStore.getStatus(serviceID)
    }
    
    private var isRunning: Bool {
        appStore.serviceStore.isRunning(serviceID)
    }
    
    private var isLoading: Bool {
        appStore.serviceStore.loadingServiceIDs.contains(serviceID)
    }
    
    private var statusColor: Color {
        switch status {
        case .running:  return .green
        case .starting: return .orange
        case .stopping: return .red
        case .error:    return .red
        case .stopped:  return Color(.secondaryLabelColor)
        }
    }
    
    var body: some View {
        if let service, let provider = activeProvider {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 8, height: 8)
                    
                    Text(service.name)
                        .font(.title3.weight(.bold))
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if service.isDisabled {
                        Image(systemName: "lock.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.tertiary)
                            .accessibilityLabel("Service disabled")
                    } else {
                        let isOnBinding = Binding<Bool>(
                            get: { isRunning || status == .starting },
                            set: { _ in viewModel.toggleService(service) }
                        )
                        Toggle("Toggle Service State", isOn: isOnBinding)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .labelsHidden()
                            .disabled(isLoading || status == .starting || status == .stopping)
                            .help(isRunning ? "Stop Service" : "Start Service")
                    }
                }
                
                HStack(spacing: 12) {
                    Label(provider.displayName, systemImage: provider.type.icon)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Text("•")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    
                    Text(status.rawValue.capitalized)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(statusColor)
                }
            }
            .padding(.bottom, 8)
        }
    }
}
