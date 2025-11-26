//
//  CognitoClinet.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-19.
//

import Foundation


final class CognitoClient {

    static let shared = CognitoClient()

    private init() {}

    func signUp(
        username: String,
        password: String,
        userAttributes: [String: String]
    ) async throws {
        print("[CognitoClient] signUp called with username=\(username), attributes=\(userAttributes)")
    }
}
