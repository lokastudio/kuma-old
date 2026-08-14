import SwiftUI

struct SystemCheckStepView: View {
    var viewModel: OnboardingViewModel
    
    var body: some View {
        VStack(spacing: KumaSpacing.lg) {
            // Title & Subtitle
            VStack(spacing: KumaSpacing.xs) {
                Text("Let's check your setup.")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Scanning system PATH for required developer CLIs")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(.top, KumaSpacing.lg)
            
            // Content List
            if viewModel.isScanningDependencies {
                VStack(spacing: KumaSpacing.md) {
                    Spacer()
                    ProgressView()
                        .colorScheme(.dark)
                        .scaleEffect(1.1)
                    Text("Scanning system PATH...")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: KumaSpacing.sm) {
                    ForEach(viewModel.engineDependencies + viewModel.tunnelingDependencies) { dep in
                        DependencyStatusRowView(dependency: dep)
                    }
                }
                .padding(.horizontal, KumaSpacing.xs)
                .padding(.top, KumaSpacing.xs)
                
                Button(action: {
                    Task {
                        await viewModel.startDependencyScan()
                    }
                }) {
                    Label("Re-scan PATH", systemImage: "arrow.clockwise")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            
            Spacer()
        }
        .task {
            if viewModel.engineDependencies.isEmpty {
                await viewModel.startDependencyScan()
            }
        }
    }
}
