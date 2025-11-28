//
//  UserManagementView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-23.
//

import SwiftUI

struct UserManagementView: View {
    @EnvironmentObject private var auth: AuthStore
    
    @State private var users: [AdminUserDTO] = []
    @State private var isLoading: Bool = false
    @State private var error: String?
    
    @State private var userToDelete: AdminUserDTO?
    @State private var showDeleteAlert: Bool = false
    @State private var showStatusAlert: Bool = false
    
    @State private var showErrorAlert: Bool = false
    
    var body: some View {
        NavigationStack {
            content
                .navigationTitle("User Management")
                .task {
                    await loadUsers()
                }
                .alert("Delete User",
                       isPresented: $showDeleteAlert,
                       presenting: userToDelete) { user in
                    Button("Delete", role: .destructive) {
                        Task { await deleteUser(user) }
                    }
                    Button("Cancel", role: .cancel) { }
                } message: { user in
                    Text("Are you sure you want to delete \(user.email)? This action cannot be undone.")
                }
                .alert("Error", isPresented: $showErrorAlert) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text(error ?? "Something went wrong.")
                }
        }
    }
    
    @ViewBuilder
    private var content: some View {
        if isLoading {
            ProgressView("Loading users...")
        } else {
            List {
                ForEach(users) { user in
                    UserRowView(
                        user: user,
                        onToggleStatus: {
                            Task { await toggleStatus(for: user) }
                        },
                        onDeleteTapped: {
                            handleDeleteTapped(user)
                        }
                    )
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(roleDeleteLabel(for: user), role: .destructive) {
                            handleDeleteTapped(user)
                        }
                    }
                }
            }
        }
    }
    
    private func roleDeleteLabel(for user: AdminUserDTO) -> String {
        user.role == "Admin" ? "Delete Admin" : "Delete"
    }
    
    private func loadUsers() async {
        guard let token = auth.token else { return }
        isLoading = true
        defer { isLoading = false }
        
        do {
            var request = URLRequest(url: URL(string: "http://localhost:5031/api/admin/users")!)
            request.httpMethod = "GET"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw AuthError.invalidResponse
            }
            
            let decoded = try JSONDecoder().decode([AdminUserDTO].self, from: data)
            await MainActor.run {
                self.users = decoded
                self.error = nil
            }
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
            }
        }
    }
    
    private func toggleStatus(for user: AdminUserDTO) async {
        guard let token = auth.token else { return }

        let newStatus = !user.isActive
        let body = UpdateUserStatusRequest(isActive: newStatus)
        
        do {
            var request = URLRequest(url: URL(string: "http://localhost:5031/api/admin/users/\(user.userId)/status")!)
            request.httpMethod = "PATCH"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.httpBody = try JSONEncoder().encode(body)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }
            
            if (200...299).contains(http.statusCode) {
                await loadUsers()
                return
            }
            
            // If backend returns 400: show same alert as delete self
            // Handle "cannot delete own account" (400 Bad Request)
            if http.statusCode == 400 {
                let serverMessage: String
                
                // Try to parse JSON like { "message": "..." } or { "Message": "..." } or ASP.NET validation errors
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let msg = (json["message"] as? String) ?? (json["Message"] as? String) {
                        serverMessage = msg
                    } else if
                        let errors = json["errors"] as? [String: [String]],
                        let firstError = errors.values.first?.first {
                        serverMessage = firstError
                    } else {
                        serverMessage = "You cannot change your own account status."
                    }
                } else {
                    // Fallback: raw string body
                    serverMessage = String(data: data, encoding: .utf8) ?? "You cannot change your own account status."
                }
                
                await MainActor.run {
                    self.error = serverMessage
                    self.showErrorAlert = true
                }
                return
            }
            
            // Other non-success statuses
            throw AuthError.invalidResponse
            
            
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
                self.showErrorAlert = true
            }
        }
    }

    
    private func deleteUser(_ user: AdminUserDTO) async {
        guard let token = auth.token else { return }
        
        do {
            var request = URLRequest(url: URL(string: "http://localhost:5031/api/admin/users/\(user.userId)")!)
            request.httpMethod = "DELETE"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }
            
            if (200...299).contains(http.statusCode) {
                await loadUsers()
                return
            }
            
            // Handle "cannot delete own account" (400 Bad Request)
            if http.statusCode == 400 {
                let serverMessage: String
                
                // Try to parse JSON like { "message": "..." } or { "Message": "..." } or ASP.NET validation errors
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let msg = (json["message"] as? String) ?? (json["Message"] as? String) {
                        serverMessage = msg
                    } else if
                        let errors = json["errors"] as? [String: [String]],
                        let firstError = errors.values.first?.first {
                        serverMessage = firstError
                    } else {
                        serverMessage = "You cannot delete your own account."
                    }
                } else {
                    // Fallback: raw string body
                    serverMessage = String(data: data, encoding: .utf8) ?? "You cannot delete your own account."
                }
                
                await MainActor.run {
                    self.error = serverMessage
                    self.showErrorAlert = true
                }
                return
            }
            
            // Other non-success statuses
            throw AuthError.invalidResponse
            
        } catch {
            await MainActor.run {
                self.error = error.localizedDescription
                self.showErrorAlert = true
            }
        }
    }

    
    private func handleDeleteTapped(_ user: AdminUserDTO) {
        userToDelete = user
        showDeleteAlert = true
    }
}

#Preview {
    UserManagementView()
}
