import Foundation

public enum KubeTargetType: String, CaseIterable, Codable, Sendable {
    case pod = "pod"
    case service = "service"
    case deployment = "deployment"
    
    var label: String {
        switch self {
        case .pod: return "Pod"
        case .service: return "Service"
        case .deployment: return "Deployment"
        }
    }
    
    var description: String {
        switch self {
        case .pod: return "Connect to a specific pod instance or match by pattern"
        case .service: return "Forward traffic to a stable Kubernetes service endpoint"
        case .deployment: return "Forward traffic to a deployment resource"
        }
    }
    
    var prefix: String {
        switch self {
        case .pod: return "pod/"
        case .service: return "svc/"
        case .deployment: return "deploy/"
        }
    }
    
    var placeholder: String {
        switch self {
        case .pod: return "e.g. postgres-*"
        case .service: return "e.g. postgres-svc"
        case .deployment: return "e.g. postgres-deployment"
        }
    }
    
    func placeholder(usePattern: Bool) -> String {
        if usePattern {
            return "e.g. \(rawValue)-stage-*"
        } else {
            return placeholder
        }
    }
}
