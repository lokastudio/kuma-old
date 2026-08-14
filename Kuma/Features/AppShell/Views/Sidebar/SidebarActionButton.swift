import SwiftUI

struct SidebarActionButton: View {
    let action: SidebarAction

    @State private var isHovering = false

    var body: some View {
        Button {
            action.handler()
        } label: {
            Image(systemName: action.icon)
                .imageScale(.small)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isHovering ? Color.primary : Color.secondary)
                .frame(width: KumaTheme.Sidebar.actionButtonSize, height: KumaTheme.Sidebar.actionButtonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(action.tooltip)
        .onHover { isHovering = $0 }
        .animation(.easeInOut(duration: 0.1), value: isHovering)
    }
}
