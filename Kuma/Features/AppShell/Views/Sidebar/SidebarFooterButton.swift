import SwiftUI

struct SidebarFooterButton: View {
    let icon: String
    let tooltip: String
    let action: () -> Void
    
    @State private var isHovering = false
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: KumaTheme.Sidebar.footerButtonIconSize, weight: .regular))
                .imageScale(.medium)
                .foregroundStyle(isHovering ? Color.primary : Color.secondary)
                .frame(width: KumaTheme.Sidebar.footerButtonSize, height: KumaTheme.Sidebar.footerButtonSize)
                .background(isHovering ? Color.secondary.opacity(KumaTheme.Sidebar.footerButtonHoverBgOpacity) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: KumaTheme.Sidebar.footerButtonCornerRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(tooltip)
        .onHover { isHovering = $0 }
        .animation(.easeInOut(duration: 0.1), value: isHovering)
    }
}
