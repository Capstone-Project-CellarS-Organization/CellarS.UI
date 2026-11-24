import SwiftUI
import Combine
import Foundation

struct DiscoveryResponse: Decodable {
    let books: [Book]
    let mode: String
    let notice: String?
}

@MainActor
final class DiscoveryStore: ObservableObject {
    @Published private(set) var result: DiscoveryResponse?
    @Published private(set) var isLoading = false
    @Published private(set) var error: String?

    private var latest = UUID()
    private let baseURL: URL
    private let session: URLSession

    init(
        baseURL: URL = APIConfiguration.baseURL,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    func load(
        query: String,
        bookID: Int?,
        token: String?
    ) async {
        let requestID = UUID()
        latest = requestID

        result = nil
        error = nil
        isLoading = false

        guard let token, !token.isEmpty else {
            error = "Sign in to discover books."
            return
        }

        guard bookID != nil || !query.isEmpty else {
            return
        }

        isLoading = true

        defer {
            if latest == requestID {
                isLoading = false
            }
        }

        do {
            var url = URLComponents(
                url: baseURL.appendingPathComponent("discovery"),
                resolvingAgainstBaseURL: false
            )!

            url.queryItems = bookID.map {
                [URLQueryItem(name: "bookId", value: String($0))]
            } ?? [
                URLQueryItem(name: "query", value: query)
            ]

            var request = URLRequest(url: url.url!)
            request.timeoutInterval = 120
            request.cachePolicy = .reloadIgnoringLocalCacheData

            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )

            let (data, response) = try await session.data(for: request)

            try Task.checkCancellation()

            guard latest == requestID else { return }

            guard let http = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }

            guard (200..<300).contains(http.statusCode) else {
                struct Failure: Decodable {
                    let message: String?
                }

                let message = (
                    try? JSONDecoder().decode(Failure.self, from: data)
                )?.message

                throw DiscoveryError(
                    message: message ??
                        "Search failed (HTTP \(http.statusCode)). Please try again."
                )
            }

            result = try JSONDecoder().decode(
                DiscoveryResponse.self,
                from: data
            )
        } catch {
            guard latest == requestID,
                  !Task.isCancelled,
                  !(error is CancellationError),
                  (error as? URLError)?.code != .cancelled else {
                return
            }

            self.error = error.localizedDescription
        }
    }

    private struct DiscoveryError: LocalizedError {
        let message: String

        var errorDescription: String? { message }
    }
}

struct SmartDiscoveryView: View {
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var store = DiscoveryStore()

    @State private var query = ""
    @State private var submitted = ""
    @State private var attempt = UUID()

    var source: Book? = nil

    private struct RequestID: Hashable {
        let token: String?
        let bookID: Int?
        let query: String
        let attempt: UUID
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                if let source {
                    Text("Find books related to “\(source.title)”.")
                        .font(.headline)
                } else {
                    Text("Describe what you would like to read.")
                        .font(.headline)

                    TextField(
                        "For example, a story about friendship",
                        text: $query,
                        axis: .vertical
                    )
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.search)
                    .onSubmit(submit)
                    .accessibilityLabel("Describe the books you want")

                    HStack {
                        Text("\(query.count)/500")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Spacer()

                        Button("Search", action: submit)
                            .buttonStyle(.borderedProminent)
                            .disabled(
                                query.trimmingCharacters(
                                    in: .whitespacesAndNewlines
                                ).isEmpty || query.count > 500
                            )
                    }
                }

                Text(
                    "Matches use book titles, authors, genres, and descriptions."
                )
                .font(.caption)
                .foregroundStyle(.secondary)

                if store.isLoading {
                    ProgressView("Finding books…")

                    Text(
                        "The first search may take longer while the catalog is prepared."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                if let error = store.error {
                    Text(error)
                        .foregroundStyle(.secondary)

                    Button("Try again") {
                        attempt = UUID()
                    }
                }

                if let result = store.result {
                    if let notice = result.notice {
                        Text(notice)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Text(
                        result.mode == "keyword"
                            ? "Keyword Matches"
                            : "Closest Matches"
                    )
                    .font(.title3.bold())

                    if source == nil && !submitted.isEmpty {
                        Text("Results for: \(submitted)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if result.books.isEmpty {
                        ContentUnavailableView(
                            "No Matches",
                            systemImage: "books.vertical",
                            description: Text(
                                "Try a different description, or browse the catalog."
                            )
                        )
                    }

                    ForEach(result.books) { book in
                        NavigationLink {
                            BookDetailView(book: book)
                        } label: {
                            HStack(alignment: .top, spacing: 14) {
                                BookCoverView(
                                    source: book.coverImageUrl,
                                    contentMode: .fill,
                                    cornerRadius: 8
                                )
                                .frame(width: 64, height: 90)

                                VStack(alignment: .leading, spacing: 6) {
                                    Text(book.title)
                                        .font(.headline)

                                    Text(book.author)
                                        .font(.subheadline)

                                    Text(book.genre)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer(minLength: 0)

                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.secondary)
                            }
                            .padding(12)
                            .background(
                                Color(
                                    uiColor: .secondarySystemGroupedBackground
                                )
                            )
                            .clipShape(
                                RoundedRectangle(cornerRadius: 12)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 70)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(
            source == nil ? "Search by Meaning" : "Similar Books"
        )
        .navigationBarTitleDisplayMode(.inline)
        .task(id: RequestID(
            token: auth.token,
            bookID: source?.id,
            query: submitted,
            attempt: attempt
        )) {
            await store.load(
                query: submitted,
                bookID: source?.id,
                token: auth.token
            )
        }
    }

    private func submit() {
        let text = query.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !text.isEmpty, text.count <= 500 else { return }

        submitted = text
        attempt = UUID()
    }
}
