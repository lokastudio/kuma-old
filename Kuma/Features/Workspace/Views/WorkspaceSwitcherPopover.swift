import SwiftUI

struct WorkspaceSwitcherPopover: View {
    @Environment(AppStore.self) private var appStore
    
    let store: SidebarStore
    let activeWorkspaceID: UUID
    @Binding var isPresented: Bool
    
    @State private var isHoveringActiveRow = false
    @State private var isHoveringActiveSettings = false
    
    private var workspaces: [Workspace] {
        appStore.workspaceStore.workspaces
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with decorative Ellipsis
            HStack {
                Text("Workspace")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.primary)
                
                Spacer()
                
                Image(systemName: "ellipsis")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.secondary.opacity(0.8))
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 8)
            
            // Active Workspace Container Box
            if let activeWS = workspaces.first(where: { $0.id == activeWorkspaceID }) {
                HStack(spacing: 10) {
                    WorkspaceAvatarView(workspace: activeWS, size: 32)
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text(activeWS.name)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.primary)
                            .lineLimit(1)
                        
                        Text("Active Workspace")
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                    }
                    
                    Spacer()
                    
                    // Muted checkmark transitioning to settings gear button on hover
                    ZStack {
                        if isHoveringActiveRow {
                            Button(action: {
                                isPresented = false
                                DispatchQueue.main.async {
                                    store.workspaceToEdit = activeWS
                                }
                            }) {
                                Image(systemName: "gearshape")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.primary.opacity(isHoveringActiveSettings ? 1.0 : 0.5))
                                    .frame(width: 24, height: 24)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .onHover { isHoveringActiveSettings = $0 }
                        } else {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color.secondary)
                                .frame(width: 24, height: 24)
                        }
                    }
                }
                .padding(8)
                .background(Color.primary.opacity(0.03))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                )
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                .onHover { isHoveringActiveRow = $0 }
                .contextMenu {
                    Button("Edit Workspace...") {
                        isPresented = false
                        DispatchQueue.main.async {
                            store.workspaceToEdit = activeWS
                        }
                    }
                }
            }
            
            // Inactive Workspaces (Compact List)
            let inactiveWS = workspaces.filter { $0.id != activeWorkspaceID }
            if !inactiveWS.isEmpty {
                VStack(spacing: 2) {
                    ForEach(inactiveWS) { ws in
                        InactiveWorkspaceRow(
                            workspace: ws,
                            onSelect: {
                                store.selectWorkspace(ws)
                                isPresented = false
                            },
                            onEdit: {
                                isPresented = false
                                DispatchQueue.main.async {
                                    store.workspaceToEdit = ws
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 12)
            }
            
            // Subtle Divider (matching sidebar style)
            Rectangle()
                .fill(KumaTheme.Sidebar.dividerColor)
                .frame(height: 1)
                .padding(.horizontal, 12)
                .padding(.top, 6)
                .padding(.bottom, 6)
            
            // "Add another workspace" action button at the bottom
            BottomActionButton(title: "Add another workspace") {
                isPresented = false
                DispatchQueue.main.async {
                    store.showCreateSheet = true
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .frame(width: 250)
    }
}

struct InactiveWorkspaceRow: View {
    let workspace: Workspace
    let onSelect: () -> Void
    let onEdit: () -> Void
    
    @State private var isHovered = false
    @State private var isHoveringGear = false
    
    var body: some View {
        HStack(spacing: 0) {
            // Clickable area to switch workspace
            HStack(spacing: 10) {
                WorkspaceAvatarView(workspace: workspace, size: 24)
                
                Text(workspace.name)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.primary)
                    .lineLimit(1)
                
                Spacer()
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)
            
            // Gear settings icon revealed on hover
            ZStack {
                if isHovered {
                    Image(systemName: "gearshape")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.primary.opacity(isHoveringGear ? 1.0 : 0.5))
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onEdit)
                        .onHover { isHoveringGear = $0 }
                        .transition(.opacity)
                } else {
                    Spacer()
                        .frame(width: 24, height: 24)
                }
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(isHovered ? Color.primary.opacity(0.04) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
        .contextMenu {
            Button("Switch to \(workspace.name)") {
                onSelect()
            }
            Button("Edit Workspace...") {
                onEdit()
            }
        }
    }
}
