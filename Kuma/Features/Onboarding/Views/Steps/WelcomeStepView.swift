import SwiftUI

struct WelcomeStepView: View {
    var body: some View {
        VStack(spacing: KumaSpacing.xxl) {
            Spacer()
            
            // Header Typography
            VStack(spacing: KumaSpacing.md) {
                Text("Your services,\none command away.")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                
                Text("Manage Kubernetes port-forwards, Docker containers, and Shell runners from one unified dashboard.")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .frame(maxWidth: 480)
            }
            
            // Minimal Feature Tags (No borders, no cards, just clean text + subtle icons)
            HStack(spacing: KumaSpacing.xl) {
                featureTag(icon: "network", label: "Multi-Provider")
                featureTag(icon: "bolt.horizontal.fill", label: "Smart Tunnels")
                featureTag(icon: "lock.shield.fill", label: "Local-First")
            }
            .padding(.top, KumaSpacing.md)
            
            Spacer()
        }
    }
    
    private func featureTag(icon: String, label: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)
            
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary)
        }
    }
}
