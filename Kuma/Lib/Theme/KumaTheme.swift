import SwiftUI

public enum KumaSpacing {
    /// 4pt
    public static let xs: CGFloat = 4
    /// 8pt
    public static let sm: CGFloat = 8
    /// 12pt
    public static let md: CGFloat = 12
    /// 16pt
    public static let lg: CGFloat = 16
    /// 24pt
    public static let xl: CGFloat = 24
    /// 32pt
    public static let xxl: CGFloat = 32
}

public enum KumaRadius {
    /// 6pt
    public static let sm: CGFloat = 6
    /// 10pt
    public static let md: CGFloat = 10
    /// 14pt
    public static let lg: CGFloat = 14
    /// 20pt
    public static let xl: CGFloat = 20
}

public enum KumaFont {
    public static let title = Font.system(size: 18, weight: .bold, design: .default)
    public static let heading = Font.system(size: 14, weight: .semibold, design: .default)
    public static let body = Font.system(size: 13, weight: .regular, design: .default)
    public static let subheadline = Font.system(size: 11, weight: .medium, design: .default)
    public static let caption = Font.system(size: 10, weight: .regular, design: .default)
    public static let code = Font.system(size: 12, weight: .regular, design: .monospaced)
    public static let monospacedCode = Font.system(size: 12, weight: .regular, design: .monospaced)
}

public enum KumaTheme {
    public enum Form {
        public static let fieldHeight: CGFloat = 28
        public static let fieldCornerRadius: CGFloat = 6
        public static let fieldHorizontalPadding: CGFloat = 8
    }
    
    public enum Sidebar {
        // Dimensions
        public static let widthMin: CGFloat = 200
        public static let widthIdeal: CGFloat = 220
        public static let widthMax: CGFloat = 260
        
        // General Row Metrics
        public static let rowMinHeight: CGFloat = 20
        public static let rowVerticalPadding: CGFloat = 5
        public static let specialHeaderVerticalPadding: CGFloat = 6
        public static let rowHorizontalPadding: CGFloat = 8
        public static let rowCornerRadius: CGFloat = 8
        
        // Indentation & Spacing
        public static let indentWidth: CGFloat = 16
        public static let specialHeaderTopPadding: CGFloat = 12
        
        // Workspace Row Specifics
        public static let workspaceIconSize: CGFloat = 22
        public static let workspaceCornerRadius: CGFloat = 5
        
        // Action Button (within row)
        public static let actionButtonSize: CGFloat = 20
        
        // Footer Settings
        public static let footerHorizontalPadding: CGFloat = 16
        public static let footerVerticalPadding: CGFloat = 12
        public static let footerSpacing: CGFloat = 8
        public static let footerButtonSize: CGFloat = 24
        public static let footerButtonIconSize: CGFloat = 13
        public static let footerButtonCornerRadius: CGFloat = 6
        
        // Opacities for hover / selection
        public static let hoverBgOpacity: Double = 0.08
        public static let selectedBgOpacity: Double = 0.08
        public static let footerButtonHoverBgOpacity: Double = 0.12
        public static let dividerColor = Color.primary.opacity(0.06)
    }
    
    public enum ProviderTints {
        public static let kube = Color.blue
        public static let docker = Color.cyan
        public static let podman = Color.purple
        public static let shell = Color.orange
        public static let ssh = Color.indigo
    }
    
    public enum StatusColors {
        public static let running = Color.green
        public static let stopped = Color.secondary
        public static let starting = Color.orange
        public static let failed = Color.red
        public static let disabled = Color.secondary.opacity(0.5)
    }
}

extension Color {
    public static let kumaAccent = Color.accentColor
}
