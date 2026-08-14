import SwiftUI
import UniformTypeIdentifiers

struct DependencyStatusRowView: View {
    let dependency: SystemDependency
    var isScanning: Bool = false
    var onBrowse: ((String) -> Void)? = nil
    
    var body: some View {
        HStack(spacing: KumaSpacing.md) {
            Image(systemName: dependency.iconName)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(dependency.isInstalled ? .primary : .secondary)
                .frame(width: 30, height: 30)
                .background(
                    Circle()
                        .fill(dependency.isInstalled ? Color.primary.opacity(0.1) : Color.primary.opacity(0.04))
                )
            
            VStack(alignment: .leading, spacing: 2) {
                Text(dependency.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                
                if isScanning {
                    Text("Checking PATH...")
                        .font(KumaFont.caption)
                        .foregroundColor(.secondary)
                        .transition(.opacity)
                } else if dependency.isInstalled {
                    if let path = dependency.path {
                        Text(path)
                            .font(KumaFont.code)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Installed")
                            .font(KumaFont.caption)
                            .foregroundColor(.secondary)
                    }
                } else {
                    Text("Not Found")
                        .font(KumaFont.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if isScanning {
                ProgressView()
                    .controlSize(.small)
                    .transition(.opacity)
            } else if dependency.isInstalled {
                HStack(spacing: KumaSpacing.xs) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                    Text("Available")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .transition(.opacity)
            } else {
                if let onBrowse {
                    Button(action: {
                        let panel = NSOpenPanel()
                        panel.allowsMultipleSelection = false
                        panel.canChooseFiles = true
                        panel.canChooseDirectories = false
                        
                        if dependency.id == "kubeconfig" {
                            var types: [UTType] = [.plainText]
                            if let yamlType = UTType(filenameExtension: "yaml") { types.append(yamlType) }
                            if let ymlType = UTType(filenameExtension: "yml") { types.append(ymlType) }
                            panel.allowedContentTypes = types
                        } else {
                            panel.allowedContentTypes = [.unixExecutable, .executable]
                        }
                        
                        if panel.runModal() == .OK, let url = panel.url {
                            onBrowse(url.path)
                        }
                    }) {
                        Text("Browse…")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.primary.opacity(0.08))
                            .cornerRadius(KumaRadius.sm)
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity)
                }
            }
        }
        .padding(KumaSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                .stroke(Color(NSColor.separatorColor), lineWidth: 0.5)
        )
        .animation(.easeInOut(duration: 0.2), value: isScanning)
        .animation(.easeInOut(duration: 0.2), value: dependency.isInstalled)
    }
}
