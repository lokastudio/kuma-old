import Foundation

// MARK: - Workspace node (shared so SidebarStore can pre-select it)

let kumaWorkspaceNode = SidebarNode(
    id: .stable("workspace.default-space"),
    title: Workspace.defaultName,
    icon: .asset("DefaultWorkspace"),
    isWorkspace: true
)

let kumaDefaultEntries: [SidebarEntry] = [
    // Workspace row — always first
    .item(kumaWorkspaceNode),

    // Separator between Workspace and navigation
    .divider(),

    // .item(SidebarNode(
    //     id: .stable("notes"),
    //     title: "Notes",
    //     icon: .system("note.text"),
    //     actions: [
    //         SidebarAction(icon: "plus", tooltip: "New Note") {
    //             // TODO: add note action
    //         }
    //     ]
    // )),

    // .item(SidebarNode(
    //     id: .stable("task"),
    //     title: "Task",
    //     icon: .system("checkmark.circle"),
    //     actions: [
    //         SidebarAction(icon: "plus", tooltip: "New Task") {
    //             // TODO: add task action
    //         }
    //     ]
    // )),

    // .item(SidebarNode(
    //     id: .stable("reminder"),
    //     title: "Reminder",
    //     icon: .system("bell"),
    //     actions: [
    //         SidebarAction(icon: "plus", tooltip: "New Reminder") {
    //             // TODO: add reminder action
    //         }
    //     ]
    // )),

    // .item(SidebarNode(
    //     id: .stable("calendar"),
    //     title: "Calendar",
    //     icon: .system("calendar")
    // )),

    // .divider(),

    .item(SidebarNode(
        id: .stable("services"),
        title: "Services",
        icon: .system("cpu"),
        actions: [
            SidebarAction(icon: "plus", tooltip: "New Service") {
                NotificationCenter.default.post(name: .kumaCreateServiceRequested, object: nil)
            }
        ],
        isExpandedByDefault: false
    )),

    // .item(SidebarNode(
    //     id: .stable("labs"),
    //     title: "Labs",
    //     icon: .system("flask"),
    //     actions: [
    //         SidebarAction(icon: "plus", tooltip: "New Lab") {
    //             // TODO: add lab action
    //         }
    //     ]
    // )),

    // .item(SidebarNode(
    //     id: .stable("starred"),
    //     title: "Starred",
    //     icon: .system("star"),
    //     children: [],
    //     actions: [
    //         SidebarAction(icon: "plus", tooltip: "New Starred") {
    //             // TODO: add starred action
    //         }
    //     ],
    //     isSpecialHeader: true
    // )),
]

// MARK: - Default store factory

extension SidebarStore {
    static func makeDefault() -> SidebarStore {
        let expanded = Set(kumaDefaultEntries.compactMap { entry -> UUID? in
            if case .item(let node) = entry, node.children != nil, node.isExpandedByDefault {
                return node.id
            }
            return nil
        })
        return SidebarStore(
            entries: kumaDefaultEntries,
            selectedID: .stable("services"),
            expandedIDs: expanded
        )
    }
}
