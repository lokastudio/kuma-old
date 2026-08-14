import SwiftUI
import Observation

@Observable
@MainActor
final class SidebarStore {
    var entries: [SidebarEntry]
    var workspaces: [Workspace] = []

    var showCreateSheet: Bool = false
    var showCreateServiceSheet: Bool = false
    var workspaceToEdit: Workspace? = nil

    var activeWorkspaceID: UUID? {
        for entry in entries {
            if case .item(let node) = entry, node.isWorkspace {
                if node.id != .stable("workspace.default-space") {
                    return node.id
                }
            }
        }
        return workspaces.first?.id
    }

    var selectedID: UUID? {
        didSet {
            saveSelectedID()
        }
    }

    var expandedIDs: Set<UUID> {
        didSet {
            saveExpandedIDs()
        }
    }

    private let selectedIDKey = "kuma.sidebar.selectedID"
    private let expandedIDsKey = "kuma.sidebar.expandedIDs"
    private let activeWorkspaceIDKey = "kuma.sidebar.activeWorkspaceID"

    private let workspaceRepository: WorkspaceStoring

    init(entries: [SidebarEntry], selectedID: UUID? = nil, expandedIDs: Set<UUID> = [], workspaceRepository: WorkspaceStoring? = nil) {
        self.entries = entries
        self.expandedIDs = expandedIDs
        self.workspaceRepository = workspaceRepository ?? WorkspaceRepository()
        
        if let savedExpandedArr = UserDefaults.standard.stringArray(forKey: expandedIDsKey) {
            let loadedIDs = savedExpandedArr.compactMap { UUID(uuidString: $0) }
            self.expandedIDs = Set(loadedIDs)
        }
    }
    
    func syncWorkspaces(_ loaded: [Workspace]) {
        self.workspaces = loaded
        
        let activeWS: Workspace?
        if let savedActiveWSStr = UserDefaults.standard.string(forKey: activeWorkspaceIDKey),
           let savedActiveUUID = UUID(uuidString: savedActiveWSStr),
           let found = loaded.first(where: { $0.id == savedActiveUUID }) {
            activeWS = found
        } else if let savedSelectedStr = UserDefaults.standard.string(forKey: selectedIDKey),
                   let savedUUID = UUID(uuidString: savedSelectedStr),
                   let found = loaded.first(where: { $0.id == savedUUID }) {
            activeWS = found
        } else {
            activeWS = loaded.first
        }
        
        if let active = activeWS {
            self.entries = self.entries.map { entry in
                if case .item(let node) = entry, node.isWorkspace {
                    let updatedNode = SidebarNode(
                        id: active.id,
                        title: active.name,
                        icon: node.icon,
                        children: node.children,
                        actions: node.actions,
                        isWorkspace: true,
                        isSpecialHeader: node.isSpecialHeader,
                        isExpandedByDefault: node.isExpandedByDefault
                    )
                    return .item(updatedNode)
                }
                return entry
            }
            
            if let savedSelectedStr = UserDefaults.standard.string(forKey: selectedIDKey),
               let savedUUID = UUID(uuidString: savedSelectedStr) {
                self.selectedID = savedUUID
            } else {
                self.selectedID = .stable("services")
            }
        }
    }
    
    func loadWorkspaces() async {
        let loaded = (try? await workspaceRepository.fetchAll()) ?? []
        syncWorkspaces(loaded)
    }

    private func saveSelectedID() {
        if let selectedID = selectedID {
            UserDefaults.standard.set(selectedID.uuidString, forKey: selectedIDKey)
        } else {
            UserDefaults.standard.removeObject(forKey: selectedIDKey)
        }
    }

    private func saveExpandedIDs() {
        let strings = expandedIDs.map { $0.uuidString }
        UserDefaults.standard.set(strings, forKey: expandedIDsKey)
    }

    func toggleExpanded(_ id: UUID) {
        if expandedIDs.contains(id) {
            expandedIDs.remove(id)
        } else {
            expandedIDs.insert(id)
        }
    }

    func isExpanded(_ id: UUID) -> Bool {
        expandedIDs.contains(id)
    }
    
    func selectWorkspace(_ workspace: Workspace) {
        self.entries = self.entries.map { entry in
            if case .item(let node) = entry, node.isWorkspace {
                let updatedNode = SidebarNode(
                    id: workspace.id,
                    title: workspace.name,
                    icon: node.icon,
                    children: node.children,
                    actions: node.actions,
                    isWorkspace: true,
                    isSpecialHeader: node.isSpecialHeader,
                    isExpandedByDefault: node.isExpandedByDefault
                )
                return .item(updatedNode)
            }
            return entry
        }
        
        self.selectedID = .stable("services")
        
        UserDefaults.standard.set(workspace.id.uuidString, forKey: activeWorkspaceIDKey)
        Task {
            await loadWorkspaces()
        }
    }
    
    func refreshActiveWorkspace() {
        Task {
            await loadWorkspaces()
        }
    }
    
    func fetchAllWorkspaces() -> [Workspace] {
        return workspaces
    }
}

extension SidebarStore {
    static func makeDefault(workspaceRepository: WorkspaceStoring? = nil) -> SidebarStore {
        return SidebarStore(
            entries: kumaDefaultEntries,
            workspaceRepository: workspaceRepository
        )
    }
}