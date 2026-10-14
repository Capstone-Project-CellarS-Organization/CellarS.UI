import SwiftUI

struct PendingBooksView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var books: [AdminBookDTO] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedBook: AdminBookDTO?
    @State private var actionMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading && books.isEmpty {
                    ProgressView("Loading submissions…")
                } else if books.isEmpty {
                    ContentUnavailableView("No pending books", systemImage: "checkmark.seal")
                } else {
                    List(books) { book in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(book.title).font(.headline)
                            Text("By \(book.author) · \(book.publisherName)")
                                .font(.subheadline).foregroundStyle(.secondary)
                            Text("Rights holder: \(book.rightsHolderName ?? "Missing")")
                            Text("Basis: \(book.rightsType == "PublicDomain" ? "Public domain" : (book.licenseName ?? "Open license"))")
                            if let link = book.rightsEvidenceUrl.flatMap(URL.init(string:)),
                               link.scheme?.lowercased() == "https" {
                                Link("Open rights evidence", destination: link)
                            } else {
                                Label("No valid rights evidence link", systemImage: "exclamationmark.triangle")
                                    .foregroundStyle(.orange)
                            }
                            HStack {
                                Button("Approve after review") { selectedBook = book }
                                    .buttonStyle(.borderedProminent)
                                    .disabled(book.rightsHolderName == nil || book.rightsEvidenceUrl == nil)
                                Button("Reject") { Task { await reject(book) }}
                                    .buttonStyle(.bordered)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    .refreshable { await load() }
                }
            }
            .navigationTitle("Pending Books")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { Task { await load() } } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Refresh submissions")
                }
            }
            .task { await load() }
            .confirmationDialog("Rights review", isPresented: Binding(
                get: { selectedBook != nil },
                set: { if !$0 { selectedBook = nil } }
            ), titleVisibility: .visible) {
                Button("Approve book") {
                    if let selectedBook { Task { await approve(selectedBook) } }
                }
                Button("Cancel", role: .cancel) { selectedBook = nil }
            } message: {
                Text("Approve only after reviewing the publisher’s evidence and confirming it supports the right to distribute this book.")
            }
            .alert("Pending books", isPresented: Binding(
                get: { errorMessage != nil || actionMessage != nil },
                set: { if !$0 { errorMessage = nil; actionMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil; actionMessage = nil }
            } message: {
                Text(errorMessage ?? actionMessage ?? "")
            }
        }
    }

    @MainActor
    private func load() async {
        guard let token = auth.token else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            books = try await request("admin/books/pending", token: token)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func approve(_ book: AdminBookDTO) async {
        do {
            try await send("admin/books/\(book.id)/approve", body: ["rightsReviewed": true, "note": "Rights evidence reviewed by administrator."])
            books.removeAll { $0.id == book.id }
            actionMessage = "Book approved."
        } catch { errorMessage = error.localizedDescription }
    }

    @MainActor
    private func reject(_ book: AdminBookDTO) async {
        do {
            try await send("admin/books/\(book.id)/reject", body: ["reason": "Rights evidence did not satisfy the review."])
            books.removeAll { $0.id == book.id }
            actionMessage = "Submission rejected."
        } catch { errorMessage = error.localizedDescription }
    }

    private func request<Response: Decodable>(_ path: String, token: String) async throws -> Response {
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent(path))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
        return try JSONDecoder().decode(Response.self, from: data)
    }

    private func send(_ path: String, body: [String: Any]) async throws {
        guard let token = auth.token else { throw AuthError.server("Sign in as an administrator.") }
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
    }

    private func validate(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(ServerError.self, from: data).error)
                ?? "Request failed (\(http.statusCode))."
            throw AuthError.server(message)
        }
    }
}

private struct ServerError: Decodable { let error: String }

#Preview {
    PendingBooksView().environmentObject(AuthStore())
}
