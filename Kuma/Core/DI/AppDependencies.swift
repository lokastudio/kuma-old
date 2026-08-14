import Foundation
@preconcurrency import GRDB

struct AppDependencies: Sendable {
    let serviceRepository: ServiceStoring
    let providerRepository: ProviderStoring
    let workspaceRepository: WorkspaceStoring
    let kubeConfigRepository: KubeConfigStoring
    
    init(dbQueue: DatabaseQueue) {
        self.serviceRepository = ServiceRepository(dbQueue: dbQueue)
        self.providerRepository = ProviderRepository(dbQueue: dbQueue)
        self.workspaceRepository = WorkspaceRepository(dbQueue: dbQueue)
        self.kubeConfigRepository = KubeConfigRepository(dbQueue: dbQueue)
    }
    
    init(
        serviceRepository: ServiceStoring,
        providerRepository: ProviderStoring,
        workspaceRepository: WorkspaceStoring,
        kubeConfigRepository: KubeConfigStoring
    ) {
        self.serviceRepository = serviceRepository
        self.providerRepository = providerRepository
        self.workspaceRepository = workspaceRepository
        self.kubeConfigRepository = kubeConfigRepository
    }
}
