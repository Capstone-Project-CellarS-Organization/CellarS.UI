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

@MainActor
final class RecommendationStore: ObservableObject {
    @Published private(set) var feed: RecommendationFeed?
    @Published private(set) var isLoading = false
    @Published private(set) var dismissing: Set<Int> = []
    @Published private(set) var errorMessage: String?
    @Published private(set) var dismissError: String?

    private let baseURL: URL
    private let session: URLSession

    private var activeToken: String?
    private var context = UUID()
    private var latestLoad = UUID()
    private var hidden: Set<Int> = []

    init(
        baseURL: URL = APIConfiguration.baseURL,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    func load(token: String?) async {
        if activeToken != token {
            activeToken = token
            context = UUID()
            feed = nil
            hidden = []
            dismissing = []
            errorMessage = nil
            dismissError = nil
        }

        let requestID = UUID()
        latestLoad = requestID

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

            guard latestLoad == requestID else { return }

            feed = try JSONDecoder().decode(
                RecommendationFeed.self,
                from: data
            )

            filterHidden()
            errorMessage = nil
        } catch {
            guard latestLoad == requestID,
                  !cancelled(error) else {
                return
            }

            errorMessage = error.localizedDescription
        }
    }

    func dismiss(_ bookID: Int, token: String?) async {
        guard let token,
              token == activeToken,
              !dismissing.contains(bookID) else {
            return
        }

        let account = context
        dismissing.insert(bookID)
        dismissError = nil

        defer {
            if account == context {
                dismissing.remove(bookID)
            }
        }

        do {
            _ = try await request(
                "recommendations/\(bookID)/dismiss",
                token: token,
                method: "POST"
            )

            try Task.checkCancellation()

            guard account == context else { return }

            hidden.insert(bookID)
            filterHidden()
        } catch {
            guard account == context,
                  !cancelled(error) else {
                return
            }

            dismissError =
                "Could not save ‘Not interested’. \(error.localizedDescription)"
        }
    }

    private func filterHidden() {
        feed?.recommended.removeAll { hidden.contains($0.id) }
        feed?.popular.removeAll { hidden.contains($0.id) }
        feed?.recent.removeAll { hidden.contains($0.id) }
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
        let parts = path.split(separator: "?", maxSplits: 1)

        var url = URLComponents(
            url: baseURL.appendingPathComponent(String(parts[0])),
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

        let (data, response) = try await session.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw FeedError("The server returned an unexpected response.")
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
