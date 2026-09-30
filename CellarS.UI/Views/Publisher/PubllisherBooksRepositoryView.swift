//
//  PubllisherBooksRepositoryView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct PubllisherBooksRepositoryView: View {
    @EnvironmentObject private var auth: AuthStore
    
    @State private var books: [Book] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    
    private let baseURL = URL(string: "http://localhost:5031/api/publisher/books")
    
    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Uploaded Books")
                .task {
                    await loadBooks()
                }
        }
    }
    
    @ViewBuilder
    private var content: some View {
        if isLoading {
            ProgressView("Loading books...")
        } else if books.isEmpty {
            emptyState
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(books) { book in
                    PublisherBookRowView(book: book)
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
            
            Text("No books uploaded yet")
                .font(.title3)
                .foregroundStyle(.gray)
            
            Text("Uploaded books will appear here once you add them.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.gray.opacity(0.8))
                .padding(.horizontal, 40)
        }
    }
    
    @MainActor
    private func loadBooks() async {
        guard let token = auth.token else {
            errorMessage = "You are not logged in."
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            var request = URLRequest(url: baseURL!)
            request.httpMethod = "GET"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }
            
            if !(200...299).contains(http.statusCode) {
                let msg = String(data: data, encoding: .utf8) ?? "Failed to load books."
                throw AuthError.server(msg)
            }
            
            let decoded = try JSONDecoder().decode([Book].self, from: data)
            books = decoded
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
}

#Preview {
    let store = AuthStore()
    store.token = "fake"
    
    return PubllisherBooksRepositoryView()
        .environmentObject(store)
}
