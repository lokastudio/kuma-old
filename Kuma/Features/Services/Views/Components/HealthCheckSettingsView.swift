import SwiftUI

struct HealthCheckSettingsView: View {
    @Binding var httpCheckUrl: String
    @Binding var httpCheckInterval: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            KumaTextField(
                label: "Target Health URL",
                value: $httpCheckUrl,
                placeholder: "http://localhost:8080/health"
            )
            
            KumaTextField(
                label: "Check Interval (Seconds)",
                value: $httpCheckInterval,
                placeholder: "5"
            )
        }
    }
}
