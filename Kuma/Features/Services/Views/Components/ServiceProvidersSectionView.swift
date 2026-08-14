import SwiftUI

struct ServiceProvidersSectionView: View {
    let serviceID: UUID
    let workspaceID: UUID
    var viewModel: ServicesDeckViewModel
    @Binding var selectedProviderID: UUID?
    let isRunning: Bool
    
    @State private var showInlineProviderForm: Bool = false
    @State private var editingProviderID: UUID? = nil
    @State private var newProviderLabel: String = ""
    @State private var newProviderType: ProviderType = .kubePortForward
    @State private var hoveredProviderID: UUID? = nil
    @State private var isAddHovered: Bool = false
    
    @State private var providerToDelete: Provider? = nil
    @State private var showDeleteProviderAlert: Bool = false
    
    private var serviceProviders: [Provider] {
        viewModel.providersList.filter { $0.serviceID == serviceID }
    }
    
    private var activeProvider: Provider? {
        guard let activeID = viewModel.activeProviderIDs[serviceID] else { return nil }
        return viewModel.providersList.first(where: { $0.id == activeID })
    }
    
    var body: some View {
        KumaFormSection(
            icon: "square.stack.3d.down.right.fill",
            title: "Execution Providers",
            subtitle: "Select runner configuration"
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if serviceProviders.isEmpty && !showInlineProviderForm {
                    VStack(alignment: .center, spacing: 8) {
                        Text("No providers configured yet.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Button {
                            newProviderLabel = ""
                            newProviderType = .kubePortForward
                            editingProviderID = nil
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                showInlineProviderForm = true
                            }
                        } label: {
                            Label("Add First Provider", systemImage: "plus")
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 12)
                } else if !showInlineProviderForm {
                    VStack(spacing: 6) {
                        ForEach(serviceProviders) { provider in
                            let isSelected = isProviderActive(provider.id)
                            
                            ProviderRowView(
                                provider: provider,
                                isActive: isSelected,
                                onTapRow: {
                                    handleTap(for: provider)
                                },
                                onDelete: serviceProviders.count > 1 ? {
                                    providerToDelete = provider
                                    showDeleteProviderAlert = true
                                } : nil
                            )
                            .contextMenu {
                                providerContextMenu(for: provider)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color.primary.opacity(0.01))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
                    )
                    .disabled(isRunning)
                    
                    if !isRunning {
                        HStack {
                            Button {
                                newProviderLabel = ""
                                newProviderType = .kubePortForward
                                editingProviderID = nil
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    showInlineProviderForm = true
                                }
                            } label: {
                                Text("Add provider")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(isAddHovered ? Color.primary : Color.secondary)
                            }
                            .buttonStyle(.plain)
                            .onHover { hovering in
                                isAddHovered = hovering
                            }
                            
                            Spacer()
                        }
                        .padding(.top, 4)
                        .padding(.horizontal, 4)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(
                                editingProviderID == nil ? "New Provider" : "Edit Provider",
                                systemImage: "square.stack.3d.down.right.fill"
                            )
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    showInlineProviderForm = false
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.bottom, 2)
                        
                        KumaTextField(
                            label: "Provider Label (Optional)",
                            value: $newProviderLabel,
                            placeholder: "My Dev Kube Context"
                        )
                        
                        if editingProviderID == nil {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Runner Engine Type")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                                 providerTypePicker
                            }
                        }
                        
                        HStack {
                            Spacer()
                            Button("Save") {
                                handleSaveProvider()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(12)
                    .background(Color.primary.opacity(0.02))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
                    )
                }
            }
        }
        .alert("Delete Provider Configuration", isPresented: $showDeleteProviderAlert, presenting: providerToDelete) { provider in
            Button("Delete", role: .destructive) {
                viewModel.deleteProvider(provider, workspaceID: workspaceID)
                if selectedProviderID == provider.id {
                    selectedProviderID = nil
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { provider in
            Text("Are you sure you want to permanently delete '\(provider.displayName)'? This will discard all associated runner configurations.")
        }
    }
    
    private func isProviderActive(_ providerID: UUID) -> Bool {
        if let selectedProviderID {
            return selectedProviderID == providerID
        }
        return activeProvider?.id == providerID
    }
    
    private var providerTypePicker: some View {
        Picker("", selection: $newProviderType) {
            ForEach(ProviderType.allCases, id: \.self) { type in
                Text(type.name).tag(type)
            }
        }
        .labelsHidden()
    }
    
    private func handleTap(for provider: Provider) {
        if !isRunning {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                selectedProviderID = provider.id
            }
            viewModel.switchActiveProvider(for: serviceID, to: provider, workspaceID: workspaceID)
        }
    }
    
    private func handleHover(hovering: Bool, for id: UUID) {
        withAnimation(.easeOut(duration: 0.15)) {
            if hovering {
                hoveredProviderID = id
            } else if hoveredProviderID == id {
                hoveredProviderID = nil
            }
        }
    }
    
    private func handleSaveProvider() {
        let trimmed = newProviderLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        let labelToSave: String? = trimmed.isEmpty ? nil : newProviderLabel
        if let editID = editingProviderID {
            if var existing = viewModel.providersList.first(where: { $0.id == editID }) {
                existing.label = labelToSave
                existing.updatedAt = Date()
                viewModel.saveNewProviderDraft(existing, workspaceID: workspaceID)
            }
        } else {
            let draft = Provider(
                id: UUID(),
                serviceID: serviceID,
                type: newProviderType,
                label: labelToSave,
                kubeConfigID: nil,
                kubeContext: nil,
                kubeNamespace: nil,
                targetName: nil,
                yamlConfig: nil,
                runCommand: nil,
                workingDirectory: nil,
                createdAt: Date(),
                updatedAt: Date()
            )
            viewModel.saveNewProviderDraft(draft, workspaceID: workspaceID)
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            showInlineProviderForm = false
        }
    }
    
    @ViewBuilder
    private func providerContextMenu(for provider: Provider) -> some View {
        Button {
            newProviderLabel = provider.label ?? ""
            newProviderType = provider.type
            editingProviderID = provider.id
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                showInlineProviderForm = true
            }
        } label: {
            Label("Edit", systemImage: "pencil")
        }
        
        if serviceProviders.count > 1 {
            Divider()
            
            Button(role: .destructive) {
                providerToDelete = provider
                showDeleteProviderAlert = true
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
