import Foundation
import Observation

@Observable
@MainActor
final class WorkspaceStore {
    private let repository: WorkspaceStoring
    private let imageStore: WorkspaceImageStore
    
    private(set) var workspaces: [Workspace] = []
    private(set) var isLoading = false
    private(set) var error: Error?
    
    init(repository: WorkspaceStoring = WorkspaceRepository(), imageStore: WorkspaceImageStore = .shared) {
        self.repository = repository
        self.imageStore = imageStore
    }
    
    func loadWorkspaces() async {
        isLoading = true
        error = nil
        do {
            workspaces = try await repository.fetchAll()
        } catch {
            self.error = error
        }
        isLoading = false
    }
    
    func createWorkspace(name: String, imagePath: String? = nil) async throws -> Workspace {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw NSError(domain: "WorkspaceStore", code: 1, userInfo: [NSLocalizedDescriptionKey: "Workspace name cannot be empty."])
        }
        
        let id = UUID()
        var savedImagePath: String? = nil
        if let origPath = imagePath {
            savedImagePath = try imageStore.storeImage(fromPath: origPath, forWorkspaceID: id)
        }
        
        let now = Date()
        let workspace = Workspace(id: id, name: trimmedName, imagePath: savedImagePath, createdAt: now, updatedAt: now)
        try await repository.insert(workspace)
        await loadWorkspaces()
        return workspace
    }
    
    func updateWorkspace(id: UUID, name: String, imagePath: String? = nil) async throws -> Workspace {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw NSError(domain: "WorkspaceStore", code: 1, userInfo: [NSLocalizedDescriptionKey: "Workspace name cannot be empty."])
        }
        
        guard var workspace = try await repository.fetch(id: id) else {
            throw NSError(domain: "WorkspaceStore", code: 2, userInfo: [NSLocalizedDescriptionKey: "Workspace not found."])
        }
        
        workspace.name = trimmedName
        workspace.updatedAt = Date()
        
        if let origPath = imagePath {
            if origPath.isEmpty {
                try? imageStore.deleteImage(forWorkspaceID: id)
                workspace.imagePath = nil
            } else if origPath != workspace.imagePath {
                try? imageStore.deleteImage(forWorkspaceID: id)
                workspace.imagePath = try imageStore.storeImage(fromPath: origPath, forWorkspaceID: id)
            }
        }
        
        try await repository.update(workspace)
        await loadWorkspaces()
        return workspace
    }
    
    func deleteWorkspace(id: UUID) async throws {
        let all = try await repository.fetchAll()
        guard all.count > 1 else {
            throw NSError(domain: "WorkspaceStore", code: 3, userInfo: [NSLocalizedDescriptionKey: "At least one workspace must remain."])
        }
        
        try? imageStore.deleteImage(forWorkspaceID: id)
        try await repository.delete(id: id)
        await loadWorkspaces()
    }
}
