import SwiftUI

struct KubeConnectionSettingsView: View {
    @Binding var kubeNamespace: String
    @Binding var kubeContext: String
    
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
        }
    }
}
