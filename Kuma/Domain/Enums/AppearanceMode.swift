import Foundation

public enum AppearanceMode: String, CaseIterable, Codable, Sendable {
    case system
    case light
    case dark

    public var label: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    public var icon: String {
        switch self {
        case .system: return "desktopcomputer"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
}

public enum DefaultShell: String, CaseIterable, Codable, Sendable {
    case zsh = "/bin/zsh"
    case bash = "/bin/bash"
    case fish = "/opt/homebrew/bin/fish"
    
    public var displayName: String {
        switch self {
        case .zsh: return "Zsh (/bin/zsh)"
        case .bash: return "Bash (/bin/bash)"
        case .fish: return "Fish (/opt/homebrew/bin/fish)"
        }
    }

    public var label: String {
        switch self {
        case .zsh: return "Zsh"
        case .bash: return "Bash"
        case .fish: return "Fish"
        }
    }
}
