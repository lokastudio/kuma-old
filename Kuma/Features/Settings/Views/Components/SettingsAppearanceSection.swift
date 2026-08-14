import SwiftUI

struct SettingsAppearanceSection: View {
    @AppStorage(SettingsStore.appearanceModeKey) private var appearanceModeRaw: String = AppearanceMode.system.rawValue
    
    private var selectedMode: AppearanceMode {
        AppearanceMode(rawValue: appearanceModeRaw) ?? .system
    }
    
    var body: some View {
        KumaFormSection(
            icon: "paintbrush.fill",
            title: "Appearance"
        ) {
            VStack(alignment: .leading, spacing: KumaSpacing.lg) {
                Text("Choose how Kuma looks. Select a theme or let it follow your system setting.")
                    .font(KumaFont.caption)
                    .foregroundStyle(.secondary)
                
                HStack(spacing: KumaSpacing.md) {
                    ForEach(AppearanceMode.allCases, id: \.self) { mode in
                        AppearanceCard(
                            mode: mode,
                            isSelected: selectedMode == mode,
                            onSelect: {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                    appearanceModeRaw = mode.rawValue
                                    switch mode {
                                    case .system:
                                        NSApp.appearance = nil
                                    case .light:
                                        NSApp.appearance = NSAppearance(named: .aqua)
                                    case .dark:
                                        NSApp.appearance = NSAppearance(named: .darkAqua)
                                    }
                                }
                            }
                        )
                    }
                }
            }
        }
    }
}

// MARK: - Appearance Card

private struct AppearanceCard: View {
    let mode: AppearanceMode
    let isSelected: Bool
    let onSelect: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: KumaSpacing.sm) {
                themePreview
                
                HStack(spacing: KumaSpacing.xs) {
                    Image(systemName: mode.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.kumaAccent : .secondary)
                    
                    Text(mode.label)
                        .font(KumaFont.caption)
                        .foregroundStyle(isSelected ? .primary : .secondary)
                }
                .padding(.bottom, KumaSpacing.xs)
            }
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                    .fill(isSelected ? Color.kumaAccent.opacity(0.06) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                    .stroke(
                        isSelected ? Color.kumaAccent.opacity(0.5) : Color(NSColor.separatorColor).opacity(isHovered ? 0.3 : 0.1),
                        lineWidth: isSelected ? 1.5 : 0.5
                    )
            )
            .scaleEffect(isHovered ? 1.02 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
    
    // MARK: - Theme Preview Thumbnail
    
    private var themePreview: some View {
        let isDark = mode == .dark || (mode == .system)
        
        return ZStack {
            if mode == .system {
                HStack(spacing: 0) {
                    Rectangle().fill(Color.white)
                    Rectangle().fill(Color(white: 0.15))
                }
            } else {
                Rectangle().fill(isDark ? Color(white: 0.15) : Color.white)
            }
            
            VStack(spacing: 0) {
                HStack(spacing: 3) {
                    Circle().fill(Color.red.opacity(0.8)).frame(width: 5, height: 5)
                    Circle().fill(Color.orange.opacity(0.8)).frame(width: 5, height: 5)
                    Circle().fill(Color.green.opacity(0.8)).frame(width: 5, height: 5)
                    Spacer()
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(isDark ? Color(white: 0.22) : Color(white: 0.92))
                
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 3) {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(isDark ? Color(white: 0.35) : Color(white: 0.75))
                            .frame(width: 24, height: 4)
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(Color.kumaAccent.opacity(0.6))
                            .frame(width: 28, height: 4)
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(isDark ? Color(white: 0.35) : Color(white: 0.75))
                            .frame(width: 20, height: 4)
                    }
                    .padding(5)
                    .frame(width: 40)
                    .background(isDark ? Color(white: 0.18) : Color(white: 0.95))
                    
                    VStack(alignment: .leading, spacing: 3) {
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(isDark ? Color(white: 0.3) : Color(white: 0.8))
                            .frame(height: 4)
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(isDark ? Color(white: 0.3) : Color(white: 0.8))
                            .frame(width: 40, height: 4)
                    }
                    .padding(6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(isDark ? Color(white: 0.13) : Color.white)
                }
                .frame(maxHeight: .infinity)
            }
            .padding(KumaSpacing.md)
        }
        .frame(height: 72)
        .clipShape(RoundedRectangle(cornerRadius: KumaRadius.sm, style: .continuous))
        .padding(.horizontal, KumaSpacing.sm)
        .padding(.top, KumaSpacing.sm)
    }
}
