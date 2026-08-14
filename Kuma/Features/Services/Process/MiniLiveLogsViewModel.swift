import Foundation
import Observation

/// Presentation layer between CircularLogBuffer and MiniLiveLogsView.
///
/// Responsibilities:
/// - Holds a reference to the service's log buffer
/// - Throttles UI updates (max ~5 refreshes/sec)
/// - Exposes a snapshot for the view to render
///
/// This is where observation and throttling live — NOT in the buffer.
@Observable
@MainActor
final class MiniLiveLogsViewModel {
    /// Current snapshot of log entries for the view to render.
    /// Updated at most every 200ms regardless of how fast logs arrive.
    private(set) var entries: [CircularLogBuffer.Entry] = []

    /// Whether there is an active buffer (i.e. service is running or has recent logs).
    var hasBuffer: Bool { buffer != nil }

    private var buffer: CircularLogBuffer?
    private var refreshTask: Task<Void, Never>?

    /// Attach a buffer when the service starts.
    func attach(_ buffer: CircularLogBuffer) {
        self.buffer = buffer
        entries = buffer.snapshot()
        startRefreshLoop()
    }

    /// Detach the buffer when the service stops.
    /// Takes a final snapshot, then releases the buffer reference.
    func detach() {
        refreshTask?.cancel()
        refreshTask = nil
        if let buffer {
            entries = buffer.snapshot()
        }
        buffer = nil
    }

    /// Force an immediate refresh (e.g. when inspector appears).
    func refresh() {
        guard let buffer else { return }
        entries = buffer.snapshot()
    }

    /// Clear the display.
    func clear() {
        buffer?.clear()
        entries = []
    }

    private func startRefreshLoop() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                guard let self, let buffer = self.buffer else { break }
                let snapshot = buffer.snapshot()
                // Only update if content actually changed (avoid unnecessary SwiftUI diffs)
                if snapshot.count != self.entries.count || !self.entriesMatch(snapshot) {
                    self.entries = snapshot
                }
            }
        }
    }

    /// Lightweight comparison — checks count + last message to avoid full diff.
    private func entriesMatch(_ other: [CircularLogBuffer.Entry]) -> Bool {
        guard entries.count == other.count else { return false }
        guard let lastSelf = entries.last, let lastOther = other.last else { return true }
        return lastSelf.message == lastOther.message && lastSelf.timestamp == lastOther.timestamp
    }

    deinit {
    }
}
