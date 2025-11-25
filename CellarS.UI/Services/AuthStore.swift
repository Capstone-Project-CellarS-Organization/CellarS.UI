//
//  AuthStore.swift
//  CellarS.UI
//

import Foundation
import SwiftUI
import AuthenticationServices

@MainActor
final class AuthStore: NSObject, ObservableObject {

    // MARK: - Public State

    /// Are you already logged in?
    @Published var isAuthenticated: Bool = false

    /// Currently logged-in user
    @Published var currentUser: User?

    /// Hosted UI loading status & error messages
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    /// Role selected on SignUp screen (Plan 1: stored only in the app)
    @Published var pendingRole: UserRole?

    // MARK: - Cognito Client (a wrapper that directly calls the User Pool API)
    private let cognitoClient: CognitoClient

    // MARK: - Tokens in Memory
    private(set) var idToken: String?
    private(set) var accessToken: String?
    private(set) var refreshToken: String?

    // MARK: - Hosted UI Session
    private var authSession: ASWebAuthenticationSession?

    // MARK: - Cognito Hosted UI Config
    // detail about Cognito
    private let cognitoDomain = "us-east-1dw4njgjr9.auth.us-east-1.amazoncognito.com"
    private let clientId = "6j6bd4ehm4461m6ecpd0s5a38g"
    private let redirectUri = "cellars://auth"
    private let callbackScheme = "cellars"
    private let scope = "email openid profile"

    // MARK: - Init
    init(cognitoClient: CognitoClient = .shared) {
        self.cognitoClient = cognitoClient
        super.init()
        loadFromKeychainIfPossible()
    }

    // MARK: - Hosted UI: Login & SignUp (actually opening the Cognito page)

    /// Open the Cognito login page (Hosted UI).
    func startLoginHostedUI() {
        openHostedUI(path: "/oauth2/authorize")
    }

    /// Open the Cognito registration page (Sign up in the Hosted UI).
    func startSignUpHostedUI() {
        // 你目前用 /signup 已经可以正常工作，就保持不变
        openHostedUI(path: "/signup")
    }

    /// Unified Hosted UI entry point
    private func openHostedUI(path: String) {
        var components = URLComponents()
        components.scheme = "https"
        components.host = cognitoDomain
        components.path = path
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectUri),
            URLQueryItem(name: "scope", value: scope)
        ]

        guard let url = components.url else {
            self.errorMessage = "Unable to build Cognito URL"
            return
        }

        isLoading = true
        errorMessage = nil

        authSession = ASWebAuthenticationSession(
            url: url,
            callbackURLScheme: callbackScheme
        ) { [weak self] callbackURL, authError in
            guard let self = self else { return }

            Task { @MainActor in
                self.isLoading = false
            }

            if let authError {
                Task { @MainActor in
                    self.errorMessage = authError.localizedDescription
                }
                return
            }

            guard let callbackURL else {
                Task { @MainActor in
                    self.errorMessage = "Invalid callback URL"
                }
                return
            }

            // Upon receiving the Cognito callback, continue processing the code -> token.
            Task {
                await self.handleHostedAuthCallback(url: callbackURL)
            }
        }

        authSession?.presentationContextProvider = self
        authSession?.start()
    }

    // MARK: - Hosted UI: Handle the callback URL (exchange code for token).

    func handleHostedAuthCallback(url: URL) async {
        guard let components = URLComponents(string: url.absoluteString),
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value
        else {
            await MainActor.run {
                self.errorMessage = "The callback URL does not contain code."
            }
            return
        }

        let tokenUrl = URL(string: "https://\(cognitoDomain)/oauth2/token")!
        var request = URLRequest(url: tokenUrl)
        request.httpMethod = "POST"

        let body =
        "grant_type=authorization_code&client_id=\(clientId)&code=\(code)&redirect_uri=\(redirectUri)"
        request.httpBody = body.data(using: .utf8)
        request.setValue("application/x-www-form-urlencoded",
                         forHTTPHeaderField: "Content-Type")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                let text = String(data: data, encoding: .utf8) ?? "unknown"
                await MainActor.run {
                    self.errorMessage = "Token request failed：\(text)"
                }
                return
            }

            struct TokenResponse: Decodable {
                let access_token: String
                let id_token: String
                let refresh_token: String?
                let token_type: String
                let expires_in: Int
            }

            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)

            // Reuse the original handleTokens: responsible for parsing the user and storing it in the Keychain.
            await MainActor.run {
                self.handleTokens(
                    idToken: tokenResponse.id_token,
                    accessToken: tokenResponse.access_token,
                    refreshToken: tokenResponse.refresh_token
                )
                self.errorMessage = nil
            }

        } catch {
            await MainActor.run {
                self.errorMessage = "Network error：\(error.localizedDescription)"
            }
        }
    }

    // MARK: - Sign Up (direct Cognito API - currently unused in Plan 1)

    func signUp(
        name: String,
        email: String,
        password: String,
        role: UserRole
    ) async throws {

        // 在 Plan 1 里，我们不再依赖 custom:role，
        // 所以这里不再传 "custom:role" 给 Cognito，避免属性不存在报错。
        let attributes: [String: String] = [
            "email": email,
            "name": name
        ]

        try await cognitoClient.signUp(
            username: email,
            password: password,
            userAttributes: attributes
        )
    }

    // MARK: - Login (placeholder for potential future local form login)

    func login(email: String, password: String) async throws {

        // Currently, the UI uses a hosted UI for login. We're leaving this placeholder logic in case other parts of the system crash.
        let fakeUser = User(
            id: UUID().uuidString,
            name: email,
            email: email,
            role: .reader
        )

        self.currentUser = fakeUser
        self.isAuthenticated = true
    }

    // MARK: - Handle Tokens (Actual Cognito process call)

    func handleTokens(
        idToken: String,
        accessToken: String,
        refreshToken: String?
    ) {

        self.idToken = idToken
        self.accessToken = accessToken
        self.refreshToken = refreshToken

        // Use JWTHelper to resolve user from idToken
        if let baseUser = JWTHelper.userFromIdToken(idToken) {

           
            if let selectedRole = pendingRole {
                let mergedUser = User(
                    id: baseUser.id,
                    name: baseUser.name,
                    email: baseUser.email,
                    role: selectedRole
                )
                self.currentUser = mergedUser
                pendingRole = nil
            } else {
                self.currentUser = baseUser
            }

        } else {
            self.currentUser = nil
        }

        // Store tokens in Keychain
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

        // Store user in Keychain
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

        // Read token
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

        // Read user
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
        self.pendingRole = nil
        self.errorMessage = nil
        self.isLoading = false
    }

    // MARK: - Header for API

    var authorizationHeader: [String: String]? {
        guard let accessToken else { return nil }
        return ["Authorization": "Bearer \(accessToken)"]
    }
}

// MARK: - ASWebAuthenticationSession Presentation

extension AuthStore: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {

        // Use UIWindowScene to avoid deprecated warnings.
        if let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
           let window = scene.windows.first {
            return window
        }

        return ASPresentationAnchor()
    }
}
