import Foundation
import os

@MainActor
final class ServiceContainerPoller {
    private let logger = Logger(subsystem: "com.kuma.app", category: "Poller")
    private var pollerTask: Task<Void, Never>?
    
    init() {}
    
    func start() {
        stop()
        pollerTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
            }
        }
    }
    
    func stop() {
        pollerTask?.cancel()
        pollerTask = nil
    }
}
