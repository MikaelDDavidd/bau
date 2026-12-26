import Foundation
import Security

/// A chave da galeria fica no Keychain do Mac, nunca em arquivo.
enum KeyStore {
    private static let query: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword, kSecAttrService: Place.keychain, kSecAttrAccount: "galeria"
    ]

    static func read() -> String? {
        #if DEBUG
        if let key = ProcessInfo.processInfo.environment["BAU_TESTE_CHAVE"] { return key }
        #endif
        var item: CFTypeRef?
        let search = query.merging([kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ key: String) -> Bool {
        delete()
        let new = query.merging([kSecValueData: Data(key.utf8), kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlock]) { $1 }
        return SecItemAdd(new as CFDictionary, nil) == errSecSuccess
    }

    static func delete() { SecItemDelete(query as CFDictionary) }
}
