//
//  KeychainHelper.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-14.
//

import Foundation

import Security

enum KeychainHelper {

    static func save(service: String, account: String, data: Data) {
        let query: [String: Any] = [
            kSecClass as String       : kSecClassGenericPassword,
            kSecAttrService as String : service,
            kSecAttrAccount as String : account,
            kSecValueData as String   : data
        ]

        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    static func read(service: String, account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String       : kSecClassGenericPassword,
            kSecAttrService as String : service,
            kSecAttrAccount as String : account,
            kSecReturnData as String  : kCFBooleanTrue as Any,
            kSecMatchLimit as String  : kSecMatchLimitOne
        ]

        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data else { return nil }
        return data

    }

    static func delete(service: String, account: String) {
        let query: [String: Any] = [
            kSecClass as String       : kSecClassGenericPassword,
            kSecAttrService as String : service,
            kSecAttrAccount as String : account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

  //commit

enum KeychainKeys {

    static let service = "CellarSAuth"

    static let idTokenAccount = "idToken"

    static let accessTokenAccount = "accessToken"

    static let refreshTokenAccount = "refreshToken"

    static let userAccount = "currentUser"

}
