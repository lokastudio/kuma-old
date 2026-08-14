import SwiftUI

struct SSHSettingsView: View {
    @Binding var sshHost: String
    @Binding var sshUser: String
    @Binding var sshPort: String
    @Binding var sshKeyPath: String
    @Binding var sshPassword: String
    @Binding var runCommand: String
    
    enum AuthType: String, CaseIterable {
        case key = "Key File"
        case password = "Password"
    }
    
    @State private var authType: AuthType = .key
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                KumaTextField(label: "Host / IP", value: $sshHost, placeholder: "192.168.1.100")
                KumaTextField(label: "Port", value: $sshPort, placeholder: "22")
                    .frame(width: 80)
            }
            
            KumaTextField(label: "User", value: $sshUser, placeholder: "root")
            
            KumaPickerField(
                label: "Authentication",
                selection: $authType,
                options: AuthType.allCases,
                titleResolver: { $0.rawValue }
            )
            
            if authType == .key {
                KumaFilePickerField(
                    label: "Identity File (SSH Key)",
                    path: $sshKeyPath,
                    placeholder: "~/.ssh/id_rsa",
                    chooseFiles: true,
                    chooseDirectories: false
                )
            } else {
                KumaSecureField(
                    label: "Password",
                    value: $sshPassword,
                    placeholder: "Required for SSH authentication"
                )
            }
            
            KumaTextField(
                label: "Run Command",
                value: $runCommand,
                placeholder: "npm run dev (optional)"
            )
        }
        .onChange(of: authType) {
            // Clear fields when switching auth types to avoid confusion
            if authType == .key {
                sshPassword = ""
            } else {
                sshKeyPath = ""
            }
        }
    }
}
