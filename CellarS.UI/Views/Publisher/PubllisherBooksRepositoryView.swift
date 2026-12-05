//
//  PubllisherBooksRepositoryView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct PubllisherBooksRepositoryView: View {
    var workspaceHeader: AnyView? = nil
    
    @EnvironmentObject private var auth: AuthStore
    
    @State private var books: [Book] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var selectedBook: Book?
    @State private var loadRequestID = UUID()
    
    private let baseURL = APIConfiguration.baseURL.appendingPathComponent("publisher/books")
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if let errorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(
                            "Could not load books",
                            systemImage: "exclamationmark.triangle"
                        )
                        .font(.headline)

                        Text(errorMessage)
                            .font(.subheadline)

                        Button("Retry") {
                            Task {
                                await loadBooks()
                            }
                        }
                        .disabled(isLoading)
                    }
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .padding()
                    .background(
                        Color(uiColor: .secondarySystemBackground)
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )
                    .padding(.horizontal)
                }

                content
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
            .safeAreaInset(edge: .top, spacing: 0) {
                workspaceHeader
            }
            .navigationTitle("Uploaded Books")
            .task(id: auth.token) {
                await loadBooks()
            }
            .onDisappear {
                // Ignore results from requests started before leaving.
                loadRequestID = UUID()
                isLoading = false
            }
            .sheet(item: $selectedBook) { book in
                PublisherRightsEditor(book: book) {
                    await loadBooks()
                }
                .environmentObject(auth)
            }
        }
    }
    
    @ViewBuilder
    private var content: some View {
        if isLoading {
            ProgressView("Loading books...")
        } else if books.isEmpty && errorMessage != nil {
            Color.clear
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity
                )
        } else if books.isEmpty {
            emptyState
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(books) { book in
                    VStack(alignment: .leading, spacing: 4) {
                        BookRowView(book: book)
                        Button("Update rights information") {
                            selectedBook = book
                        }
                        .font(.caption)
                        .padding(.leading, 8)
                    }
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
        guard !Task.isCancelled else { return }

        let requestID = UUID()
        loadRequestID = requestID
        errorMessage = nil

        guard let token = auth.token else {
            books = []
            isLoading = false
            errorMessage = "Sign in again to view your uploaded books."
            return
        }

        isLoading = true

        defer {
            if loadRequestID == requestID {
                isLoading = false
            }
        }

        do {
            var request = URLRequest(url: baseURL)
            request.httpMethod = "GET"
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.timeoutInterval = 30

            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )

            let (data, response) =
                try await URLSession.shared.data(for: request)

            try Task.checkCancellation()

            guard loadRequestID == requestID,
                  auth.token == token else {
                return
            }

            guard let http = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }

            guard (200...299).contains(http.statusCode) else {
                let message: String

                switch http.statusCode {
                case 401:
                    message =
                        "Your session has expired. Please sign in again."

                case 403:
                    message =
                        "This account does not currently have access to publisher books."

                default:
                    message = (
                        try? JSONDecoder().decode(
                            RightsAPIError.self,
                            from: data
                        ).error
                    ) ?? "Books could not be loaded (HTTP \(http.statusCode)). Please try again."
                }

                throw AuthError.server(message)
            }

            books = try JSONDecoder().decode(
                [Book].self,
                from: data
            )
        } catch {
            guard loadRequestID == requestID,
                  auth.token == token,
                  !Task.isCancelled,
                  !(error is CancellationError),
                  (error as? URLError)?.code != .cancelled else {
                return
            }

            errorMessage = error.localizedDescription
        }
    }
}

private struct PublisherRightsEditor: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    let book: Book
    let onSaved: () async -> Void

    @State private var rightsType: String
    @State private var licenseName: String
    @State private var evidenceURL: String
    @State private var rightsHolderName: String
    @State private var confirmed = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(book: Book, onSaved: @escaping () async -> Void) {
        self.book = book
        self.onSaved = onSaved
        _rightsType = State(initialValue: book.rightsType ?? "PublicDomain")
        _licenseName = State(initialValue: book.licenseName ?? "")
        _evidenceURL = State(initialValue: book.rightsEvidenceUrl ?? "")
        _rightsHolderName = State(initialValue: book.rightsHolderName ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("\(book.title) rights") {
                    TextField("Rights holder name", text: $rightsHolderName)
                    Picker("Rights type", selection: $rightsType) {
                        Text("Public domain").tag("PublicDomain")
                        Text("Open license").tag("OpenLicense")
                    }
                    if rightsType == "OpenLicense" {
                        TextField("License name (e.g. CC BY 4.0)", text: $licenseName)
                    }
                    TextField("Source or license URL (https://…)", text: $evidenceURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    Toggle("I have the right to share this book under these terms", isOn: $confirmed)
                    Text("Changing rights information sends the book back for administrator review and ends active loans.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
                Section {
                    Button("Submit for review") {
                        Task { await save() }
                    }
                    .disabled(isSaving || !confirmed || rightsHolderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || URL(string: evidenceURL)?.scheme != "https"
                        || (rightsType == "OpenLicense" && licenseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
                }
            }
            .navigationTitle("Book rights")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    @MainActor
    private func save() async {
        guard let token = auth.token else {
            errorMessage = "Sign in again to update this book."
            return
        }

        isSaving = true
        defer { isSaving = false }

        struct Payload: Encodable {
            let rightsType: String
            let licenseName: String?
            let rightsEvidenceUrl: String
            let rightsHolderName: String
            let rightsConfirmed: Bool
        }
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent("books/\(book.id)/rights"))
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONEncoder().encode(Payload(
            rightsType: rightsType,
            licenseName: rightsType == "OpenLicense" ? licenseName.trimmingCharacters(in: .whitespacesAndNewlines) : nil,
            rightsEvidenceUrl: evidenceURL.trimmingCharacters(in: .whitespacesAndNewlines),
            rightsHolderName: rightsHolderName.trimmingCharacters(in: .whitespacesAndNewlines),
            rightsConfirmed: confirmed
        ))

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            guard (200...299).contains(http.statusCode) else {
                errorMessage = (try? JSONDecoder().decode(RightsAPIError.self, from: data).error)
                    ?? "Rights details could not be submitted (\(http.statusCode))."
                return
            }
            dismiss()
            await onSaved()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct RightsAPIError: Decodable {
    let error: String
}

#Preview {
    PubllisherBooksRepositoryView()
        .environmentObject(AuthStore())
}
