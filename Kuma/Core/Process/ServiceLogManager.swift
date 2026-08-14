import Foundation

/// Manages active `CircularLogBuffer` instances for running service sessions.
/// Thread safety: Fully synchronized via NSLock. Can be called from any background thread.
final class ServiceLogManager: @unchecked Sendable {
    private let lock = NSLock()
    private var logBuffers: [UUID: CircularLogBuffer] = [:]
    
    /// Get the log buffer for a service (nil if not running / no logs).
    func getLogBuffer(for serviceID: UUID) -> CircularLogBuffer? {
        lock.lock()
        defer { lock.unlock() }
        return logBuffers[serviceID]
    }
    
    /// Creates a fresh circular log buffer for a new service session.
    @discardableResult
    func createBuffer(for serviceID: UUID, capacity: Int) -> CircularLogBuffer {
        let buffer = CircularLogBuffer(capacity: capacity)
        lock.lock()
        logBuffers[serviceID] = buffer
        lock.unlock()
        return buffer
    }
    
    /// Appends a log line to a service's log buffer if active. Thread-safe, non-isolated.
    func appendLog(serviceID: UUID, message: String, isError: Bool = false) {
        lock.lock()
        let buffer = logBuffers[serviceID]
        lock.unlock()
        buffer?.append(message, isError: isError)
    }
    
    /// Clears and releases the log buffer for a service.
    func releaseBuffer(for serviceID: UUID) {
        lock.lock()
        let buffer = logBuffers.removeValue(forKey: serviceID)
        lock.unlock()
        buffer?.clear()
    }
    
    /// Clears and releases all active log buffers.
    func releaseAllBuffers() {
        lock.lock()
        let buffers = Array(logBuffers.values)
        logBuffers.removeAll()
        lock.unlock()
        for buffer in buffers {
            buffer.clear()
        }
    }
}
