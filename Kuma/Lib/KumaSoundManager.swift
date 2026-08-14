import Foundation
import AVFoundation
import AppKit

/// Singleton manager for playing app sound effects safely without deallocation issues.
final class KumaSoundManager: NSObject, AVAudioPlayerDelegate {
    static let shared = KumaSoundManager()
    
    private var audioPlayer: AVAudioPlayer?
    
    private override init() {
        super.init()
        syncCustomNotificationSoundToUserLibrary()
    }
    
    /// Ensures the custom notification sound is installed in ~/Library/Sounds/
    /// so macOS notification daemon (usernoted) can access and play it for native notifications.
    func syncCustomNotificationSoundToUserLibrary() {
        guard let bundleSoundURL = Bundle.main.url(forResource: "kuma-alert", withExtension: "caf") else {
            return
        }
        
        let fileManager = FileManager.default
        let homeDirectory = fileManager.homeDirectoryForCurrentUser
        let userSoundsDirectory = homeDirectory.appendingPathComponent("Library/Sounds", isDirectory: true)
        let destinationURL = userSoundsDirectory.appendingPathComponent("kuma-alert.caf")
        
        do {
            if !fileManager.fileExists(atPath: userSoundsDirectory.path) {
                try fileManager.createDirectory(at: userSoundsDirectory, withIntermediateDirectories: true)
            }
            
            if fileManager.fileExists(atPath: destinationURL.path) {
                return // Sound is already installed, skip redundant disk I/O on startup
            }
            
            try fileManager.copyItem(at: bundleSoundURL, to: destinationURL)
        } catch {
            print("[KumaSoundManager] Could not sync sound to ~/Library/Sounds: \(error)")
        }
    }
    
    /// Plays the custom notification sound (`kuma-alert.caf`).
    func playNotificationSound() {
        guard let soundURL = Bundle.main.url(forResource: "kuma-alert", withExtension: "caf") else {
            // Fallback to NSSound if file not in bundle yet
            NSSound(named: "Funk")?.play()
            return
        }
        
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: soundURL)
            audioPlayer?.volume = 0.45 // Standardized preview volume (~45%) for comfortable listening
            audioPlayer?.delegate = self
            audioPlayer?.prepareToPlay()
            audioPlayer?.play()
        } catch {
            print("[KumaSoundManager] Failed to play notification sound: \(error)")
            // Fallback
            NSSound(named: "Funk")?.play()
        }
    }
    
    // MARK: - AVAudioPlayerDelegate
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        // Clear player reference after playing finishes to conserve memory
        if player == audioPlayer {
            audioPlayer = nil
        }
    }
}
