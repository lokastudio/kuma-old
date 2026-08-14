import SwiftUI

struct ServiceEnginesStepView: View {
    var viewModel: OnboardingViewModel
    
    var body: some View {
        VStack(spacing: KumaSpacing.lg) {
            // Title & Subtitle
            VStack(spacing: KumaSpacing.xs) {
                Text("Service Engines")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text("CLI tools that power Kuma's core service runners")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.secondary)
            }
            .padding(.top, KumaSpacing.lg)
            
            // Content List
            VStack(spacing: KumaSpacing.sm) {
                ForEach(viewModel.engineDependencies) { dep in
                    DependencyStatusRowView(
                        dependency: dep,
                        isScanning: viewModel.isScanningDependencies,
                        onBrowse: { path in
                            viewModel.setCustomPath(for: dep, path: path)
                        }
                    )
                }
            }
            .padding(.horizontal, KumaSpacing.xs)
            .padding(.top, KumaSpacing.xs)
            
            Button(action: {
                Task {
                    await viewModel.startDependencyScan(isManualRescan: true)
                }
            }) {
                Label(
                    viewModel.isScanningDependencies ? "Scanning PATH..." : "Re-scan PATH",
                    systemImage: "arrow.clockwise"
                )
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isScanningDependencies)
            .padding(.top, 2)
            
            Spacer()
        }
        .task {
            if viewModel.engineDependencies.isEmpty {
                await viewModel.startDependencyScan()
            }
        }
    }
}
