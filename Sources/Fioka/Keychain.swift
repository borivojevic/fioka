import Foundation
import Security

/// The Raindrop token lives in the Mac's keychain and nowhere else.
enum Keychain {
    private static let item: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.borimir.fioka",
        kSecAttrAccount as String: "raindrop-token",
    ]

    static var token: String? {
        var found: CFTypeRef?
        let query = item.merging([kSecReturnData as String: true]) { $1 }
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ token: String) -> Bool {
        remove()
        let new = item.merging([kSecValueData as String: Data(token.utf8)]) { $1 }
        return SecItemAdd(new as CFDictionary, nil) == errSecSuccess
    }

    static func remove() {
        SecItemDelete(item as CFDictionary)
    }
}
