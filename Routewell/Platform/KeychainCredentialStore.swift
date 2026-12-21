import Foundation
import RoutewellKit
import Security

actor KeychainCredentialStore: CredentialStore {
    private let namespace: String
    /// True once a data-protection query came back errSecMissingEntitlement.
    /// Ad-hoc signed builds carry no keychain access group, so the
    /// data-protection keychain is unavailable; the login keychain works.
    private var useLegacyKeychain = false

    init(namespace: String = "com.simonsolts.Routewell") { self.namespace = namespace }

    func read(_ reference: CredentialReference) throws -> Data {
        var dataProtection = !useLegacyKeychain
        while true {
            var query = query(reference, dataProtection: dataProtection)
            query[kSecReturnData] = true
            query[kSecMatchLimit] = kSecMatchLimitOne
            var result: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &result)
            if status == errSecMissingEntitlement, dataProtection {
                useLegacyKeychain = true
                dataProtection = false
                continue
            }
            guard status == errSecSuccess else { throw error(for: status) }
            guard let data = result as? Data else { throw CredentialError.unexpected }
            return data
        }
    }

    func save(_ secret: Data, for reference: CredentialReference) throws {
        var dataProtection = !useLegacyKeychain
        while true {
            let query = query(reference, dataProtection: dataProtection)
            let updateStatus = SecItemUpdate(query as CFDictionary, [kSecValueData: secret] as CFDictionary)
            var status = updateStatus
            if updateStatus == errSecItemNotFound {
                var item = query
                item[kSecValueData] = secret
                item[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
                status = SecItemAdd(item as CFDictionary, nil)
            }
            if dataProtection, updateStatus == errSecMissingEntitlement || status == errSecMissingEntitlement {
                useLegacyKeychain = true
                dataProtection = false
                continue
            }
            guard status == errSecSuccess else { throw error(for: status) }
            return
        }
    }

    func delete(_ reference: CredentialReference) throws {
        var dataProtection = !useLegacyKeychain
        while true {
            let status = SecItemDelete(query(reference, dataProtection: dataProtection) as CFDictionary)
            if status == errSecMissingEntitlement, dataProtection {
                useLegacyKeychain = true
                dataProtection = false
                continue
            }
            guard status == errSecSuccess || status == errSecItemNotFound else { throw error(for: status) }
            return
        }
    }

    private func base(_ profileID: UUID) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: "\(namespace).credentials.\(profileID.uuidString)",
        ]
    }

    private func query(_ reference: CredentialReference, dataProtection: Bool) -> [CFString: Any] {
        var result = base(reference.profileID)
        if dataProtection { result[kSecUseDataProtectionKeychain] = true }
        // Base64 keeps endpoint delimiters unambiguous; no secret is in the key.
        result[kSecAttrAccount] = "\(reference.kind.rawValue):\(Data(reference.endpoint.utf8).base64EncodedString())"
        return result
    }

    private func error(for status: OSStatus) -> CredentialError {
        switch status {
        case errSecItemNotFound: .missing
        case errSecInteractionNotAllowed: .locked
        case errSecNotAvailable: .unavailable
        case errSecAuthFailed, errSecUserCanceled, errSecMissingEntitlement: .accessDenied
        default: .unexpected
        }
    }
}
