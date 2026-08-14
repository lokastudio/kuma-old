import SwiftUI
import AppKit

// MARK: - Layout Constants
enum FormSheetLayout {
    static let minWidth: CGFloat = 500
    static let minHeight: CGFloat = 640
    static let maxHeight: CGFloat = 780
}

// MARK: - KumaFormSection
enum KumaFormSectionStyle {
    case standard
    case danger
}

struct KumaFormSection<Content: View>: View {
    let icon: String?
    let title: String?
    let style: KumaFormSectionStyle
    @ViewBuilder let content: Content
    
    init(
        icon: String? = nil,
        title: String? = nil,
        subtitle: String? = nil,
        style: KumaFormSectionStyle = .standard,
        @ViewBuilder content: () -> Content
    ) {
        self.icon = icon
        self.title = title
        self.style = style
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.sm) {
            if icon != nil || !(title?.isEmpty ?? true) {
                HStack(spacing: KumaSpacing.xs) {
                    if let icon {
                        Image(systemName: icon)
                            .font(KumaFont.caption)
                            .foregroundStyle(style == .danger ? Color.red.opacity(0.8) : .secondary)
                    }
                    if let title, !title.isEmpty {
                        Text(title)
                            .font(KumaFont.heading)
                            .foregroundStyle(style == .danger ? Color.red.opacity(0.8) : .primary)
                    }
                }
            }
            
            VStack(alignment: .leading, spacing: KumaSpacing.md) {
                content
            }
            .padding(KumaSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Group {
                            if style == .danger {
                                RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                                    .fill(Color.red.opacity(0.02))
                            }
                        }
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: KumaRadius.md, style: .continuous)
                    .stroke(
                        style == .danger ? Color.red.opacity(0.2) : Color(NSColor.separatorColor).opacity(0.1),
                        lineWidth: 0.5
                    )
            )
        }
    }
}

