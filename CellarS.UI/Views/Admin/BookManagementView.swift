import SwiftUI

struct BookManagementView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var books: [AdminBookDTO] = []
    @State private var isLoading = false
    @State private var workingIDs = Set<Int>()
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading && books.isEmpty {
                    ProgressView("Loading books for review…")
                } else if books.isEmpty {
                    ContentUnavailableView("No books need review", systemImage: "checkmark.seal")
                } else {
                    List(books) { book in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(book.title).font(.headline)
                            Text("\(book.author) · \(book.publisherName)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text("Rights holder: \(book.rightsHolderName ?? "Missing")")

                            Text(book.rightsType == "PublicDomain" ? "Public domain" : (book.licenseName ?? "Open license"))
                                .font(.subheadline.weight(.medium))
                            if let evidence = book.rightsEvidenceUrl, let url = URL(string: evidence) {
                                Link("Review rights evidence", destination: url)
                            } else {
                                Label("No rights evidence supplied", systemImage: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                            }

                            HStack {
                                Button("Approve") {
                                    Task { await review(book, approve: true) }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.green)
                                .disabled(workingIDs.contains(book.id) || book.rightsEvidenceUrl == nil || book.rightsHolderName == nil)

                                Button("Reject", role: .destructive) {
                                    Task { await review(book, approve: false) }
                                }
                                .buttonStyle(.bordered)
                                .disabled(workingIDs.contains(book.id))
                                if workingIDs.contains(book.id) { ProgressView() }
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    .refreshable { await loadBooks() }
                }
            }
            .navigationTitle("Book Rights Review")
            .task { await loadBooks() }
            .alert("Book review", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    @MainActor
    private func loadBooks() async {
        guard let token = auth.token else {
            errorMessage = "Sign in as an administrator to review book rights."
            return
        }
        isLoading = true
        defer { isLoading = false }

        do {
            books = try await request("admin/books/pending", token: token)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func review(_ book: AdminBookDTO, approve: Bool) async {
        guard let token = auth.token else {
            errorMessage = "Sign in as an administrator to review book rights."
            return
        }
        workingIDs.insert(book.id)
        defer { workingIDs.remove(book.id) }

        do {
            let path = approve ? "admin/books/\(book.id)/approve" : "admin/books/\(book.id)/reject"
            let body = approve ? ReviewBody(note: "Rights evidence reviewed", rightsReviewed: true) : ReviewBody(reason: "Rights evidence could not be verified")
            try await send(path, token: token, body: body)
            books.removeAll { $0.id == book.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func request<Response: Decodable>(_ path: String, token: String) async throws -> Response {
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent(path))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
        return try JSONDecoder().decode(Response.self, from: data)
    }

    private func send(_ path: String, token: String, body: ReviewBody) async throws {
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
    }

    private func validate(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(BookReviewError.self, from: data).error)
                ?? "The book review request failed (\(http.statusCode))."
            throw AuthError.server(message)
        }
    }
}

private struct ReviewBody: Encodable {
    var note: String? = nil
    var reason: String? = nil
    var rightsReviewed: Bool = false
}

private struct BookReviewError: Decodable {
    let error: String
}

#Preview {
    BookManagementView()
        .environmentObject(AuthStore())
}
