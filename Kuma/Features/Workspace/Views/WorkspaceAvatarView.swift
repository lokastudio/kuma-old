import SwiftUI

struct WorkspaceAvatarView: View {
    let name: String
    let imagePath: String?
    let cacheTriggerDate: Date?
    let size: CGFloat
    
    private static let imageCache = NSCache<NSString, NSImage>()
    
    var body: some View {
        ZStack {
            if let imgPath = imagePath, let nsImg = loadImage(from: imgPath) {
                Image(nsImage: nsImg)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                // Generate a beautiful gradient based on workspace name
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(avatarGradient)
                
                Text(initials)
                    .font(.system(size: size * 0.4, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
    
    private func loadImage(from path: String) -> NSImage? {
        let triggerTime = cacheTriggerDate?.timeIntervalSince1970 ?? 0
        let cacheKey = "\(path)-\(triggerTime)" as NSString
        if let cached = Self.imageCache.object(forKey: cacheKey) {
            return cached
        }
        
        if let img = NSImage(contentsOfFile: path) {
            Self.imageCache.setObject(img, forKey: cacheKey)
            return img
        }
        
        return nil
    }
    
    private var initials: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "W" }
        let words = trimmed.split(separator: " ")
        if let first = words.first?.first {
            return String(first).uppercased()
        }
        return "W"
    }
    
    private var avatarGradient: LinearGradient {
        let hash = abs(name.djb2Hash)
        let gradients: [[Color]] = [
            [Color(red: 0.18, green: 0.48, blue: 0.96), Color(red: 0.35, green: 0.65, blue: 1.0)], // Blue
            [Color(red: 0.85, green: 0.18, blue: 0.85), Color(red: 0.95, green: 0.45, blue: 0.95)], // Pink/Purple
            [Color(red: 0.05, green: 0.75, blue: 0.45), Color(red: 0.25, green: 0.95, blue: 0.65)], // Green
            [Color(red: 0.95, green: 0.36, blue: 0.13), Color(red: 1.0, green: 0.6, blue: 0.3)],    // Orange
            [Color(red: 0.58, green: 0.18, blue: 0.95), Color(red: 0.78, green: 0.45, blue: 1.0)]   // Indigo
        ]
        let colors = gradients[hash % gradients.count]
        return LinearGradient(
            colors: colors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

extension WorkspaceAvatarView {
    init(workspace: Workspace, size: CGFloat) {
        self.init(
            name: workspace.name,
            imagePath: workspace.imagePath,
            cacheTriggerDate: workspace.updatedAt,
            size: size
        )
    }
}

private extension String {
    var djb2Hash: Int {
        return self.utf8.reduce(5381) { ($0 << 5) &+ $0 &+ Int($1) }
    }
}
