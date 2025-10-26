//
//  AuthStore.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation
import SwiftUI


@MainActor
final class AuthStore: ObservableObject {
    // MARK: - Public State
    /// Determine whether you are logged in based on token / currentUser
    @Published var isAuthenticated: Bool = false

    /// Currently logged in user, use own User model
    @Published var currentUser: User?

    // MARK: - Tokens（仅在内存中使用）
    private(set) var idToken: String?
    private(set) var accessToken: String?
    private(set) var refreshToken: String?
    
    // MARK: - Init
    init() {
        loadFromKeychainIfPossible()
    }
    
    // MARK: - Error
    enum AuthError: LocalizedError {
        case message(String)
        var errorDescription: String? {
            switch self {
            case .message(let m):
                return m
            }
        }
    }

    // MARK: - Cognito Token entrance
    /// Hosted UI login is successful and you get the token from /oauth2/token
    func handleTokens(idToken: String, accessToken: String, refreshToken: String?) {
        self.idToken = idToken
        self.accessToken = accessToken
        self.refreshToken = refreshToken

        // Parse User from idToken
        if let user = User.from(idToken: idToken) {
            self.currentUser = user
        } else {
            // When parsing fails, throw an error or give a default user
            self.currentUser = nil
        }

        // Save to Keychain（token + user）
        KeychainHelper.save(
            service: KeychainKeys.service,
            account: KeychainKeys.idTokenAccount,
            data: Data(idToken.utf8)
        )

        KeychainHelper.save(
            service: KeychainKeys.service,
            account: KeychainKeys.accessTokenAccount,
            data: Data(accessToken.utf8)
        )

        if let refreshToken {
            KeychainHelper.save(
                service: KeychainKeys.service,
                account: KeychainKeys.refreshTokenAccount,
                data: Data(refreshToken.utf8)
            )
        }

        if let user = currentUser,
           let userData = try? JSONEncoder().encode(user) {
            KeychainHelper.save(
                service: KeychainKeys.service,
                account: KeychainKeys.userAccount,
                data: userData
            )
        }

        // Update login status
        self.isAuthenticated = (self.currentUser != nil)
    }

    // MARK: - Restore Session from Keychain
    private func loadFromKeychainIfPossible() {
        // Read token
        guard
            let idData = KeychainHelper.read(
                service: KeychainKeys.service,
                account: KeychainKeys.idTokenAccount
            ),
            let accessData = KeychainHelper.read(
                service: KeychainKeys.service,
                account: KeychainKeys.accessTokenAccount
            )
        else {
            self.isAuthenticated = false
            self.currentUser = nil
            return
        }

        self.idToken = String(data: idData, encoding: .utf8)
        self.accessToken = String(data: accessData, encoding: .utf8)

        if let refreshData = KeychainHelper.read(
            service: KeychainKeys.service,
            account: KeychainKeys.refreshTokenAccount
        ) {
            self.refreshToken = String(data: refreshData, encoding: .utf8)
        }

        // Read User
        if let userData = KeychainHelper.read(
            service: KeychainKeys.service,
            account: KeychainKeys.userAccount
        ),
           let user = try? JSONDecoder().decode(User.self, from: userData) {
            self.currentUser = user
        }

        // Set login status
        self.isAuthenticated = (self.accessToken != nil && self.currentUser != nil)
    }

    // MARK: - Sign Out
    func signOut() {

        // clean Keychain
        KeychainHelper.delete(
            service: KeychainKeys.service,
            account: KeychainKeys.idTokenAccount
        )
        KeychainHelper.delete(
            service: KeychainKeys.service,
            account: KeychainKeys.accessTokenAccount
        )
        KeychainHelper.delete(
            service: KeychainKeys.service,
            account: KeychainKeys.refreshTokenAccount
        )
        KeychainHelper.delete(
            service: KeychainKeys.service,
            account: KeychainKeys.userAccount
        )

        // Clear memory
        self.idToken = nil
        self.accessToken = nil
        self.refreshToken = nil
        self.currentUser = nil
        self.isAuthenticated = false
    }

    // MARK: - Get Authorization header
    /// Use this header when requesting the ASP.NET Core API
    var authorizationHeader: [String: String]? {
        guard let accessToken else { return nil }
        return ["Authorization": "Bearer \(accessToken)"]
    }
}

 
