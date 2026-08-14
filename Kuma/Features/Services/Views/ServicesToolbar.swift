import SwiftUI

extension ServicesDeckView {
    @ToolbarContentBuilder
    func toolbar() -> some ToolbarContent {
        ToolbarItem {
            Button {
                NotificationCenter.default.post(name: .kumaCreateServiceRequested, object: nil)
            } label: {
                Image(systemName: "plus")
            }
            .help("Add new service")
        }
        
        ToolbarItem {
            Picker("View Mode", selection: $viewModel.listViewMode) {
                Image(systemName: "square.grid.2x2").tag(DeckListViewMode.card)
                Image(systemName: "list.bullet").tag(DeckListViewMode.table)
            }
            .pickerStyle(.segmented)
            .help("Switch between card and table view")
        }
        
        ToolbarItem {
            Menu {
                Button {
                    viewModel.selectedStatuses.removeAll()
                    viewModel.recomputeFiltered()
                } label: {
                    HStack {
                        Text("All Status")
                        if viewModel.selectedStatuses.isEmpty {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.toggleStatusFilter("Running")
                } label: {
                    HStack {
                        Text("Running")
                        if viewModel.selectedStatuses.contains("Running") {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.toggleStatusFilter("Stopped")
                } label: {
                    HStack {
                        Text("Stopped")
                        if viewModel.selectedStatuses.contains("Stopped") {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.toggleStatusFilter("Disabled")
                } label: {
                    HStack {
                        Text("Disabled")
                        if viewModel.selectedStatuses.contains("Disabled") {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Divider()
                
                Button {
                    viewModel.selectedProviderTypes.removeAll()
                    viewModel.recomputeFiltered()
                } label: {
                    HStack {
                        Text("All Providers")
                        if viewModel.selectedProviderTypes.isEmpty {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.toggleProviderTypeFilter(.kubePortForward)
                } label: {
                    HStack {
                        Text("K8s")
                        if viewModel.selectedProviderTypes.contains(.kubePortForward) {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.toggleProviderTypeFilter(.docker)
                } label: {
                    HStack {
                        Text("Docker")
                        if viewModel.selectedProviderTypes.contains(.docker) {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.toggleProviderTypeFilter(.podman)
                } label: {
                    HStack {
                        Text("Podman")
                        if viewModel.selectedProviderTypes.contains(.podman) {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.toggleProviderTypeFilter(.shell)
                } label: {
                    HStack {
                        Text("Shell")
                        if viewModel.selectedProviderTypes.contains(.shell) {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            } label: {
                Image(systemName: "line.3.horizontal.decrease")
            }
            .menuIndicator(.hidden)
            .help("Filter services")
        }
        
        ToolbarItem {
            Menu {
                Button {
                    viewModel.sortBy = "Name"
                    viewModel.recomputeFiltered()
                } label: {
                    HStack {
                        Text("Name")
                        if viewModel.sortBy == "Name" {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.sortBy = "Status"
                    viewModel.recomputeFiltered()
                } label: {
                    HStack {
                        Text("Status")
                        if viewModel.sortBy == "Status" {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Button {
                    viewModel.sortBy = "Created"
                    viewModel.recomputeFiltered()
                } label: {
                    HStack {
                        Text("Created")
                        if viewModel.sortBy == "Created" {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
            }
            .menuIndicator(.hidden)
            .help("Sort services")
        }
        
        ToolbarItem {
            Menu {
                Button {
                    NotificationCenter.default.post(name: .kumaCreateServiceRequested, object: nil)
                } label: {
                    Label("Add New Service", systemImage: "plus")
                }
                
                Button {
                    viewModel.startAllEnabled()
                } label: {
                    Label("Start All", systemImage: "play.fill")
                }
                
                Button {
                    Task {
                        if let store = AppStore.shared?.serviceStore {
                            await store.stopAll()
                        }
                        viewModel.recomputeFiltered()
                    }
                } label: {
                    Label("Stop All", systemImage: "stop.fill")
                }
                .disabled(!(AppStore.shared?.serviceStore.hasRunningServices ?? false))
                
                Divider()
                
                Button {
                    viewModel.importWorkspace(workspaceID: workspaceID)
                } label: {
                    Label("Import", systemImage: "square.and.arrow.down")
                }
                
                Button {
                    viewModel.exportWorkspace(workspaceID: workspaceID)
                } label: {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuIndicator(.hidden)
            .help("More actions")
        }
        
        ToolbarItem {
            Button {
                viewModel.isInspectorPresented.toggle()
            } label: {
                Image(systemName: "sidebar.trailing")
            }
            .help(viewModel.isInspectorPresented ? "Hide detail panel" : "Show detail panel")
        }
    }
}
