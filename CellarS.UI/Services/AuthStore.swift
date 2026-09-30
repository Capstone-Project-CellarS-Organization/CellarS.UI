//
//  AuthStore.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation
import Combine

enum AuthError: Error, LocalizedError {
    case invalidResponse
    case server(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid server response."
        case .server(let message):
            return message
        }
    }
}

struct AuthResponsDTO: Codable {
    let token: String
    let expiresAt: String
    let email: String
    let name: String
    let role: String
    let useDyslexicFont: Bool?
}

final class AuthStore: ObservableObject {
    @Published var isAuthenticated = false
    @Published var token: String?
    @Published var email: String?
    @Published var name: String?
    @Published var role: UserRole = .reader
    @Published private(set) var useDyslexicFont = false
    @Published private(set) var isSavingFontPreference = false
    @Published private(set) var fontPreferenceError: String?

    private var sessionID = UUID()
    
    private let baseURL = URL(string: "http://localhost:5031/api/auth")!
    
    // Register
    @MainActor
    func register(name: String, email: String, password: String, role: UserRole) async throws {
        struct RegisterRequest: Codable {
            let email: String
            let name: String
            let password: String
            let roleName: String
        }
        
        let url = baseURL.appendingPathComponent("register")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = RegisterRequest(email: email, name: name, password: password, roleName: role.rawValue)
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }
        
        if !(200...299).contains(http.statusCode) {
            let message = String(data: data, encoding: .utf8) ?? "Registration failed."
            throw AuthError.server(message)
        }
        
        let auth = try JSONDecoder().decode(AuthResponsDTO.self, from: data)
        apply(auth, fallbackRole: role)
    }
    
    // Login
    @MainActor
    func login(email: String, password: String) async throws {
        struct LoginRequest: Codable {
            let email: String
            let password: String
        }
        
        let url = baseURL.appendingPathComponent("login")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = LoginRequest(email: email, password: password)
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }
        
        if !(200...299).contains(http.statusCode) {
            let message = String(data: data, encoding: .utf8) ?? "Login failed."
            throw AuthError.server(message)
        }
        
        let auth = try JSONDecoder().decode(AuthResponsDTO.self, from: data)
        apply(auth, fallbackRole: .reader)
    }
    
    // Log Out
    @MainActor
    func logout() async {
        guard let token else {
            resetState()
            return
        }

        resetState()

        let url = baseURL.appendingPathComponent("logout")
        var request = URLRequest(url: url)

        request.httpMethod = "POST"
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )
        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )

        do {
            _ = try await URLSession.shared.data(for: request)
        } catch {
            print("Logout request failed: \(error)")
        }
    }
    
    @MainActor
    private func resetState() {
        sessionID = UUID()

        useDyslexicFont = false
        isSavingFontPreference = false
        fontPreferenceError = nil

        token = nil
        email = nil
        name = nil
        role = .reader
        isAuthenticated = false
    }
    
    // Applying Font Preference
    @MainActor
    private func apply(
        _ auth: AuthResponsDTO,
        fallbackRole: UserRole
    ) {
        sessionID = UUID()

        token = auth.token
        email = auth.email
        name = auth.name
        role = UserRole(rawValue: auth.role) ?? fallbackRole

        useDyslexicFont =
            role == .reader && (auth.useDyslexicFont ?? false)

        isSavingFontPreference = false
        fontPreferenceError = nil
        isAuthenticated = true
    }
    
    // Save the Preference
    @MainActor
    func setDyslexicFont(_ enabled: Bool) async {
        guard isAuthenticated,
              role == .reader,
              let token,
              !isSavingFontPreference,
              enabled != useDyslexicFont else {
            return
        }

        struct Preferences: Codable {
            let useDyslexicFont: Bool
        }

        let savingSession = sessionID
        let previousValue = useDyslexicFont

        useDyslexicFont = enabled
        isSavingFontPreference = true
        fontPreferenceError = nil

        defer {
            if sessionID == savingSession {
                isSavingFontPreference = false
            }
        }

        do {
            let url = baseURL
                .deletingLastPathComponent()
                .appendingPathComponent("readers/me/preferences")

            var request = URLRequest(url: url)
            request.httpMethod = "PUT"
            request.timeoutInterval = 15

            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type"
            )

            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )

            request.httpBody = try JSONEncoder().encode(
                Preferences(useDyslexicFont: enabled)
            )

            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let http = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }

            guard (200...299).contains(http.statusCode) else {
                throw AuthError.server(
                    "Unable to save your font preference."
                )
            }

            let saved = try JSONDecoder().decode(
                Preferences.self,
                from: data
            )

            // Ignore a result belonging to a previous signed-in session.
            guard sessionID == savingSession else { return }

            useDyslexicFont = saved.useDyslexicFont
        } catch {
            guard sessionID == savingSession else { return }

            useDyslexicFont = previousValue
            fontPreferenceError =
                "Your font preference could not be saved. " +
                "Your previous font has been restored. " +
                "Check your connection and try the switch again."
        }
    }
}


