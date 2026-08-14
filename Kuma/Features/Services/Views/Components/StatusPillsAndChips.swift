import SwiftUI

struct StatusPillView: View {
    let text: String
    let color: Color
    var showDot: Bool = true
    var isGlowing: Bool = false
    var isLoading: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            if isLoading {
                MicroActivityRing()
                    .foregroundStyle(color)
            } else if showDot {
                ZStack {
                    if isGlowing {
                        Circle()
                            .fill(color)
                            .frame(width: 4, height: 4)
                            .blur(radius: 1.5)
                    }
                    Circle()
                         .fill(color)
                         .frame(width: 4, height: 4)
                }
            }
            Text(text)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(color)
                .lineLimit(1)
        }
        .fixedSize()
    }
}

struct PortChipsView: View {
    let ports: [String]
    var limit: Int = 2

    var body: some View {
        let visible = Array(ports.prefix(limit))
        let overflow = ports.count - visible.count

        HStack(spacing: 4) {
            ForEach(Array(visible.enumerated()), id: \.offset) { _, value in
                Text(value)
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(Color.primary.opacity(0.03))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                    }
                    .fixedSize()
            }
            if overflow > 0 {
                Text("+\(overflow)")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .fixedSize()
            }
        }
    }
}
