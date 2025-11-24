//
//  AuthStore.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation

@MainActor
final class AuthStore: ObservableObject {
    @Published var isAuthenticated: Bool = false
    @Published var currentUser: User?

    // Hardcoded "database"
    @Published private var users: [User] = [
        .init(name: "Kelvin", email: "kelvin@gmail.com", password: "Passw0rd!", role: .reader),
        .init(name: "Anna", email: "anna@gmail.com", password: "Password1", role: .publisher),
        .init(name: "Admin", email: "admin@gmail.com", password: "Admin123", role: .admin),
        .init(name: "Layla Student", email: "student@gmail.com", password: "Student123", role: .student),
        .init(name: "Maya Educator", email: "educator@gmail.com", password: "Educator123", role: .educator)
    ]

    func login(email: String, password: String) throws {
        guard !email.isEmpty, !password.isEmpty else { throw AuthError.message("Please fill in all fields.") }
        guard let user = users.first(where: { $0.email.caseInsensitiveCompare(email) == .orderedSame }) else {
            throw AuthError.message("No account found with that email.")
        }
        guard user.password == password else { throw AuthError.message("Incorrect password.") }
        currentUser = user
        isAuthenticated = true
    }

    func signUp(name: String, email: String, password: String, role: UserRole, agreed: Bool) throws {
        guard !name.isEmpty, !email.isEmpty, !password.isEmpty else { throw AuthError.message("Please fill in all fields.") }
        guard email.contains("@"), email.contains(".") else { throw AuthError.message("Enter a valid email address.") }
        guard password.count >= 8 else { throw AuthError.message("Password must be at least 8 characters.") }
        guard agreed else { throw AuthError.message("You must agree to the Terms & Conditions and Privacy Policy.") }
        guard users.first(where: { $0.email.caseInsensitiveCompare(email) == .orderedSame }) == nil else {
            throw AuthError.message("An account with this email already exists.")
        }

        let newUser = User(name: name, email: email, password: password, role: role)
        users.append(newUser)
        currentUser = newUser
        isAuthenticated = true
    }

    enum AuthError: LocalizedError {
        case message(String)
        var errorDescription: String? {
            if case .message(let m) = self { return m } else { return "Something went wrong." }
        }
    }
}
