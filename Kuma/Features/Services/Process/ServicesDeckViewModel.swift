import SwiftUI
import Observation
import os
import AppKit
import UniformTypeIdentifiers
import GRDB

@Observable
@MainActor
final class ServicesDeckViewModel {
    private let logger = Logger(subsystem: "com.kuma", category: "ServicesDeckViewModel")
    
    // Repositories
    private let serviceRepo = ServiceRepository()
    private let providerRepo = ProviderRepository()
    
    // UI States & Bindings
    var services: [Service] = []
    var providersList: [Provider] = []
    var portMappings: [UUID: [PortMapping]] = [:]
    var activeProviderIDs: [UUID: UUID] = [:]
    
    var selectedServiceID: UUID? = nil {
        didSet {
            if let store = AppStore.shared?.serviceStore {
                store.activeInspectorServiceID = selectedServiceID
            }
            if let id = selectedServiceID {
                Task {
                    await loadActiveServicePorts(serviceID: id)
                }
            } else {
                activeServicePorts = [:]
            }
        }
    }

    var activeServicePorts: [UUID: [PortMapping]] = [:]
    var isInspectorPresented: Bool = false
    var searchText: String = ""
    var listViewMode: DeckListViewMode = .card
    var selectedStatuses: Set<String> = []
    var selectedProviderTypes: Set<ProviderType> = []
    var sortBy: String = "Name"
    var isCreateSheetPresented: Bool = false
    var newProviderDraft: Provider? = nil
    
    // Delete Confirmation States
    var serviceToDelete: Service? = nil
    var showDeleteAlert: Bool = false
    
    // Error Alert States
    var activeErrorAlertMessage: String? = nil
    var showValidationErrorAlert: Bool = false
    
    // Cached filtered services to avoid recomputing on every render pass
    private(set) var filteredServices: [Service] = []
    
    init() {}
    
    // MARK: - Data Lifecycle
    
    func load(workspaceID: UUID) {
        Task {
            do {
                let fetchedServices = try await serviceRepo.fetchAll(forWorkspace: workspaceID)
                let serviceIDs = fetchedServices.map(\.id)
                let allProviders = try await providerRepo.fetchAll(forServiceIDs: serviceIDs)
                let providersByServiceID = Dictionary(grouping: allProviders, by: { $0.serviceID })
                
                var tempActiveProviderIDs: [UUID: UUID] = [:]
                for service in fetchedServices {
                    let providers = providersByServiceID[service.id] ?? []
                    let activeID = service.activeProviderID ?? providers.first?.id
                    if let activeID {
                        tempActiveProviderIDs[service.id] = activeID
                    }
                }
                
                let activeProviderIDsList = Array(tempActiveProviderIDs.values)
                let activeMappings = try await providerRepo.fetchAllPortMappings(forProviderIDs: activeProviderIDsList)
                let mappingsByProviderID = Dictionary(grouping: activeMappings, by: { $0.providerID })
                
                var tempPortMappings: [UUID: [PortMapping]] = [:]
                for service in fetchedServices {
                    if let activeID = tempActiveProviderIDs[service.id] {
                        tempPortMappings[service.id] = mappingsByProviderID[activeID] ?? []
                    }
                }
                
                self.services = fetchedServices
                self.providersList = allProviders
                self.portMappings = tempPortMappings
                self.activeProviderIDs = tempActiveProviderIDs
                self.recomputeFiltered()
                
                if let selectedID = selectedServiceID {
                    await loadActiveServicePorts(serviceID: selectedID)
                }
            } catch {
                self.logger.error("Failed to load services: \(error.localizedDescription)")
            }
        }
    }

