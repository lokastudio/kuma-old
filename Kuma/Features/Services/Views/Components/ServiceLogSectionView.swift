import SwiftUI

struct ServiceLogSectionView: View {
    let logs: [LogEntry]
    var maxHeight: CGFloat? = nil
    var allowHorizontalScroll: Bool = false
    
    var body: some View {
        if logs.isEmpty {
            Text("No logs yet. Start the runner to see output.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 24)
        } else {
            ScrollViewReader { proxy in
                ScrollView(allowHorizontalScroll ? [.horizontal, .vertical] : [.vertical]) {
                    LazyVStack(alignment: .leading, spacing: 1) {
                        ForEach(logs) { line in
                            HStack(alignment: .top, spacing: 8) {
                                Text(line.timestamp, format: .dateTime.hour().minute().second())
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 64, alignment: .trailing)
                                    .fixedSize()
                                
                                Text(line.message)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(line.level == .error ? .red : line.level == .warn ? .orange : .primary)
                                    .textSelection(.enabled)
                                    .lineLimit(allowHorizontalScroll ? 1 : nil)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(.vertical, 1)
                            .id(line.id)
                        }
                    }
                }
                .frame(maxHeight: maxHeight)
                .onChange(of: logs.count) { _, _ in
                    if let last = logs.last {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }
}
