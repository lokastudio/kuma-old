import SwiftUI

struct DockerComposeSettingsView: View {
    @Binding var yamlConfig: String
    
    var body: some View {
        TextEditor(text: $yamlConfig)
            .scrollContentBackground(.hidden)
            .font(.system(.body, design: .monospaced))
            .frame(height: 120)
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(.controlBackgroundColor))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(
                        Color.primary.opacity(0.08),
                        lineWidth: 0.5
                    )
            }
    }
}
