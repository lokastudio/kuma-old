import Foundation
import CryptoKit
import Security
import AppKit

final class SecretBox: Sendable {
    nonisolated static let shared = SecretBox()
    
    private let lock = NSLock()
    private nonisolated(unsafe) var cachedKey: SymmetricKey? = nil
    private nonisolated(unsafe) var hasUserDeniedKeychainAccess: Bool = false
    private nonisolated(unsafe) var fallbackInMemoryKey: SymmetricKey? = nil
    
    private let serviceName = "com.kuma.app.secrets"
    private let accountName = "master_encryption_key"
    
    private init() {}
    
    private nonisolated var isUnitTestMode: Bool {
        NSClassFromString("XCTestCase") != nil
    }
    
    /// Retrieve master symmetric key from in-memory cache or Keychain.
    nonisolated func getMasterKey() -> SymmetricKey? {
        lock.lock()
        defer { lock.unlock() }
        
        if let key = cachedKey {
            return key
        }
        
        if let existingKeyData = readMasterKeyFromKeychain() {
            let key = SymmetricKey(data: existingKeyData)
            self.cachedKey = key
            return key
        }
        
        // Generate a new 256-bit AES key if Keychain access is not denied
        guard !hasUserDeniedKeychainAccess else {
            return getFallbackKey()
        }
        
        let newKey = SymmetricKey(size: .bits256)
        let keyData = newKey.withUnsafeBytes { Data($0) }
        saveMasterKeyToKeychain(data: keyData)
        
        if !hasUserDeniedKeychainAccess {
            self.cachedKey = newKey
            return newKey
        }
        
        return getFallbackKey()
    }
    
    private nonisolated func getFallbackKey() -> SymmetricKey {
        if let key = fallbackInMemoryKey {
            return key
        }
        let key = SymmetricKey(size: .bits256)
        fallbackInMemoryKey = key
        return key
    }
    
    /// Encrypt plaintext string into AES-256-GCM ciphertext data
    nonisolated func encrypt(_ string: String?) -> Data? {
        guard let string, let data = string.data(using: .utf8) else {
            return nil
        }
        do {
            guard let key = getMasterKey() else { return nil }
            let sealedBox = try AES.GCM.seal(data, using: key)
            return sealedBox.combined
        } catch {
            print("[SecretBox] Encryption error: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Decrypt AES-256-GCM ciphertext data back into plaintext string
    nonisolated func decrypt(_ data: Data?) -> String? {
        guard let data, !data.isEmpty else {
            return nil
        }
        do {
            guard let key = getMasterKey() else { return nil }
            let sealedBox = try AES.GCM.SealedBox(combined: data)
            let decryptedData = try AES.GCM.open(sealedBox, using: key)
            return String(data: decryptedData, encoding: .utf8)
        } catch {
            print("[SecretBox] Decryption error: \(error.localizedDescription)")
            return nil
        }
    }
    
    @MainActor
    func showKeychainDeniedAlertIfNeeded() {
        guard hasUserDeniedKeychainAccess && !isUnitTestMode else { return }
        
        let alert = NSAlert()
        alert.messageText = "🔒 Keychain Access Denied"
        alert.informativeText = "Kuma needs access to the macOS Keychain to store and decrypt your saved SSH passwords and KubeConfigs.\n\nPlease restart Kuma and click 'Allow' or 'Always Allow' when prompted by macOS."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
    
    private nonisolated func readMasterKeyFromKeychain() -> Data? {
        if isUnitTestMode { return nil }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)
        if status == errSecSuccess, let data = dataTypeRef as? Data {
            return data
        } else if status == errSecAuthFailed || status == errSecUserCanceled || status == -128 || status == -25293 || status == -25308 {
            hasUserDeniedKeychainAccess = true
        }
        return nil
    }
    
    private nonisolated func saveMasterKeyToKeychain(data: Data) {
        if isUnitTestMode {
            hasUserDeniedKeychainAccess = true
            return
        }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
            kSecValueData as String: data
        ]
        
        // Delete pre-existing item first to prevent duplicate item status and extra prompts
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName
        ]
        SecItemDelete(deleteQuery as CFDictionary)
        
        let status = SecItemAdd(query as CFDictionary, nil)
        if status == errSecAuthFailed || status == errSecUserCanceled || status == -128 || status == -25293 || status == -25308 {
            hasUserDeniedKeychainAccess = true
        }
    }
}
