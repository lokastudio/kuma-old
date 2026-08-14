import SwiftUI

struct ReadyStepView: View {
    var body: some View {
        VStack(spacing: KumaSpacing.lg) {
            Spacer()
            
            // Minimal Checkmark Icon
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 54, weight: .semibold))
                .foregroundColor(.green.opacity(0.85))
            
            // Title & Subtitle
            VStack(spacing: KumaSpacing.xs) {
                Text("You're all set.")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text("Kuma is ready to orchestrate your services.")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Spacer()
        }
    }
}
