import SwiftUI

struct SidebarWorkspaceRow: View {
    @Environment(AppStore.self) private var appStore
    
    let node: SidebarNode
    let store: SidebarStore
    let isSelected: Bool
    let onSelect: () -> Void

    @State private var workspace: Workspace? = nil
    @State private var isHovering = false
    @State private var showSwitcher = false
    @State private var isHoveringChevron = false

    private var currentWorkspace: Workspace? {
        appStore.workspaceStore.workspaces.first(where: { $0.id == node.id })
    }

    private var rowBackground: some ShapeStyle {
        if isHovering || showSwitcher {
            return AnyShapeStyle(Color.secondary.opacity(KumaTheme.Sidebar.hoverBgOpacity))
        }
        return AnyShapeStyle(Color.clear)
    }

    var body: some View {
        Button(action: {
            showSwitcher = true
        }) {
            HStack(spacing: 8) {
                Group {
                    if let ws = currentWorkspace ?? workspace {
                        WorkspaceAvatarView(workspace: ws, size: KumaTheme.Sidebar.workspaceIconSize)
                    } else {
                        RoundedRectangle(cornerRadius: KumaTheme.Sidebar.workspaceCornerRadius, style: .continuous)
                            .fill(Color.secondary.opacity(0.15))
                    }
                }
                .frame(width: KumaTheme.Sidebar.workspaceIconSize, height: KumaTheme.Sidebar.workspaceIconSize)

                Text(currentWorkspace?.name ?? node.title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 0)

                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.secondary)
                    .opacity((isHovering || showSwitcher) ? 0.8 : 0.0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, KumaTheme.Sidebar.rowVerticalPadding)
        .padding(.horizontal, KumaTheme.Sidebar.rowHorizontalPadding)
        .background(rowBackground)
        .clipShape(RoundedRectangle(cornerRadius: KumaTheme.Sidebar.rowCornerRadius, style: .continuous))
        .foregroundStyle(Color.primary)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHovering = hovering
            }
        }
        .popover(isPresented: $showSwitcher, arrowEdge: .trailing) {
            WorkspaceSwitcherPopover(store: store, activeWorkspaceID: node.id, isPresented: $showSwitcher)
        }
        .task(id: node.id) {
            if currentWorkspace == nil {
                let repo = WorkspaceRepository()
                workspace = try? await repo.fetch(id: node.id)
            }
        }
        .accessibilityLabel(node.title)
        .accessibilityAddTraits(.isButton)
    }
}
