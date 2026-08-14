import SwiftUI

struct ServiceInspectorLogsSection: View {
    @Environment(AppStore.self) private var appStore
    let serviceID: UUID
    
    @State private var miniLogsVM = MiniLiveLogsViewModel()
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
                .padding(.top, 16)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            
            KumaFormSection(
                icon: nil,
                title: "Live Logs",
                subtitle: nil
            ) {
                MiniLiveLogsView(entries: miniLogsVM.entries)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
        .onAppear {
            attachLogBuffer()
        }
        .onDisappear {
            miniLogsVM.detach()
        }
        .onChange(of: serviceID) { _, _ in
            miniLogsVM.clear()
            attachLogBuffer()
        }
        .onChange(of: appStore.serviceStore.getStatus(serviceID)) { oldValue, newValue in
            if newValue == .running || newValue == .starting {
                attachLogBuffer()
            } else if oldValue == .running && (newValue == .stopped || newValue == .error) {
                miniLogsVM.detach()
            }
        }
    }
    
    private func attachLogBuffer() {
        if let buffer = appStore.serviceStore.getLogBuffer(for: serviceID) {
            miniLogsVM.attach(buffer)
        } else {
            miniLogsVM.detach()
        }
    }
}
