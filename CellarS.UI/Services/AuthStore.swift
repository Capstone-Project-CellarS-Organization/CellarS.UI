//
//  AuthStore.swift
//  CellarS.UI
//

import Foundation
import SwiftUI

@MainActor
final class AuthStore: ObservableObject {

    // MARK: - Public State

    /// 是否已登录
    @Published var isAuthenticated: Bool = false

    /// 当前登录用户
    @Published var currentUser: User?

    // MARK: - Cognito Client
    private let cognitoClient: CognitoClient

    // MARK: - Tokens in Memory
    private(set) var idToken: String?
    private(set) var accessToken: String?
    private(set) var refreshToken: String?

    // MARK: - Init
    init(cognitoClient: CognitoClient = .shared) {
        self.cognitoClient = cognitoClient
        loadFromKeychainIfPossible()
    }

    // MARK: - Sign Up
    func signUp(
        name: String,
        email: String,
        password: String,
        role: UserRole
    ) async throws {

        let attributes: [String: String] = [
            "email": email,
            "name": name,
            "custom:role": role.rawValue
        ]

        // 调 CognitoClient（未来可实现真实注册）
        try await cognitoClient.signUp(
            username: email,
            password: password,
            userAttributes: attributes
        )
    }

    // MARK: - Login (Temporary placeholder)
    func login(email: String, password: String) async throws {

        // ================================
        // ⚠️ 占位登录逻辑（先让 UI 可以跑起来）
        // ================================
        let fakeUser = User(
            id: UUID().uuidString,
            name: email,
            email: email,
            role: .reader        // 默认 reader
        )

        self.currentUser = fakeUser
        self.isAuthenticated = true
    }

    // MARK: - Handle Tokens (For real Cognito flow)
    func handleTokens(
        idToken: String,
        accessToken: String,
        refreshToken: String?
    ) {

        self.idToken = idToken
        self.accessToken = accessToken
        self.refreshToken = refreshToken

        // 使用 JWTHelper 解析用户
        if let user = JWTHelper.userFromIdToken(idToken) {
            self.currentUser = user
        } else {
            self.currentUser = nil
        }

        // 保存 token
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

        // 保存用户
        if let user = currentUser,
           let userData = try? JSONEncoder().encode(user) {
            KeychainHelper.save(
                service: KeychainKeys.service,
                account: KeychainKeys.userAccount,
                data: userData
            )
        }

        self.isAuthenticated = (self.currentUser != nil)
    }

    // MARK: - Load Keychain Session
    private func loadFromKeychainIfPossible() {

        // 读取 token
        guard
            let idData = KeychainHelper.read(
                service: KeychainKeys.service,
                account: KeychainKeys.idTokenAccount),
            let accessData = KeychainHelper.read(
                service: KeychainKeys.service,
                account: KeychainKeys.accessTokenAccount)
        else {
            self.isAuthenticated = false
            self.currentUser = nil
            return
        }

        self.idToken = String(data: idData, encoding: .utf8)
        self.accessToken = String(data: accessData, encoding: .utf8)

        if let refreshData = KeychainHelper.read(
            service: KeychainKeys.service,
            account: KeychainKeys.refreshTokenAccount) {
            self.refreshToken = String(data: refreshData, encoding: .utf8)
        }

        // 读取用户
        if let userData = KeychainHelper.read(
            service: KeychainKeys.service,
            account: KeychainKeys.userAccount),
           let user = try? JSONDecoder().decode(User.self, from: userData) {
            self.currentUser = user
        }

        self.isAuthenticated = (self.accessToken != nil && self.currentUser != nil)
    }

    // MARK: - Sign Out
    func signOut() {

        KeychainHelper.delete(service: KeychainKeys.service, account: KeychainKeys.idTokenAccount)
        KeychainHelper.delete(service: KeychainKeys.service, account: KeychainKeys.accessTokenAccount)
        KeychainHelper.delete(service: KeychainKeys.service, account: KeychainKeys.refreshTokenAccount)
        KeychainHelper.delete(service: KeychainKeys.service, account: KeychainKeys.userAccount)

        self.idToken = nil
        self.accessToken = nil
        self.refreshToken = nil
        self.currentUser = nil
        self.isAuthenticated = false
    }

    // MARK: - Header for API
    var authorizationHeader: [String: String]? {
        guard let accessToken else { return nil }
        return ["Authorization": "Bearer \(accessToken)"]
    }
}
