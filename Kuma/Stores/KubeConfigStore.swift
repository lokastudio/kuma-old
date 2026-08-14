import Foundation
import Observation

@Observable
@MainActor
final class KubeConfigStore {
    var kubeConfigs: [KubeConfig] = []
    var selectedKubeConfigID: UUID?
    
    private let repository: any KubeConfigStoring
    
    init(repository: any KubeConfigStoring) {
        self.repository = repository
    }
    
    func loadKubeConfigs() async {
        do {
            kubeConfigs = try await repository.fetchAll()
            if selectedKubeConfigID == nil {
                selectedKubeConfigID = kubeConfigs.first?.id
            }
        } catch {
            print("Failed to load KubeConfigs: \(error)")
        }
    }
    
    func loadConfigs() async {
        await loadKubeConfigs()
    }
}
