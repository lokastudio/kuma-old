import SwiftUI

struct MiniLiveLogsView: View {
    let entries: [CircularLogBuffer.Entry]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if entries.isEmpty {
                Text("No recent log output")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .center)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                                Text(entry.message)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(entry.isError ? Color.red.opacity(0.9) : Color.white.opacity(0.8))
                                    .id(index)
                            }
                        }
                        .padding(8)
                    }
                    .frame(height: 120)
                    .background(Color.black.opacity(0.3))
                    .cornerRadius(6)
                    .onChange(of: entries.count) { _, _ in
                        if let lastIndex = entries.indices.last {
                            proxy.scrollTo(lastIndex, anchor: .bottom)
                        }
                    }
                }
            }
        }
    }
}
