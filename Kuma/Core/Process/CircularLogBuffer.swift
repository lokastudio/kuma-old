import Foundation

/// Fixed-size circular buffer for Mini Live Logs.
///
/// This is a **pure data structure**. It knows nothing about SwiftUI,
/// rendering, throttling, scheduling, or view refresh.
///
/// Performance guarantees:
/// - Append: O(1)
/// - Memory: O(capacity) — constant regardless of total logs produced
/// - Snapshot: O(capacity)
///
/// Thread safety: All access is serialized via NSLock.
final class CircularLogBuffer: @unchecked Sendable {

    struct Entry {
        let timestamp: Date
        let message: String
        let isError: Bool
    }

    private let lock = NSLock()
    private var buffer: [Entry?]
    private var writeIndex = 0
    private var _count = 0

    let capacity: Int

    init(capacity: Int = 10) {
        self.capacity = capacity
        self.buffer = Array(repeating: nil, count: capacity)
    }

    /// O(1) append. When full, the oldest entry is silently discarded.
    func append(_ message: String, isError: Bool = false) {
        let entry = Entry(timestamp: Date(), message: message, isError: isError)
        lock.lock()
        buffer[writeIndex] = entry
        writeIndex = (writeIndex + 1) % capacity
        if _count < capacity { _count += 1 }
        lock.unlock()
    }

    /// Returns current entries in chronological order (oldest → newest).
    /// Always returns at most `capacity` entries.
    func snapshot() -> [Entry] {
        lock.lock()
        defer { lock.unlock() }
        guard _count > 0 else { return [] }

        var result: [Entry] = []
        result.reserveCapacity(_count)

        let start = _count < capacity ? 0 : writeIndex
        for i in 0..<_count {
            let idx = (start + i) % capacity
            if let entry = buffer[idx] {
                result.append(entry)
            }
        }
        return result
    }

    /// Discard all entries.
    func clear() {
        lock.lock()
        for i in 0..<capacity { buffer[i] = nil }
        writeIndex = 0
        _count = 0
        lock.unlock()
    }
}
