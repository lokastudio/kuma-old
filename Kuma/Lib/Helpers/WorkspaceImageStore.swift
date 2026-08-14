import Foundation
import ImageIO
import UniformTypeIdentifiers

final class WorkspaceImageStore: Sendable {
    static let shared = WorkspaceImageStore()
    
    private init() {}
    
    var baseDirectoryURL: URL {
        do {
            let appSupportURL = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let dir = appSupportURL.appendingPathComponent("Kuma/WorkspaceImages", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            return dir
        } catch {
            fatalError("Failed to get WorkspaceImages directory: \(error)")
        }
    }
    
    func storeImage(fromPath sourcePath: String, forWorkspaceID workspaceID: UUID) throws -> String {
        let sourceURL = URL(fileURLWithPath: sourcePath)
        
        let maxPixelSize = 256
        let imageSourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let imageSource = CGImageSourceCreateWithURL(sourceURL as CFURL, imageSourceOptions) else {
            throw NSError(
                domain: "WorkspaceImageStore",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Failed to read image source at \(sourcePath)"]
            )
        }
        
        let downsampleOptions = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ] as CFDictionary
        
        guard let downsampledCGImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, downsampleOptions) else {
            throw NSError(
                domain: "WorkspaceImageStore",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "Failed to downsample image"]
            )
        }
        
        let destinationFileName = "\(workspaceID.uuidString.lowercased()).png"
        let destinationURL = baseDirectoryURL.appendingPathComponent(destinationFileName)
        
        guard let destination = CGImageDestinationCreateWithURL(destinationURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw NSError(
                domain: "WorkspaceImageStore",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: "Failed to create image destination"]
            )
        }
        
        CGImageDestinationAddImage(destination, downsampledCGImage, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw NSError(
                domain: "WorkspaceImageStore",
                code: 4,
                userInfo: [NSLocalizedDescriptionKey: "Failed to save downsampled image to \(destinationURL.path)"]
            )
        }
        
        return destinationURL.path
    }
    
    func deleteImage(forWorkspaceID workspaceID: UUID) throws {
        let fileManager = FileManager.default
        let fileNamePrefix = workspaceID.uuidString.lowercased()
        let directoryContents = try fileManager.contentsOfDirectory(
            at: baseDirectoryURL,
            includingPropertiesForKeys: nil,
            options: []
        )
        for url in directoryContents {
            if url.deletingPathExtension().lastPathComponent.lowercased() == fileNamePrefix {
                try fileManager.removeItem(at: url)
            }
        }
    }
}