// MARK: - KumaTextField
struct KumaTextField: View {
    let label: String
    @Binding var value: String
    var placeholder: String = ""
    var error: String? = nil
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.xs) {
            Text(label)
                .font(KumaFont.caption)
                .foregroundStyle(.secondary)
            
            TextField(placeholder, text: $value)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .padding(KumaSpacing.sm)
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: KumaRadius.sm))
                .overlay(
                    RoundedRectangle(cornerRadius: KumaRadius.sm, style: .continuous)
                        .stroke(
                            isFocused ? Color.kumaAccent : Color(NSColor.separatorColor).opacity(0.1),
                            lineWidth: isFocused ? 1.5 : 0.5
                        )
                )
            
            if let error, !error.isEmpty {
                Text(error)
                    .font(KumaFont.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}

// MARK: - KumaTextAreaField
struct KumaTextAreaField: View {
    let label: String
    @Binding var value: String
    var placeholder: String = ""
    var error: String? = nil
    var height: CGFloat = 80
    var isMonospaced: Bool = false
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.xs) {
            if !label.isEmpty {
                Text(label)
                    .font(KumaFont.caption)
                    .foregroundStyle(.secondary)
            }
            
            TextEditor(text: $value)
                .font(isMonospaced ? .system(.body, design: .monospaced) : .body)
                .focused($isFocused)
                .padding(KumaSpacing.xs)
                .frame(height: height)
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: KumaRadius.sm))
                .overlay(
                    RoundedRectangle(cornerRadius: KumaRadius.sm, style: .continuous)
                        .stroke(
                            isFocused ? Color.kumaAccent : Color(NSColor.separatorColor).opacity(0.1),
                            lineWidth: isFocused ? 1.5 : 0.5
                        )
                )
            
            if let error, !error.isEmpty {
                Text(error)
                    .font(KumaFont.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}

// MARK: - KumaCollapsibleScriptField
struct KumaCollapsibleScriptField: View {
    var label: String
    @Binding var value: String
    var placeholder: String = ""
    var error: String? = nil
    var height: CGFloat = 120
    var isSingleLine: Bool = false
    var iconName: String = "doc.text.fill"
    
    @State private var isExpanded: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.xs) {
            HStack {
                if !label.isEmpty {
                    Text(label)
                        .font(KumaFont.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                if isExpanded {
                    Button(action: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                            isExpanded = false
                        }
                    }) {
                        Text("Hide")
                            .font(KumaFont.caption)
                            .foregroundStyle(Color.kumaAccent)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            ZStack(alignment: .center) {
                if isSingleLine {
                    KumaTextField(label: "", value: $value, placeholder: placeholder, error: error)
                        .blur(radius: isExpanded ? 0 : 4)
                        .opacity(isExpanded ? 1.0 : 0.7)
                        .disabled(!isExpanded)
                } else {
                    KumaTextAreaField(
                        label: "",
                        value: $value,
                        placeholder: placeholder,
                        error: error,
                        height: isExpanded ? height : 60,
                        isMonospaced: true
                    )
                    .blur(radius: isExpanded ? 0 : 5)
                    .opacity(isExpanded ? 1.0 : 0.7)
                    .disabled(!isExpanded)
                }
                
                if !isExpanded {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                isExpanded = true
                            }
                        }
                    
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                            isExpanded = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: value.isEmpty ? "plus.circle.fill" : "eye.fill")
                            Text(value.isEmpty ? "Configure Script" : "Reveal Script")
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.regularMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color(NSColor.separatorColor).opacity(0.2), lineWidth: 0.5))
                        .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - KumaSecureField
struct KumaSecureField: View {
    let label: String
    @Binding var value: String
    var placeholder: String = ""
    var error: String? = nil
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.xs) {
            Text(label)
                .font(KumaFont.caption)
                .foregroundStyle(.secondary)
            
            SecureField(placeholder, text: $value)
                .focused($isFocused)
                .padding(KumaSpacing.sm)
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: KumaRadius.sm))
                .overlay(
                    RoundedRectangle(cornerRadius: KumaRadius.sm, style: .continuous)
                        .stroke(
                            isFocused ? Color.kumaAccent : Color(NSColor.separatorColor).opacity(0.1),
                            lineWidth: isFocused ? 1.5 : 0.5
                        )
                )
            
            if let error, !error.isEmpty {
                Text(error)
                    .font(KumaFont.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}

// MARK: - KumaRowPickerField
struct KumaRowPickerField<Option: Hashable>: View {
    let label: String
    var description: String? = nil
    let options: [Option]
    @Binding var selection: Option
    let titleResolver: (Option) -> String
    
    var body: some View {
        HStack(alignment: .center, spacing: KumaSpacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(KumaFont.body)
                    .foregroundStyle(.primary)
                if let description {
                    Text(description)
                        .font(KumaFont.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            Picker("", selection: $selection) {
                ForEach(options, id: \.self) { opt in
                    Text(titleResolver(opt)).tag(opt)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
        }
    }
}

// MARK: - KumaPickerField
struct KumaPickerField<Option: Hashable>: View {
    let label: String
    @Binding var selection: Option
    let options: [Option]
    let titleResolver: (Option) -> String
    var error: String? = nil
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.xs) {
            Text(label)
                .font(KumaFont.caption)
                .foregroundStyle(.secondary)
            
            Picker("", selection: $selection) {
                ForEach(options, id: \.self) { opt in
                    Text(titleResolver(opt)).tag(opt)
                }
            }
            .pickerStyle(.menu)
            .focused($isFocused)
            .labelsHidden()
            
            if let error, !error.isEmpty {
                Text(error)
                    .font(KumaFont.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}

// MARK: - KumaToggleField
struct KumaToggleField: View {
    let label: String
    @Binding var value: Bool
    var description: String? = nil
    
    var body: some View {
        HStack(alignment: .top, spacing: KumaSpacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(KumaFont.body)
                    .foregroundStyle(.primary)
                if let description {
                    Text(description)
                        .font(KumaFont.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            Toggle("", isOn: $value)
                .toggleStyle(.switch)
                .controlSize(.small)
                .labelsHidden()
        }
    }
}

// MARK: - KumaFilePickerField
struct KumaFilePickerField: View {
    let label: String
    @Binding var path: String
    var placeholder: String = ""
    var chooseFiles: Bool = true
    var chooseDirectories: Bool = false
    var error: String? = nil
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.xs) {
            Text(label)
                .font(KumaFont.caption)
                .foregroundStyle(.secondary)
            
            HStack(spacing: KumaSpacing.sm) {
                TextField(placeholder, text: $path)
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .padding(KumaSpacing.sm)
                    .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: KumaRadius.sm))
                    .overlay(
                        RoundedRectangle(cornerRadius: KumaRadius.sm, style: .continuous)
                            .stroke(
                                isFocused ? Color.kumaAccent : Color(NSColor.separatorColor).opacity(0.1),
                                lineWidth: isFocused ? 1.5 : 0.5
                            )
                    )
                
                Button("Browse…") {
                    let panel = NSOpenPanel()
                    panel.allowsMultipleSelection = false
                    panel.canChooseFiles = chooseFiles
                    panel.canChooseDirectories = chooseDirectories
                    if panel.runModal() == .OK {
                        if let selectedURL = panel.url {
                            path = selectedURL.path
                        }
                    }
                }
                .buttonStyle(.bordered)
            }
            
            if let error, !error.isEmpty {
                Text(error)
                    .font(KumaFont.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}

// MARK: - KumaPortMappingEditor
struct KumaPortMappingItem: Identifiable, Equatable {
    let id: UUID
    var local: String
    var remote: String
    
    init(id: UUID = UUID(), local: String = "", remote: String = "") {
        self.id = id
        self.local = local
        self.remote = remote
    }
    
    var isValid: Bool {
        guard let localVal = Int(local), let remoteVal = Int(remote) else { return false }
        return localVal > 0 && localVal <= 65535 && remoteVal > 0 && remoteVal <= 65535
    }
}

struct KumaPortMappingRow: View {
    @Binding var item: KumaPortMappingItem
    let onDelete: () -> Void
    
    @FocusState private var isLocalFocused: Bool
    @FocusState private var isRemoteFocused: Bool
    
    var body: some View {
        HStack(spacing: KumaSpacing.sm) {
            TextField("Local", text: $item.local)
                .textFieldStyle(.plain)
                .focused($isLocalFocused)
                .multilineTextAlignment(.center)
                .frame(minWidth: 80)
                .padding(KumaSpacing.sm)
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: KumaRadius.sm))
                .overlay(
                    RoundedRectangle(cornerRadius: KumaRadius.sm, style: .continuous)
                        .stroke(
                            isLocalFocused ? Color.kumaAccent : Color(NSColor.separatorColor).opacity(0.1),
                            lineWidth: isLocalFocused ? 1.5 : 0.5
                        )
                )
                .accessibilityLabel("Local port")
                .accessibilityValue(item.local)
            
            Image(systemName: "arrow.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            
            TextField("Remote", text: $item.remote)
                .textFieldStyle(.plain)
                .focused($isRemoteFocused)
                .multilineTextAlignment(.center)
                .frame(minWidth: 80)
                .padding(KumaSpacing.sm)
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: KumaRadius.sm))
                .overlay(
                    RoundedRectangle(cornerRadius: KumaRadius.sm, style: .continuous)
                        .stroke(
                            isRemoteFocused ? Color.kumaAccent : Color(NSColor.separatorColor).opacity(0.1),
                            lineWidth: isRemoteFocused ? 1.5 : 0.5
                        )
                )
                .accessibilityLabel("Remote port")
                .accessibilityValue(item.remote)
            
            Button(action: onDelete) {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.red.opacity(0.8))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove port mapping \(item.local):\(item.remote)")
            .accessibilityHint("Deletes this port mapping entry")
            
            Spacer()
        }
    }
}

struct KumaPortMappingEditor: View {
    let label: String
    @Binding var items: [KumaPortMappingItem]
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.sm) {
            if !label.isEmpty {
                Text(label)
                    .font(KumaFont.caption)
                    .foregroundStyle(.secondary)
            }
            
            ForEach($items) { $item in
                KumaPortMappingRow(item: $item, onDelete: {
                    items.removeAll(where: { $0.id == item.id })
                })
            }
            
            Button(action: {
                items.append(KumaPortMappingItem())
            }) {
                HStack(spacing: KumaSpacing.xs) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Port Mapping")
                }
                .font(KumaFont.caption)
                .foregroundStyle(Color.kumaAccent)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
            .accessibilityLabel("Add Port Mapping")
            .accessibilityHint("Adds a new local to remote port mapping entry")
        }
    }
}

// MARK: - KumaKeyValueItem
struct KumaKeyValueItem: Identifiable, Equatable {
    let id: UUID
    var key: String
    var value: String
    
    init(id: UUID = UUID(), key: String = "", value: String = "") {
        self.id = id
        self.key = key
        self.value = value
    }
}

struct KumaKeyValueEditor: View {
    let label: String
    @Binding var items: [KumaKeyValueItem]
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.sm) {
            Text(label)
                .font(KumaFont.caption)
                .foregroundStyle(.secondary)
            
            ForEach($items) { $item in
                HStack(spacing: KumaSpacing.sm) {
                    TextField("KEY", text: $item.key)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 140)
                    
                    Text("=")
                        .foregroundStyle(.secondary)
                    
                    TextField("Value", text: $item.value)
                        .textFieldStyle(.roundedBorder)
                    
                    Button(action: {
                        items.removeAll(where: { $0.id == item.id })
                    }) {
                        Image(systemName: "minus.circle.fill")
                            .foregroundStyle(.red.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                }
            }
            
            Button(action: {
                items.append(KumaKeyValueItem())
            }) {
                HStack(spacing: KumaSpacing.xs) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Environment Variable")
                }
                .font(KumaFont.caption)
                .foregroundStyle(Color.kumaAccent)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - KumaListManager
struct KumaListManagerItem: Identifiable {
    let id: UUID
    let title: String
    let subtitle: String?
    let iconName: String?
}

struct KumaListManager: View {
    let label: String
    let items: [KumaListManagerItem]
    let onAdd: () -> Void
    let onEdit: (UUID) -> Void
    let onDelete: (UUID) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: KumaSpacing.sm) {
            HStack {
                Text(label)
                    .font(KumaFont.caption)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                }
                .buttonStyle(.plain)
            }
            
            if items.isEmpty {
                Text("No items configured.")
                    .font(KumaFont.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.vertical, KumaSpacing.sm)
            } else {
                VStack(spacing: 1) {
                    ForEach(items) { item in
                        HStack(spacing: KumaSpacing.sm) {
                            if let icon = item.iconName {
                                Image(systemName: icon)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 16)
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(KumaFont.body)
                                if let sub = item.subtitle {
                                    Text(sub)
                                        .font(KumaFont.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            
                            Spacer()
                            
                            HStack(spacing: KumaSpacing.md) {
                                Button(action: { onEdit(item.id) }) {
                                    Text("Edit")
                                        .font(KumaFont.caption)
                                        .foregroundStyle(Color.kumaAccent)
                                }
                                .buttonStyle(.plain)
                                
                                Button(action: { onDelete(item.id) }) {
                                    Text("Delete")
                                        .font(KumaFont.caption)
                                        .foregroundStyle(.red.opacity(0.8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, KumaSpacing.sm)
                        .padding(.horizontal, KumaSpacing.md)
                        .background(Color.black.opacity(0.02))
                        
                        if item.id != items.last?.id {
                            Divider()
                                .opacity(0.5)
                        }
                    }
                }
                .background(Color(.controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: KumaRadius.sm))
                .overlay(
                    RoundedRectangle(cornerRadius: KumaRadius.sm)
                        .stroke(Color(NSColor.separatorColor).opacity(0.1), lineWidth: 0.5)
                )
            }
        }
    }
}
