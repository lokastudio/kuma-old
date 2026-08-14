import SwiftUI

struct SidebarView: View {
    var store: SidebarStore

    private struct FlattenedRow: Identifiable {
        let id: UUID
        let entry: SidebarEntry
        let indentLevel: Int
        let isPlaceholder: Bool
        let hasDividerAfter: Bool
    }

    private var flattenedRows: [FlattenedRow] {
        var result: [FlattenedRow] = []
        
        func appendEntry(_ entry: SidebarEntry, indentLevel: Int) {
            if case .divider = entry {
                result.append(
                    FlattenedRow(
                        id: entry.id,
                        entry: entry,
                        indentLevel: indentLevel,
                        isPlaceholder: false,
                        hasDividerAfter: false
                    )
                )
                return
            }
            
            result.append(
                FlattenedRow(
                    id: entry.id,
                    entry: entry,
                    indentLevel: indentLevel,
                    isPlaceholder: false,
                    hasDividerAfter: false
                )
            )
            
            if case .item(let node) = entry, let children = node.children, store.isExpanded(node.id) {
                if children.isEmpty {
                    let placeholderId = UUID.stable(node.id.uuidString + ".empty-placeholder")
                    let placeholderNode = SidebarNode(
                        id: placeholderId,
                        title: emptyPlaceholderText(for: node),
                        icon: .system("")
                    )
                    result.append(
                        FlattenedRow(
                            id: placeholderId,
                            entry: .item(placeholderNode),
                            indentLevel: indentLevel + 1,
                            isPlaceholder: true,
                            hasDividerAfter: false
                        )
                    )
                } else {
                    for child in children {
                        appendEntry(child, indentLevel: indentLevel + 1)
                    }
                }
            }
        }
        
        for (index, entry) in store.entries.enumerated() {
            if case .divider = entry {
                continue
            }
            
            let startCount = result.count
            appendEntry(entry, indentLevel: 0)
            
            let nextIndex = index + 1
            if nextIndex < store.entries.count, case .divider = store.entries[nextIndex] {
                if result.count > startCount, let lastIndex = result.indices.last {
                    result[lastIndex] = FlattenedRow(
                        id: result[lastIndex].id,
                        entry: result[lastIndex].entry,
                        indentLevel: result[lastIndex].indentLevel,
                        isPlaceholder: result[lastIndex].isPlaceholder,
                        hasDividerAfter: true
                    )
                }
            }
        }
        
        return result
    }

    @ViewBuilder
    var body: some View {
        VStack(spacing: 0) {
            List {
                ForEach(flattenedRows) { item in
                    VStack(spacing: 0) {
                        cellView(for: item)
                            .padding(.top, {
                                if case .item(let node) = item.entry, node.isSpecialHeader {
                                    return KumaTheme.Sidebar.specialHeaderTopPadding
                                }
                                return 0
                            }())
                        
                        if item.hasDividerAfter {
                            Rectangle()
                                .fill(KumaTheme.Sidebar.dividerColor)
                                .frame(height: 1)
                                .padding(.top, 6)
                                .padding(.bottom, 4)
                                .padding(.horizontal, 8)
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
            }
            .listStyle(.sidebar)
            .padding(.horizontal, -8)
            .focusable()
            .focusEffectDisabled()
            .onMoveCommand { direction in
                handleMove(direction)
            }

            // Sidebar Footer
            VStack(spacing: 0) {
                Rectangle()
                    .fill(KumaTheme.Sidebar.dividerColor)
                    .frame(height: 1)
                    .padding(.horizontal, 8)
                
                HStack(spacing: KumaTheme.Sidebar.footerSpacing) {
                    SidebarFooterButton(icon: "gear", tooltip: "Settings") {
                        store.selectedID = .stable("settings")
                    }
                    
                    SidebarFooterButton(icon: "questionmark.circle", tooltip: "Help") {
                        if let url = URL(string: "https://www.linkedin.com/in/putra-rama-setiawan/") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, KumaTheme.Sidebar.footerHorizontalPadding)
                .padding(.vertical, KumaTheme.Sidebar.footerVerticalPadding)
            }
            .background(Color.clear)
        }
        .navigationTitle("Kuma")
        .navigationSplitViewColumnWidth(
            min: KumaTheme.Sidebar.widthMin,
            ideal: KumaTheme.Sidebar.widthIdeal,
            max: KumaTheme.Sidebar.widthMax
        )
    }

    @ViewBuilder
    private func cellView(for item: FlattenedRow) -> some View {
        switch item.entry {
        case .item(let node):
            if node.isWorkspace {
                SidebarWorkspaceRow(
                    node: node,
                    store: store,
                    isSelected: store.selectedID == node.id,
                    onSelect: { store.selectedID = node.id }
                )
            } else if item.isPlaceholder {
                SidebarEmptyPlaceholderRow(
                    title: node.title,
                    indentLevel: item.indentLevel
                )
            } else {
                SidebarRowView(
                    node: node,
                    isSelected: store.selectedID == node.id,
                    isExpanded: store.isExpanded(node.id),
                    indentLevel: item.indentLevel,
                    onSelect: { store.selectedID = node.id },
                    onToggleExpand: {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            store.toggleExpanded(node.id)
                        }
                    }
                )
            }
            
        case .divider:
            Rectangle()
                .fill(KumaTheme.Sidebar.dividerColor)
                .frame(height: 1)
                .padding(.leading, CGFloat(item.indentLevel) * KumaTheme.Sidebar.indentWidth + 8)
                .padding(.trailing, 8)
                .frame(height: 8)
        }
    }

    private func handleMove(_ direction: MoveCommandDirection) {
        let navigableRows = flattenedRows.filter { isNavigable($0) }
        guard !navigableRows.isEmpty else { return }
        
        let currentIndex = navigableRows.firstIndex(where: { $0.id == store.selectedID })
        
        switch direction {
        case .down:
            if let index = currentIndex {
                let nextIndex = index + 1
                if nextIndex < navigableRows.count {
                    store.selectedID = navigableRows[nextIndex].id
                }
            } else {
                store.selectedID = navigableRows.first?.id
            }
        case .up:
            if let index = currentIndex {
                let prevIndex = index - 1
                if prevIndex >= 0 {
                    store.selectedID = navigableRows[prevIndex].id
                }
            } else {
                store.selectedID = navigableRows.last?.id
            }
        case .left:
            if let selectedID = store.selectedID,
               let row = navigableRows.first(where: { $0.id == selectedID }),
               case .item(let node) = row.entry,
               node.children != nil,
               store.isExpanded(selectedID) {
                withAnimation(.easeInOut(duration: 0.15)) {
                    _ = store.expandedIDs.remove(selectedID)
                }
            }
        case .right:
            if let selectedID = store.selectedID,
               let row = navigableRows.first(where: { $0.id == selectedID }),
               case .item(let node) = row.entry,
               node.children != nil,
               !store.isExpanded(selectedID) {
                withAnimation(.easeInOut(duration: 0.15)) {
                    _ = store.expandedIDs.insert(selectedID)
                }
            }
        default:
            break
        }
    }

    private func isNavigable(_ item: FlattenedRow) -> Bool {
        switch item.entry {
        case .item:
            if item.isPlaceholder {
                return false
            }
            return true
        case .divider:
            return false
        }
    }

    private func emptyPlaceholderText(for node: SidebarNode) -> String {
        if node.title == "Starred" {
            return "No starred items"
        } else if node.title == "Services" {
            return "No services"
        } else {
            return "Empty"
        }
    }
}
