//
//  PendingBooksView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-28.
//

import SwiftUI

struct PendingBooksView: View {
    @EnvironmentObject private var auth: AuthStore
    
    @State private var books: [AdminBookDTO] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Pending Books")
                .task {
                    await loadPendingBooks()
                }
        }
    }
    
    @ViewBuilder
    private var content: some View {
        if isLoading {
            ProgressView("Loading pending items...")
        } else if let errorMessage {
            Text(errorMessage)
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
                .padding()
        } else if books.isEmpty {
            emptyState
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(books) { book in
                    PendingBookRowView(
                        book: book,
                        onApprove: {
                            Task { await approve(book) }
                        },
                        onReject: {
                            Task { await reject(book) }
                        }
                    )
                }
            }
        }
    }
    
    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "books.vertical")
                .font(.system(size: 60))
                .foregroundStyle(.gray.opacity(0.6))
            
            Text("No pending books currently")
                .font(.title3)
                .foregroundStyle(.gray)
        }
    }
    
    @MainActor
    private func loadPendingBooks() async {
        guard let token = auth.token else {
            errorMessage = "You are not logged in."
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            var request = URLRequest(url: URL(string: "http://localhost:5031/api/Admin/books/pending")!)
            request.httpMethod = "GET"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }
            
            if !(200...299).contains(http.statusCode) {
                let msg = String(data: data, encoding: .utf8) ?? "Failed to load pendiing items."
                throw AuthError.server(msg)
            }
            
            let decoded = try JSONDecoder().decode([AdminBookDTO].self, from: data)
            books = decoded
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    @MainActor
    private func approve(_ book: AdminBookDTO) async {
        guard let token = auth.token else {
            errorMessage = "You are not logged in."
            return
        }
        
        let body = ApproveBookRequest(note: nil)
        
        do {
            var request = URLRequest(url: URL(string: "http://localhost:5031/api/Admin/books/\(book.id)/approve")!)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.httpBody = try JSONEncoder().encode(body)
            
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw AuthError.invalidResponse
            }
            
            await loadPendingBooks()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    @MainActor
    private func reject(_ book: AdminBookDTO) async {
        guard let token = auth.token else {
            errorMessage = "You are not logged in."
            return
        }
        
        let body = RejectBookRequest(reason: "nil")
        
        do {
            var request = URLRequest(url: URL(string: "http://localhost:5031/api/Admin/books/\(book.id)/reject")!)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.httpBody = try JSONEncoder().encode(body)
            
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw AuthError.invalidResponse
            }
            
            await loadPendingBooks()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    let store = AuthStore()
    store.token = "fake"
    
    return PendingBooksView()
        .environmentObject(store)
}
