import SwiftUI

struct SidebarChevron: View {
    let isExpanded: Bool
    var onToggle: (() -> Void)? = nil

    @State private var isHovering = false

    var body: some View {
        Image(systemName: "chevron.right")
            .imageScale(.small)
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(isHovering ? Color.primary : Color.secondary)
            .rotationEffect(.degrees(isExpanded ? 90 : 0))
            .frame(width: 20, height: 20)
            .contentShape(Rectangle())
            .help(isExpanded ? "Collapse" : "Expand")
            .onHover { isHovering = $0 }
            .onTapGesture {
                onToggle?()
            }
            .animation(.easeInOut(duration: 0.1), value: isHovering)
    }
}
