import SwiftUI

struct SettingsLogsSection: View {
    @AppStorage(SettingsStore.maxLogLinesKey) private var maxLogLines: Int = 50
    
    private let logLineOptions: [Int] = [10, 20, 30, 40, 50]
    
    var body: some View {
        KumaFormSection(
            icon: "doc.text.fill",
            title: "Logs"
        ) {
            VStack(alignment: .leading, spacing: KumaSpacing.lg) {
                KumaRowPickerField(
                    label: "Max Log Lines in Memory",
                    description: "Maximum number of log lines kept per running service inspector buffer.",
                    options: logLineOptions,
                    selection: $maxLogLines,
                    titleResolver: { "\($0) lines" }
                )
            }
        }
    }
}
