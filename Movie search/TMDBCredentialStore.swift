//
//  TMDBCredentialStore.swift
//  Movie search
//
//  Created by Amrit Duwal on 2/12/26.
//

import Foundation
import Security

/// Stores TMDB credentials locally (Keychain). This avoids committing secrets and
/// works even when environment variables are not injected (e.g. launching from the Home Screen).
enum TMDBCredentialStore {
    private static let service = "com.amritduwal.Movie-search.tmdb"
    private static let bearerAccount = "TMDB_BEARER_TOKEN"
    private static let apiKeyAccount = "TMDB_API_KEY"

    static func loadBearerToken() -> String? { load(account: bearerAccount) }
    static func loadAPIKey() -> String? { load(account: apiKeyAccount) }

    static func saveBearerToken(_ token: String) throws { try save(token, account: bearerAccount) }
    static func saveAPIKey(_ key: String) throws { try save(key, account: apiKeyAccount) }

    static func clearBearerToken() { delete(account: bearerAccount) }
    static func clearAPIKey() { delete(account: apiKeyAccount) }

    private static func baseQuery(account: String) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
    }

    private static func load(account: String) -> String? {
        var query = baseQuery(account: account)
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func save(_ value: String, account: String) throws {
        let data = Data(value.utf8)
        let query = baseQuery(account: account)

        let update: [CFString: Any] = [kSecValueData: data]
        let status = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if status == errSecSuccess { return }

        var add = query
        add[kSecValueData] = data
        let addStatus = SecItemAdd(add as CFDictionary, nil)
        guard addStatus == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(addStatus))
        }
    }

    private static func delete(account: String) {
        let query = baseQuery(account: account)
        SecItemDelete(query as CFDictionary)
    }
}

