import SwiftUI

struct ConnectionSettingsView: View {
    @Binding var podPattern: String
    @Binding var kubeNamespace: String
    @Binding var kubeContext: String
    
    @State private var useAutoDetectPod: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            KumaTextField(
                label: "Context",
                value: $kubeContext,
                placeholder: "a1-sg-abc-stage"
            )
            
            KumaTextField(
                label: "Namespace",
                value: $kubeNamespace,
                placeholder: "staging"
            )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(useAutoDetectPod ? "Pod Pattern (Auto-Detect)" : "Pod Name (Static)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                
                HStack(spacing: 8) {
                    TextField(
                        useAutoDetectPod ? "e.g. postgres-*" : "e.g. postgres-db-786d",
                        text: $podPattern
                    )
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    
                    Button {
                        withAnimation(.spring(response: 0.2, dampingFraction: 0.8)) {
                            useAutoDetectPod.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 10, weight: .bold))
                            Text("Auto")
                                .font(.system(size: 10.5, weight: .medium))
                        }
                        .foregroundStyle(useAutoDetectPod ? Color.accentColor : Color.primary.opacity(0.75))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(useAutoDetectPod ? Color.primary.opacity(0.06) : Color.primary.opacity(0.03))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(Color.primary.opacity(useAutoDetectPod ? 0.15 : 0.08), lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Toggle auto-detect pod name prefix pattern dynamically")
                }
                .padding(.leading, 8)
                .padding(.trailing, 5)
                .padding(.vertical, 5)
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                )
            }
        }
        .onAppear {
            updateAutoDetectState()
        }
        .onChange(of: podPattern) { _, _ in
            updateAutoDetectState()
        }
    }
    
    private func updateAutoDetectState() {
        if podPattern.isEmpty || podPattern.hasSuffix("-") || podPattern.contains("*") {
            useAutoDetectPod = true
        } else {
            let components = podPattern.components(separatedBy: "-")
            if components.count >= 3 && components.last?.count == 5 {
                useAutoDetectPod = false
            } else {
                useAutoDetectPod = true
            }
        }
    }
}
