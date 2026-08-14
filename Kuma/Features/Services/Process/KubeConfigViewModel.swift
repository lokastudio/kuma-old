import SwiftUI
import Observation

@Observable
@MainActor
final class KubeConfigViewModel {
    var availableKubeConfigs: [KubeConfig] = []
    var selectedKubeConfigID: UUID? = nil
    
    // Form inline states
    var showInlineNewConfigForm: Bool = false
    var editingKubeConfigID: UUID? = nil
    var showDeleteConfirmation: Bool = false
    var newKubeConfigName: String = ""
    var newKubeConfigContent: String = ""
    
    var connectionError: String? = nil
    var isLoadingNamespaces: Bool = false
    var connectionSuccess: Bool = false
    
    private let repo = KubeConfigRepository()
    
    init() {}
    
    func loadConfigs() {
        Task {
            if let configs = try? await repo.fetchAll() {
                self.availableKubeConfigs = configs
            }
        }
    }
    
    func saveConfig() async {
        let name = newKubeConfigName.trimmingCharacters(in: .whitespacesAndNewlines)
        let content = newKubeConfigContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty && !content.isEmpty else { return }
        
        do {
            if let editID = editingKubeConfigID {
                let updated = KubeConfig(
                    id: editID,
                    name: name,
                    configContent: content,
                    createdAt: Date(),
                    updatedAt: Date()
                )
                try await repo.update(updated)
            } else {
                let newID = UUID()
                let newConfig = KubeConfig(
                    id: newID,
                    name: name,
                    configContent: content,
                    createdAt: Date(),
                    updatedAt: Date()
                )
                try await repo.insert(newConfig)
                selectedKubeConfigID = newID
            }
            loadConfigs()
            showInlineNewConfigForm = false
        } catch {
            // fail silently
        }
    }
    
    func deleteConfig() async {
        guard let id = selectedKubeConfigID else { return }
        try? await repo.delete(id: id)
        selectedKubeConfigID = nil
        loadConfigs()
    }
    
    func testConnection(context: String) {
        guard let configID = selectedKubeConfigID else {
            connectionError = nil
            connectionSuccess = false
            return
        }
        guard let config = availableKubeConfigs.first(where: { $0.id == configID }) else { return }
        
        isLoadingNamespaces = true
        connectionError = nil
        connectionSuccess = false
        
        Task {
            do {
                let contexts = try await KubectlService.shared.parseContexts(from: config.configContent)
                let contextToUse = context.isEmpty ? contexts.first : context
                
                let isSuccess = try await KubectlService.shared.testConnection(kubeConfigContent: config.configContent, context: contextToUse)
                
                await MainActor.run {
                    self.isLoadingNamespaces = false
                    if isSuccess {
                        self.connectionSuccess = true
                        self.connectionError = nil
                    } else {
                        self.connectionSuccess = false
                        self.connectionError = "Unable to reach cluster"
                    }
                }
            } catch {
                await MainActor.run {
                    self.isLoadingNamespaces = false
                    self.connectionSuccess = false
                    self.connectionError = error.localizedDescription
                }
            }
        }
    }
}
