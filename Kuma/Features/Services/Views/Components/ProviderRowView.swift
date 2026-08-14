import SwiftUI

struct ProviderRowView: View {
    let provider: Provider
    let isActive: Bool
    let onTapRow: () -> Void
    let onDelete: (() -> Void)?
    
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(provider.type.gradient)
                    .frame(width: 24, height: 24)
                    .shadow(color: Color.black.opacity(0.04), radius: 1, y: 0.5)
                
                Image(systemName: provider.type.icon)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white)
            }
            
            VStack(alignment: .leading, spacing: 1) {
                Text(provider.displayName)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.primary)
                if provider.label != nil && !provider.label!.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text(provider.type.name)
                        .font(.system(size: 9.5))
                        .foregroundStyle(.tertiary)
                }
            }
            
            Spacer()
            
            if isActive {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 5, height: 5)
                    Text("Active")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 5)
                .padding(.vertical, 1.5)
                .background(Color.green.opacity(0.08), in: Capsule())
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(isActive ? Color.primary.opacity(0.03) : (isHovered ? Color.primary.opacity(0.02) : Color.clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(isActive ? Color.accentColor.opacity(0.2) : (isHovered ? Color(NSColor.gridColor).opacity(0.3) : Color.clear), lineWidth: 0.5)
        )
        .scaleEffect(isHovered ? 1.002 : 1.0)
        .animation(.spring(response: 0.15, dampingFraction: 0.8), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onTapRow()
        }
        .contextMenu {
            if let onDelete {
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Delete Configuration", systemImage: "trash")
                }
            }
        }
    }
}