    func startAllEnabled() {
        let targets = services.filter { !$0.isDisabled }
        guard !targets.isEmpty else { return }
        
        Task {
            for service in targets {
                guard let activeID = activeProviderIDs[service.id],
                      let provider = providersList.first(where: { $0.id == activeID }) else { continue }
                let ports = portMappings[service.id] ?? []
                
                Task {
                    do {
                        if let store = AppStore.shared?.serviceStore {
                            try await store.start(service: service, provider: provider, portMappings: ports)
                        }
                    } catch {
                        activeErrorAlertMessage = error.localizedDescription
                        showValidationErrorAlert = true
                    }
                    self.recomputeFiltered()
                }
                
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }
    }

    func recomputeFiltered() {
        let sortedAll = services.sorted(by: { $0.name.localizedCompare($1.name) == .orderedAscending })
        var results = sortedAll
        
        // Search Filter
        if !searchText.isEmpty {
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !query.isEmpty {
                results = results.filter { $0.name.localizedCaseInsensitiveContains(query) }
            }
        }
        
        // Status Filter
        if !selectedStatuses.isEmpty {
            results = results.filter { service in
                if service.isDisabled {
                    return selectedStatuses.contains("Disabled")
                } else {
                    let status = AppStore.shared?.serviceStore.getStatus(service.id) ?? .stopped
                    if status == .running {
                        return selectedStatuses.contains("Running")
                    } else {
                        return selectedStatuses.contains("Stopped")
                    }
                }
            }
        }
        
        // Provider Type Filter
        if !selectedProviderTypes.isEmpty {
            let providersByID = Dictionary(uniqueKeysWithValues: providersList.map { ($0.id, $0.type) })
            results = results.filter { service in
                guard let activeID = activeProviderIDs[service.id],
                      let type = providersByID[activeID] else { return false }
                return selectedProviderTypes.contains(type)
            }
        }
        
        // Apply Sorting
        switch sortBy {
        case "Status":
            results.sort { (s1, s2) -> Bool in
                let p1 = statusPriority(for: s1)
                let p2 = statusPriority(for: s2)
                if p1 != p2 {
                    return p1 < p2
                }
                return s1.name.localizedCompare(s2.name) == .orderedAscending
            }
        case "Created":
            results.sort { $0.createdAt > $1.createdAt } // Newest first
        default: // Name
            results.sort { $0.name.localizedCompare($1.name) == .orderedAscending }
        }
        
        self.filteredServices = results
    }
    
    // MARK: - Actions
    
    func toggleService(_ service: Service) {
        guard let activeID = activeProviderIDs[service.id],
              let provider = providersList.first(where: { $0.id == activeID }) else { return }
        let ports = portMappings[service.id] ?? []
        
        Task {
            do {
                if let store = AppStore.shared?.serviceStore {
                    try await store.toggle(service: service, provider: provider, portMappings: ports)
                }
            } catch {
                activeErrorAlertMessage = error.localizedDescription
                showValidationErrorAlert = true
            }
            recomputeFiltered()
        }
    }
    
    func restartService(_ service: Service) {
        guard let activeID = activeProviderIDs[service.id],
              let provider = providersList.first(where: { $0.id == activeID }) else { return }
        let ports = portMappings[service.id] ?? []
        
        Task {
            do {
                if let store = AppStore.shared?.serviceStore {
                    try await store.restart(service: service, provider: provider, portMappings: ports)
                }
            } catch {
                activeErrorAlertMessage = error.localizedDescription
                showValidationErrorAlert = true
            }
            recomputeFiltered()
        }
    }
    
    func toggleStatusFilter(_ status: String) {
        if selectedStatuses.contains(status) {
            selectedStatuses.remove(status)
        } else {
            selectedStatuses.insert(status)
        }
        recomputeFiltered()
    }
    
    func toggleProviderTypeFilter(_ type: ProviderType) {
        if selectedProviderTypes.contains(type) {
            selectedProviderTypes.remove(type)
        } else {
            selectedProviderTypes.insert(type)
        }
        recomputeFiltered()
    }
    
    func switchActiveProvider(for serviceID: UUID, to newProvider: Provider, workspaceID: UUID) {
        guard var service = services.first(where: { $0.id == serviceID }) else { return }
        service.activeProviderID = newProvider.id
        service.updatedAt = Date()
        
        Task {
            do {
                try await serviceRepo.update(service)
                
                if let store = AppStore.shared?.serviceStore {
                    if store.isRunning(serviceID) {
                        await store.stop(serviceID: serviceID)
                        load(workspaceID: workspaceID)
                        try? await Task.sleep(for: .milliseconds(200))
                        
                        let newPorts = portMappings[serviceID] ?? []
                        try await store.start(service: service, provider: newProvider, portMappings: newPorts)
                    } else {
                        load(workspaceID: workspaceID)
                    }
                } else {
                    load(workspaceID: workspaceID)
                }
            } catch {
                logger.error("Failed to update active provider: \(error.localizedDescription)")
            }
        }
    }
    
    func duplicateService(_ service: Service, workspaceID: UUID) {
        let newServiceID = UUID()
        let newProviderID = UUID()
        
        let newService = Service(
            id: newServiceID,
            name: "\(service.name) Copy",
            activeProviderID: newProviderID,
            workspaceID: service.workspaceID,
            isDisabled: service.isDisabled,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        let currentActiveID = activeProviderIDs[service.id]
        let currentProvider = providersList.first(where: { $0.id == currentActiveID })
        let ports = portMappings[service.id]
        
        Task {
            do {
                try await serviceRepo.insert(newService)
                
                if let currentProvider {
                    let duplicatedProvider = Provider(
                        id: newProviderID,
                        serviceID: newServiceID,
                        type: currentProvider.type,
                        label: currentProvider.label,
                        kubeConfigID: currentProvider.kubeConfigID,
                        kubeContext: currentProvider.kubeContext,
                        kubeNamespace: currentProvider.kubeNamespace,
                        targetName: currentProvider.targetName,
                        yamlConfig: currentProvider.yamlConfig,
                        runCommand: currentProvider.runCommand,
                        workingDirectory: currentProvider.workingDirectory,
                        createdAt: Date(),
                        updatedAt: Date()
                    )
                    
                    try await providerRepo.insert(duplicatedProvider)
                    
                    if let ports {
                        let duplicatedPorts = ports.map { PortMapping(id: UUID(), providerID: newProviderID, localPort: $0.localPort, remotePort: $0.remotePort) }
                        try await providerRepo.replacePortMappings(forProvider: newProviderID, duplicatedPorts)
                    }
                }
                load(workspaceID: workspaceID)
            } catch {
                logger.error("Failed to duplicate service: \(error.localizedDescription)")
            }
        }
    }
    
    func deleteService(_ service: Service, workspaceID: UUID) {
        Task {
            do {
                try await serviceRepo.delete(id: service.id)
                
                if selectedServiceID == service.id {
                    selectedServiceID = nil
                    isInspectorPresented = false
                }
                
                NotificationCenter.default.post(name: Notification.Name("kumaServiceDeleted"), object: service.id)
                
                if let store = AppStore.shared?.serviceStore {
                    await store.stop(serviceID: service.id)
                }
                load(workspaceID: workspaceID)
            } catch {
                logger.error("Failed to delete service: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Export Copying
    
    func copyAsJSON(for service: Service, provider: Provider) {
        let ports = portMappings[service.id] ?? []
        let json = """
        {
          "name": "\(service.name)",
          "provider": "kubernetes",
          "context": "\(provider.kubeContext ?? "default")",
          "namespace": "\(provider.kubeNamespace ?? "default")",
          "podPattern": "\(provider.targetName ?? "")",
          "ports": [\(ports.map { "\"\($0.localPort):\($0.remotePort)\"" }.joined(separator: ", "))]
        }
        """
        copyToClipboard(json)
    }
    
    func copyAsYAML(for service: Service, provider: Provider) {
        let ports = portMappings[service.id] ?? []
        let image = ServiceImageResolver.resolve(for: service.name, defaultFile: provider.yamlConfig ?? "image:latest")
        let portsList = ports.map { "      - \"\($0.localPort):\($0.remotePort)\"" }.joined(separator: "\n")
        let yaml = """
        version: '3.8'
        services:
          \(service.name.lowercased()):
            image: \(image)
            container_name: kuma-\(service.name.lowercased())
            ports:
        \(portsList)
            restart: always
        """
        copyToClipboard(yaml)
    }
    
    func copyAsShell(for service: Service, provider: Provider) {
        let cmd = provider.runCommand ?? "npm run dev"
        let script = """
        #!/bin/bash
        # Start command for Kuma Service: \(service.name)
        \(cmd)
        """
        copyToClipboard(script)
    }
    
    private func copyToClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.declareTypes([.string], owner: nil)
        pasteboard.setString(text, forType: .string)
    }
    
    private func statusPriority(for service: Service) -> Int {
        if service.isDisabled { return 6 }
        let status = AppStore.shared?.serviceStore.getStatus(service.id) ?? .stopped
        switch status {
        case .running:  return 1
        case .starting: return 2
        case .stopping: return 3
        case .error:    return 4
        case .stopped:  return 5
        }
    }
    
    func addService(
        name: String,
        description: String?,
        providerType: ProviderType,
        kubeConfigID: UUID? = nil,
        kubeContext: String? = nil,
        kubeNamespace: String? = nil,
        targetName: String? = nil,
        kubeTargetType: String? = nil,
        usePattern: Bool? = nil,
        yamlConfig: String? = nil,
        initialScript: String? = nil,
        runCommand: String? = nil,
        ports: [PortMapping] = [],
        workspaceID: UUID,
        isDisabled: Bool = false,
        workingDirectory: String? = nil,
        sshHost: String? = nil,
        sshUser: String? = nil,
        sshPort: Int? = nil,
        httpCheckUrl: String? = nil,
        httpCheckInterval: Int? = nil,
        tunnelType: String? = nil,
        tunnelTargetUrl: String? = nil,
        ngrokAuthToken: String? = nil,
        monitorProcessName: String? = nil,
        monitorInterval: Int? = nil
    ) {
        let serviceID = UUID()
        let providerID = UUID()
        
        let service = Service(
            id: serviceID,
            name: name,
            description: description,
            activeProviderID: providerID,
            workspaceID: workspaceID,
            isDisabled: isDisabled,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        let provider = Provider(
            id: providerID,
            serviceID: serviceID,
            type: providerType,
            label: nil,
            kubeConfigID: kubeConfigID,
            kubeContext: kubeContext,
            kubeNamespace: kubeNamespace,
            targetName: targetName,
            kubeTargetType: kubeTargetType,
            usePattern: usePattern,
            yamlConfig: yamlConfig,
            initialScript: initialScript,
            runCommand: runCommand,
            workingDirectory: workingDirectory,
            sshHost: sshHost,
            sshUser: sshUser,
            sshPort: sshPort,
            httpCheckUrl: httpCheckUrl,
            httpCheckInterval: httpCheckInterval,
            tunnelType: tunnelType,
            tunnelTargetUrl: tunnelTargetUrl,
            ngrokAuthToken: ngrokAuthToken,
            monitorProcessName: monitorProcessName,
            monitorInterval: monitorInterval,
            createdAt: Date(),
            updatedAt: Date()
        )
        
        Task {
            do {
                try await serviceRepo.insert(service)
                try await providerRepo.insert(provider)
                
                var portsToSave = ports
                if (providerType == .docker || providerType == .podman), let yaml = yamlConfig {
                    portsToSave = parsePortsFromYAML(yaml)
                }
                
                let updatedPorts = portsToSave.map { PortMapping(id: UUID(), providerID: providerID, localPort: $0.localPort, remotePort: $0.remotePort) }
                try await providerRepo.replacePortMappings(forProvider: providerID, updatedPorts)
                
                load(workspaceID: workspaceID)
                NotificationCenter.default.post(name: Notification.Name("kumaServiceAdded"), object: nil)
            } catch {
                logger.error("Failed to add new service: \(error.localizedDescription)")
            }
        }
    }
    
    private func parsePortsFromYAML(_ yaml: String) -> [PortMapping] {
        var parsedPorts: [PortMapping] = []
        let lines = yaml.components(separatedBy: .newlines)
        
        let pattern = #"-\s*['"]?(\d+):(\d+)['"]?"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return []
        }
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let range = NSRange(location: 0, length: trimmed.utf16.count)
            if let match = regex.firstMatch(in: trimmed, options: [], range: range) {
                if match.numberOfRanges >= 3 {
                    let localRange = match.range(at: 1)
                    let remoteRange = match.range(at: 2)
                    
                    if let localSub = Range(localRange, in: trimmed),
                       let remoteSub = Range(remoteRange, in: trimmed),
                       let localPort = Int(trimmed[localSub]),
                       let remotePort = Int(trimmed[remoteSub]) {
                        parsedPorts.append(PortMapping(
                            id: UUID(),
                            providerID: UUID(),
                            localPort: localPort,
                            remotePort: remotePort
                        ))
                    }
                }
            }
        }
        return parsedPorts
    }
    
    @MainActor
    func updateServiceConfig(
        service: Service,
        provider: Provider,
        workspaceID: UUID,
        ports: [PortMapping]? = nil
    ) async {
        do {
            try await serviceRepo.update(service)
            try await providerRepo.update(provider)
            
            if let ports = ports {
                try await providerRepo.replacePortMappings(forProvider: provider.id, ports)
            } else if provider.type == .docker || provider.type == .podman, let yaml = provider.yamlConfig {
                let parsedPorts = parsePortsFromYAML(yaml)
                let updatedPorts = parsedPorts.map { PortMapping(id: UUID(), providerID: provider.id, localPort: $0.localPort, remotePort: $0.remotePort) }
                try await providerRepo.replacePortMappings(forProvider: provider.id, updatedPorts)
            }
            
            load(workspaceID: workspaceID)
        } catch {
            logger.error("Failed to update service config: \(error.localizedDescription)")
        }
    }
    
    func initiateNewProviderDraft(for serviceID: UUID, type: ProviderType) {
        self.newProviderDraft = Provider(
            id: UUID(),
            serviceID: serviceID,
            type: type,
            label: nil,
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
        self.selectedServiceID = serviceID
    }
    
    func saveNewProviderDraft(_ draft: Provider, workspaceID: UUID) {
        Task {
            do {
                let existing = try await providerRepo.fetch(id: draft.id)
                if existing != nil {
                    try await providerRepo.update(draft)
                } else {
                    try await providerRepo.insert(draft)
                }
                
                if draft.type == .docker || draft.type == .podman, let yaml = draft.yamlConfig {
                    let parsedPorts = parsePortsFromYAML(yaml)
                    let updatedPorts = parsedPorts.map { PortMapping(id: UUID(), providerID: draft.id, localPort: $0.localPort, remotePort: $0.remotePort) }
                    try await providerRepo.replacePortMappings(forProvider: draft.id, updatedPorts)
                }
                
                if var service = services.first(where: { $0.id == draft.serviceID }) {
                    service.activeProviderID = draft.id
                    try await serviceRepo.update(service)
                }
                
                self.newProviderDraft = nil
                load(workspaceID: workspaceID)
            } catch {
                logger.error("Failed to save new provider draft: \(error.localizedDescription)")
            }
        }
    }
    
    func discardNewProviderDraft() {
        self.newProviderDraft = nil
    }
    
    func deleteProvider(_ provider: Provider, workspaceID: UUID) {
        let siblings = providersList.filter { $0.serviceID == provider.serviceID }
        guard siblings.count > 1 else { return }
        
        Task {
            do {
                try await providerRepo.delete(id: provider.id)
                
                if activeProviderIDs[provider.serviceID] == provider.id,
                   let next = siblings.first(where: { $0.id != provider.id }),
                   var service = services.first(where: { $0.id == provider.serviceID }) {
                    service.activeProviderID = next.id
                    try await serviceRepo.update(service)
                }
                
                load(workspaceID: workspaceID)
            } catch {
                logger.error("Failed to delete provider: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Import / Export
    
    func exportWorkspace(workspaceID: UUID) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "kuma-services-export.json"
        
        guard panel.runModal() == .OK, let url = panel.url else { return }
        
        Task {
            do {
                let fetchedServices = try await serviceRepo.fetchAll(forWorkspace: workspaceID)
                var exportedServices: [WorkspaceExportPayload.ServiceExport] = []
                
                for service in fetchedServices {
                    let serviceProviders = providersList.filter { $0.serviceID == service.id }
                    var exportedProviders: [WorkspaceExportPayload.ProviderExport] = []
                    
                    for provider in serviceProviders {
                        let dbPorts = (try? await providerRepo.fetchPortMappings(forProvider: provider.id)) ?? []
                        let exportedPorts = dbPorts.map { WorkspaceExportPayload.PortMappingExport(localPort: $0.localPort, remotePort: $0.remotePort) }
                        
                        exportedProviders.append(
                            WorkspaceExportPayload.ProviderExport(
                                type: provider.type.rawValue,
                                label: provider.label,
                                kubeContext: provider.kubeContext,
                                kubeNamespace: provider.kubeNamespace,
                                targetName: provider.targetName,
                                yamlConfig: provider.yamlConfig,
                                initialScript: provider.initialScript,
                                runCommand: provider.runCommand,
                                workingDirectory: provider.workingDirectory,
                                sshHost: provider.sshHost,
                                sshUser: provider.sshUser,
                                sshPort: provider.sshPort,
                                sshKeyPath: provider.sshKeyPath,
                                sshPassword: provider.sshPassword,
                                ports: exportedPorts
                            )
                        )
                    }
                    
                    exportedServices.append(
                        WorkspaceExportPayload.ServiceExport(
                            name: service.name,
                            description: service.description,
                            isDisabled: service.isDisabled,
                            providers: exportedProviders
                        )
                    )
                }
                
                let payload = WorkspaceExportPayload(services: exportedServices)
                let encoder = JSONEncoder()
                encoder.outputFormatting = .prettyPrinted
                let data = try encoder.encode(payload)
                try data.write(to: url)
                
                logger.info("Successfully exported workspace to \(url.path)")
            } catch {
                logger.error("Failed to export workspace: \(error.localizedDescription)")
                showErrorAlert(message: "Failed to export workspace", informativeText: error.localizedDescription)
            }
        }
    }
    
    func importWorkspace(workspaceID: UUID) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        
        guard panel.runModal() == .OK, let url = panel.url else { return }
        
        Task {
            do {
                let data = try Data(contentsOf: url)
                let payload = try JSONDecoder().decode(WorkspaceExportPayload.self, from: data)
                
                for servicePayload in payload.services {
                    let serviceID = UUID()
                    let firstProviderID = UUID()
                    
                    let newService = Service(
                        id: serviceID,
                        name: servicePayload.name,
                        description: servicePayload.description,
                        activeProviderID: firstProviderID,
                        workspaceID: workspaceID,
                        isDisabled: servicePayload.isDisabled,
                        createdAt: Date(),
                        updatedAt: Date()
                    )
                    try await serviceRepo.insert(newService)
                    
                    var isFirst = true
                    for providerPayload in servicePayload.providers {
                        let providerID = isFirst ? firstProviderID : UUID()
                        isFirst = false
                        
                        let newProvider = Provider(
                            id: providerID,
                            serviceID: serviceID,
                            type: ProviderType(rawValue: providerPayload.type) ?? .shell,
                            label: providerPayload.label,
                            kubeConfigID: nil,
                            kubeContext: providerPayload.kubeContext,
                            kubeNamespace: providerPayload.kubeNamespace,
                            targetName: providerPayload.targetName,
                            yamlConfig: providerPayload.yamlConfig,
                            initialScript: providerPayload.initialScript,
                            runCommand: providerPayload.runCommand,
                            workingDirectory: providerPayload.workingDirectory,
                            sshHost: providerPayload.sshHost,
                            sshUser: providerPayload.sshUser,
                            sshPort: providerPayload.sshPort,
                            sshKeyPath: providerPayload.sshKeyPath,
                            sshPassword: providerPayload.sshPassword,
                            createdAt: Date(),
                            updatedAt: Date()
                        )
                        try await providerRepo.insert(newProvider)
                        
                        let mappings = providerPayload.ports.map { port in
                            PortMapping(
                                id: UUID(),
                                providerID: providerID,
                                localPort: port.localPort,
                                remotePort: port.remotePort
                            )
                        }
                        try await providerRepo.replacePortMappings(forProvider: providerID, mappings)
                    }
                }
                
                load(workspaceID: workspaceID)
                logger.info("Successfully imported workspace from \(url.path)")
            } catch {
                logger.error("Failed to import workspace: \(error.localizedDescription)")
                showErrorAlert(message: "Failed to import workspace", informativeText: error.localizedDescription)
            }
        }
    }
    
    private func showErrorAlert(message: String, informativeText: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = informativeText
        alert.alertStyle = .critical
        alert.runModal()
    }
    
    private func loadActiveServicePorts(serviceID: UUID) async {
        do {
            let providers = providersList.filter { $0.serviceID == serviceID }
            var ports: [UUID: [PortMapping]] = [:]
            for provider in providers {
                ports[provider.id] = try await providerRepo.fetchPortMappings(forProvider: provider.id)
            }
            self.activeServicePorts = ports
        } catch {
            logger.error("Failed to load active service ports: \(error.localizedDescription)")
        }
    }
}


enum ServiceImageResolver {
    static func resolve(for name: String, defaultFile: String) -> String {
        let lines = defaultFile.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("image:") {
                return trimmed.replacingOccurrences(of: "image:", with: "").trimmingCharacters(in: .whitespaces)
            }
        }
        return "\(name.lowercased()):latest"
    }
}
