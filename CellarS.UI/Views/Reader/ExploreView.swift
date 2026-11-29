//
//  ExploreView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct ExploreView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var query = ""
    @State private var mode = "personalized"
    @State private var books: [Book] = []
    @State private var notice: String?
    @State private var error: String?
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            List {
                Section("What are you in the mood for?") {
                    TextField("Try cozy, adventurous, funny, or thoughtful", text: $query)
                        .textInputAutocapitalization(.never)
                    Button {
                        Task { await loadBooks() }
                    } label: {
                        if isLoading { ProgressView("Finding books…") }
                        else { Label("Find books", systemImage: "sparkles") }
                    }
                    .disabled(isLoading || query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                Section("Explore another way") {
                    Picker("Explore", selection: $mode) {
                        Text("For you").tag("personalized")
                        Text("Broaden my taste").tag("broaden")
                        Text("Learn something").tag("learning")
                    }
                    Button("Show books") { Task { await loadBooks() } }
                        .disabled(isLoading)
                }
                if let notice { Section { Text(notice).foregroundStyle(.secondary) } }
                if let error { Section { Text(error).foregroundStyle(.red) } }
                Section("Books") {
                    if isLoading && books.isEmpty {
                        ProgressView("Loading…")
                    } else if books.isEmpty {
                        ContentUnavailableView("No matches yet", systemImage: "books.vertical", description: Text("Try another mood or choose a discovery mode."))
                    } else {
                        ForEach(books) { book in
                            NavigationLink {
                                BookDetailView(book: book)
                            } label: {
                                BookListItem(book: book)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(hex: 0xB7F9F5))
            .navigationTitle("Explore")
            .task { await loadBooks() }
        }
    }

    @MainActor
    private func loadBooks() async {
        guard let token = auth.token else { error = "Sign in to personalize discovery."; return }
        isLoading = true
        error = nil
        notice = nil
        defer { isLoading = false }

        let hasMood = !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let path = hasMood ? "discovery/themes" : "readers/me/discovery"
        guard var components = URLComponents(url: APIConfiguration.baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            error = "The discovery request could not be created."
            return
        }
        components.queryItems = [URLQueryItem(name: hasMood ? "query" : "mode", value: hasMood ? query.trimmingCharacters(in: .whitespacesAndNewlines) : mode)]
        guard let url = components.url else { error = "The discovery request could not be created."; return }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            guard (200...299).contains(http.statusCode) else {
                throw AuthError.server((try? JSONDecoder().decode(DiscoveryError.self, from: data).error)
                    ?? "Discovery failed (\(http.statusCode)).")
            }
            if hasMood {
                let result = try JSONDecoder().decode(BookDiscoveryResponse.self, from: data)
                books = result.books
                notice = result.notice
            } else {
                books = try JSONDecoder().decode([Book].self, from: data)
            }
        } catch {
            self.error = error.localizedDescription
            books = []
        }
    }
}

private struct BookDiscoveryResponse: Decodable {
    let books: [Book]
    let notice: String?
}

private struct DiscoveryError: Decodable {
    let error: String
}
