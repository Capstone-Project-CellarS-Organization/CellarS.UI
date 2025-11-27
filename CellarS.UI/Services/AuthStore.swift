//
//  AuthStore.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation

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
}

final class AuthStore: ObservableObject {
    @Published var isAuthenticated = false
    @Published var token: String?
    @Published var email: String?
    @Published var name: String?
    @Published var role: UserRole = .reader
    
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
        self.token = auth.token
        self.email = auth.email
        self.name = auth.name
        self.role = UserRole(rawValue: auth.role) ?? role
        self.isAuthenticated = true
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
        self.token = auth.token
        self.email = auth.email
        self.name = auth.name
        self.role = UserRole(rawValue: auth.role) ?? .reader
        self.isAuthenticated = true
    }
    
    // Log Out
    @MainActor
    func logout() async {
        guard let token = token else {
            resetState()
            return
        }
        
        let url = baseURL.appendingPathComponent("logout")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            _ = try await URLSession.shared.data(for: request)
        } catch {
            print("Logout request failed: \(error)")
        }
        
        resetState()
    }
    
    private func resetState() {
        self.token = nil
        self.email = nil
        self.name = nil
        self.role = .reader
        self.isAuthenticated = false
    }
}


