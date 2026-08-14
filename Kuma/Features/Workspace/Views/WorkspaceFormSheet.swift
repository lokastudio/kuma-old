import SwiftUI
import UniformTypeIdentifiers

enum WorkspaceFormMode: Equatable {
    case create
    case edit(Workspace)
}

struct WorkspaceFormSheet: View {
    @Environment(AppStore.self) private var appStore
    
    let store: SidebarStore
    let mode: WorkspaceFormMode
    
    @State private var name: String = ""
    @State private var selectedImagePath: String? = nil
    @State private var previewImage: NSImage? = nil
    @State private var errorMessage: String? = nil
    @State private var isHoveringAvatar = false
    @State private var isHoveringDelete = false
    @State private var showDeleteAlert = false
    
    init(store: SidebarStore, mode: WorkspaceFormMode) {
        self.store = store
        self.mode = mode
        
        switch mode {
        case .create:
            _name = State(initialValue: "")
        case .edit(let ws):
            _name = State(initialValue: ws.name)
            _selectedImagePath = State(initialValue: ws.imagePath)
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                // 1. Workspace Info (Avatar Picker & Name)
                VStack(spacing: 20) {
                    avatarPickerSection
                    
                    KumaTextField(
                        label: "Workspace Name",
                        value: $name,
                        placeholder: "My Workspace"
                    )
                }
                .padding(.top, 10)
                
                if let error = errorMessage {
                    Text(error)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.red)
                        .padding(.top, -8)
                }
                
                // 2. Danger Zone / Delete Button (only if editing and >1 workspace)
                if case .edit = mode, appStore.workspaceStore.workspaces.count > 1 {
                    KumaFormSection(title: "Danger Zone", style: .danger) {
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.red.opacity(0.8))
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Delete Workspace")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.primary)
                                Text("Permanently remove this workspace and all associated configuration.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            
                            Spacer()
                            
                            Button(role: .destructive) {
                                showDeleteAlert = true
                            } label: {
                                Text("Delete...")
                                    .foregroundStyle(Color.red)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
            .navigationTitle(mode == .create ? "New Workspace" : "Workspace Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismissSheet()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(mode == .create ? "Add" : "Save") {
                        saveChanges()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .frame(width: FormSheetLayout.minWidth)
        .frame(minHeight: 280, maxHeight: 500)
        .alert("Delete Workspace?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                if case .edit(let ws) = mode {
                    performDeletion(ws)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if case .edit(let ws) = mode {
                Text("Are you sure you want to delete '\(ws.name)'? This action cannot be undone.")
            }
        }
        .onAppear {
            if case .edit(let ws) = mode, let imgPath = ws.imagePath {
                DispatchQueue.global(qos: .userInitiated).async {
                    if let nsImg = NSImage(contentsOfFile: imgPath) {
                        DispatchQueue.main.async {
                            self.previewImage = nsImg
                        }
                    }
                }
            }
        }
    }
    
    private var avatarPickerSection: some View {
        VStack(spacing: 8) {
            Button(action: selectImage) {
                ZStack {
                    WorkspaceAvatarView(
                        name: name,
                        imagePath: selectedImagePath,
                        cacheTriggerDate: nil,
                        size: 80
                    )
                    
                    // Hover Action Overlay
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.black.opacity(isHoveringAvatar ? 0.4 : 0.0))
                        .overlay(
                            Image(systemName: "camera.fill")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundStyle(.white)
                                .opacity(isHoveringAvatar ? 1.0 : 0.0)
                        )
                }
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 4, y: 2)
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isHoveringAvatar = hovering
                }
            }
            
            HStack(spacing: 8) {
                if previewImage != nil || selectedImagePath != nil {
                    Button(action: {
                        if case .edit = mode {
                            selectedImagePath = "" // empty string triggers removal
                        } else {
                            selectedImagePath = nil
                        }
                        previewImage = nil
                    }) {
                        Text("Remove Photo")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.red)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(action: selectImage) {
                        Text("Choose Photo")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.accentColor)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private func selectImage() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image]
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                self.selectedImagePath = url.path
                self.previewImage = NSImage(contentsOfFile: url.path)
            }
        }
    }
    
    private func saveChanges() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "Name cannot be empty"
            return
        }
        
        Task {
            do {
                switch mode {
                case .create:
                    let newWS = try await appStore.workspaceStore.createWorkspace(name: trimmedName, imagePath: selectedImagePath)
                    store.selectWorkspace(newWS)
                case .edit(let ws):
                    _ = try await appStore.workspaceStore.updateWorkspace(
                        id: ws.id,
                        name: trimmedName,
                        imagePath: selectedImagePath
                    )
                    store.refreshActiveWorkspace()
                }
                dismissSheet()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
    
    private func performDeletion(_ ws: Workspace) {
        Task {
            do {
                try await appStore.workspaceStore.deleteWorkspace(id: ws.id)
                store.refreshActiveWorkspace()
                dismissSheet()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
    
    private func dismissSheet() {
        switch mode {
        case .create:
            store.showCreateSheet = false
        case .edit:
            store.workspaceToEdit = nil
        }
    }
}
