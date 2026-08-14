import SwiftUI

struct KubeTargetSettingsView: View {
    @Binding var podPattern: String
    @Binding var targetType: KubeTargetType
    @Binding var usePattern: Bool
    
    init(podPattern: Binding<String>, targetType: Binding<KubeTargetType>, usePattern: Binding<Bool>) {
        self._podPattern = podPattern
        self._targetType = targetType
        self._usePattern = usePattern
    }

    init(targetName: Binding<String>, targetType: Binding<KubeTargetType>, usePattern: Binding<Bool>) {
        self._podPattern = targetName
        self._targetType = targetType
        self._usePattern = usePattern
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            KumaRowPickerField(
                label: "Target Type",
                description: "Kubernetes resource type to port-forward to.",
                options: KubeTargetType.allCases,
                selection: $targetType,
                titleResolver: { $0.label }
            )
            
            Divider().opacity(0.3)
            
            KumaToggleField(
                label: "Pattern Matching",
                value: $usePattern,
                description: "Match target resource using fuzzy or substring pattern."
            )
            
            Divider().opacity(0.3)
            
            KumaTextField(
                label: "Target Name",
                value: $podPattern,
                placeholder: targetType.placeholder(usePattern: usePattern)
            )
        }
    }
}
