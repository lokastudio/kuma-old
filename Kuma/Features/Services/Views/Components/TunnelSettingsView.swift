import SwiftUI

struct TunnelSettingsView: View {
    @Binding var tunnelType: String
    @Binding var tunnelTargetUrl: String
    @Binding var ngrokAuthToken: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            KumaPickerField(
                label: "Tunnel Engine",
                selection: $tunnelType,
                options: ["cloudflare", "ngrok"],
                titleResolver: { option in
                    switch option {
                    case "cloudflare": return "Cloudflare Tunnel (Quick Tunnel)"
                    case "ngrok": return "Ngrok Tunnel"
                    default: return option
                    }
                }
            )
            
            KumaTextField(
                label: "Target Local URL / Port",
                value: $tunnelTargetUrl,
                placeholder: "http://localhost:8080"
            )
            
            if tunnelType == "ngrok" {
                KumaSecureField(
                    label: "Ngrok Auth Token (Optional)",
                    value: $ngrokAuthToken,
                    placeholder: "2X... (Leave blank if already configured in CLI)"
                )
            }
        }
    }
}
