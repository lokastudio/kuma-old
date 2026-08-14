import SwiftUI

struct ShellScriptSettingsView: View {
    @Binding var runCommand: String
    @Binding var workingDirectory: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            KumaTextField(label: "Run Command", value: $runCommand, placeholder: "npm run dev")
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Working Directory")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                
                HStack(spacing: 8) {
                    TextField("e.g. ~/Projects/kuma-app (optional, defaults to Home)", text: $workingDirectory)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                    
                    Button {
                        let panel = NSOpenPanel()
                        panel.allowsMultipleSelection = false
                        panel.canChooseDirectories = true
                        panel.canChooseFiles = false
                        if panel.runModal() == .OK {
                            if let url = panel.url {
                                let home = NSHomeDirectory()
                                let path = url.path
                                if path.hasPrefix(home) {
                                    workingDirectory = path.replacingOccurrences(of: home, with: "~")
                                } else {
                                    workingDirectory = path
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "folder.fill")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .help("Choose working directory folder")
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                )
            }
        }
    }
}
