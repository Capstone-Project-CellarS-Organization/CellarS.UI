import Foundation
import Combine

struct RecommendationItem: Decodable, Identifiable {
    let book: Book
    let reason: String

    var id: Int { book.id }
}

struct RecommendationFeed: Decodable {
    var recommended: [RecommendationItem]
    var popular: [Book]
    var recent: [Book]
    let personalized: Bool
}

struct DismissedRecommendation: Decodable, Identifiable {
    let bookId: Int
    let title: String
    let author: String
    let coverImageUrl: String?

    var id: Int { bookId }
}

@MainActor
final class RecommendationStore: ObservableObject {
    @Published private(set) var feed: RecommendationFeed?
    @Published private(set) var isLoading = false
    @Published private(set) var dismissing: Set<Int> = []
    @Published private(set) var restoring: Set<Int> = []
    @Published private(set) var errorMessage: String?
    @Published private(set) var dismissError: String?

    @Published private(set) var dismissedBooks:
        [DismissedRecommendation] = []

    @Published private(set) var isLoadingDismissed = false
    @Published private(set) var hasLoadedDismissed = false
    @Published private(set) var dismissedListError: String?
    @Published private(set) var lastDismissedBookID: Int?
    @Published private(set) var actionNotice: String?

    var isSaving: Bool {
        !dismissing.isEmpty || !restoring.isEmpty
    }

    private let baseURL: URL
    private let session: URLSession

    private var activeToken: String?
    private var context = UUID()
    private var latestLoad = UUID()
    private var latestDismissedLoad = UUID()
    private var revision = 0

    init(
        baseURL: URL = APIConfiguration.baseURL,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    private func useAccount(_ token: String?) {
        guard activeToken != token else { return }

        activeToken = token
        context = UUID()
        latestLoad = UUID()
        latestDismissedLoad = UUID()
        revision = 0

        feed = nil
        dismissedBooks = []
        dismissing = []
        restoring = []

        isLoading = false
        isLoadingDismissed = false
        hasLoadedDismissed = false

        errorMessage = nil
        dismissError = nil
        dismissedListError = nil
        lastDismissedBookID = nil
        actionNotice = nil
    }

    func load(token: String?) async {
        useAccount(token)

        let requestID = UUID()
        latestLoad = requestID
        let version = revision

        guard let token, !token.isEmpty else {
            isLoading = false
            errorMessage = "Sign in to see recommendations."
            return
        }

        isLoading = true

        defer {
            if latestLoad == requestID {
                isLoading = false
            }
        }

        do {
            let data = try await request(
                "recommendations?limit=8",
                token: token
            )

            try Task.checkCancellation()

            guard latestLoad == requestID,
                  version == revision else {
                return
            }

            feed = try JSONDecoder().decode(
                RecommendationFeed.self,
                from: data
            )

            errorMessage = nil
        } catch {
            guard latestLoad == requestID,
                  version == revision,
                  !cancelled(error) else {
                return
            }

            errorMessage = error.localizedDescription
        }
    }

    func loadDismissed(token: String?) async {
        useAccount(token)

        let requestID = UUID()
        latestDismissedLoad = requestID
        let version = revision

        dismissedListError = nil

        guard let token, !token.isEmpty else {
            isLoadingDismissed = false
            dismissedListError =
                "Sign in to manage your recommendations."
            return
        }

        isLoadingDismissed = true

        defer {
            if latestDismissedLoad == requestID {
                isLoadingDismissed = false
            }
        }

        do {
            let data = try await request(
                "recommendations/dismissed",
                token: token
            )

            try Task.checkCancellation()

            guard latestDismissedLoad == requestID,
                  version == revision else {
                return
            }

            dismissedBooks = try JSONDecoder().decode(
                [DismissedRecommendation].self,
                from: data
            )

            hasLoadedDismissed = true
        } catch {
            guard latestDismissedLoad == requestID,
                  version == revision,
                  !cancelled(error) else {
                return
            }

            dismissedListError = error.localizedDescription
        }
    }

    func dismiss(_ bookID: Int, token: String?) async {
        await change(
            bookID,
            dismiss: true,
            token: token
        )
    }

    func restore(_ bookID: Int, token: String?) async {
        await change(
            bookID,
            dismiss: false,
            token: token
        )
    }

    private func change(
        _ bookID: Int,
        dismiss: Bool,
        token: String?
    ) async {
        guard let token,
              token == activeToken,
              !isSaving else {
            return
        }

        let account = context

        if dismiss {
            dismissing.insert(bookID)
        } else {
            restoring.insert(bookID)
        }

        dismissError = nil
        actionNotice = nil

        defer {
            if account == context {
                dismissing.remove(bookID)
                restoring.remove(bookID)
            }
        }

        do {
            _ = try await request(
                "recommendations/\(bookID)/dismiss",
                token: token,
                method: dismiss ? "POST" : "DELETE"
            )

            try Task.checkCancellation()

            guard account == context else { return }

            // Ignore older reads that started before this change.
            revision += 1
            latestDismissedLoad = UUID()
            isLoadingDismissed = false

            if dismiss {
                feed?.recommended.removeAll {
                    $0.id == bookID
                }
                feed?.popular.removeAll {
                    $0.id == bookID
                }
                feed?.recent.removeAll {
                    $0.id == bookID
                }

                lastDismissedBookID = bookID
                dismissedBooks = []
                hasLoadedDismissed = false
            } else {
                dismissedBooks.removeAll {
                    $0.id == bookID
                }

                if lastDismissedBookID == bookID {
                    lastDismissedBookID = nil
                }

                actionNotice =
                    "Preference restored. The book can be recommended again when eligible."
            }

            await loadDismissed(token: token)

            guard account == context else { return }

            await load(token: token)
        } catch {
            guard account == context,
                  !cancelled(error) else {
                return
            }

            dismissError =
                "Could not save your preference. \(error.localizedDescription)"
        }
    }

    private func cancelled(_ error: Error) -> Bool {
        Task.isCancelled ||
        error is CancellationError ||
        (error as? URLError)?.code == .cancelled
    }

    private func request(
        _ path: String,
        token: String,
        method: String = "GET"
    ) async throws -> Data {
        let parts = path.split(
            separator: "?",
            maxSplits: 1
        )

        var url = URLComponents(
            url: baseURL.appendingPathComponent(
                String(parts[0])
            ),
            resolvingAgainstBaseURL: false
        )!

        if parts.count == 2 {
            url.percentEncodedQuery = String(parts[1])
        }

        var request = URLRequest(url: url.url!)
        request.httpMethod = method
        request.timeoutInterval = 60
        request.cachePolicy = .reloadIgnoringLocalCacheData

        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )

        let (data, response) =
            try await session.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw FeedError(
                "The server returned an unexpected response."
            )
        }

        guard (200..<300).contains(http.statusCode) else {
            struct ServerError: Decodable {
                let message: String?
                let error: String?
            }

            let server = try? JSONDecoder().decode(
                ServerError.self,
                from: data
            )

            throw FeedError(
                server?.message ??
                server?.error ??
                "Unable to load recommendations (HTTP \(http.statusCode)). Please try again."
            )
        }

        return data
    }

    private struct FeedError: LocalizedError {
        let message: String

        init(_ message: String) {
            self.message = message
        }

        var errorDescription: String? { message }
    }
}
