//
//  ServiceExecutionState.swift
//  Kuma
//
//  Created for Task 2.1 in accordance with AGENTS.md & ROADMAP.md.
//

import Foundation

/// Pure domain state machine representing the execution status of a Service in Kuma.
/// Multi-boolean status flags are strictly forbidden per AGENTS.md.
public enum ServiceExecutionState: String, Codable, Sendable, CaseIterable, Equatable, Hashable {
    /// Service is completely idle or stopped cleanly.
    case stopped
    
    /// Subprocess spawning or port-forward initializing.
    case starting
    
    /// Service active and responding / process running.
    case running
    
    /// Graceful termination (`SIGINT`/`SIGTERM`) in progress.
    case stopping
    
    /// Execution or port-forward failed or exited with error code.
    case failed
    
    // MARK: - Domain Computed Attributes
    
    /// Human-readable title for UI presentation.
    public var displayName: String {
        switch self {
        case .stopped:
            return "Stopped"
        case .starting:
            return "Starting..."
        case .running:
            return "Running"
        case .stopping:
            return "Stopping..."
        case .failed:
            return "Failed"
        }
    }
    
    /// Indicates whether the service is actively occupying resources or running.
    public var isActive: Bool {
        switch self {
        case .starting, .running:
            return true
        case .stopped, .stopping, .failed:
            return false
        }
    }
    
    /// Indicates whether the service is in a transient state.
    public var isTransitioning: Bool {
        switch self {
        case .starting, .stopping:
            return true
        case .stopped, .running, .failed:
            return false
        }
    }
    
    /// Indicates whether a start action can be safely triggered from this state.
    public var canStart: Bool {
        switch self {
        case .stopped, .failed:
            return true
        case .starting, .running, .stopping:
            return false
        }
    }
    
    /// Indicates whether a stop action can be safely triggered from this state.
    public var canStop: Bool {
        switch self {
        case .starting, .running:
            return true
        case .stopped, .stopping, .failed:
            return false
        }
    }
    
    /// State machine validation helper for transition checks.
    public func canTransition(to newState: ServiceExecutionState) -> Bool {
        switch (self, newState) {
        case (.stopped, .starting),
             (.starting, .running),
             (.starting, .failed),
             (.starting, .stopping),
             (.running, .stopping),
             (.running, .failed),
             (.stopping, .stopped),
             (.stopping, .failed),
             (.failed, .starting):
            return true
        case (let current, let target) where current == target:
            return true
        default:
            return false
        }
    }
}
