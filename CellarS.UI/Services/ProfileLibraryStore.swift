import Foundation
import Combine

struct ProfileReadingProgress: Decodable {
    let bookId: Int
    let progressPct: Double
    let currentLocation: String?
    let lastOpenedAt: String?

    var lastOpenedDate: Date {
        guard let lastOpenedAt else {
            return .distantPast
        }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        let plain = ISO8601DateFormatter()

        for value in [lastOpenedAt, lastOpenedAt + "Z"] {
            if let date = fractional.date(from: value)
                ?? plain.date(from: value) {
                return date
            }
        }

        return .distantPast
    }

    var page: Int? {
        guard let currentLocation,
              currentLocation.hasPrefix("page:") else {
            return nil
        }

        return Int(currentLocation.dropFirst(5))
    }
}

@MainActor
final class ProfileLibraryStore: ObservableObject {
    @Published private(set) var books: [Book] = []
    @Published private(set) var progress: [Int: ProfileReadingProgress] = [:]
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var progressNotice: String?

    private let session: URLSession
    private let baseURL: URL
    private var ownerID: String?
    private var generation = UUID()

    init(
        session: URLSession = .shared,
        baseURL: URL = APIConfiguration.baseURL
    ) {
        self.session = session
        self.baseURL = baseURL
    }

    var currentBook: Book? {
        books.filter { book in
            guard let saved = progress[book.id] else {
                return false
            }

            return saved.progressPct.isFinite
                && saved.progressPct >= 0
                && saved.progressPct < 100
                && (
                    saved.lastOpenedAt != nil
                    || saved.progressPct > 0
                )
        }
        .sorted {
            let left = progress[$0.id]?.lastOpenedDate ?? .distantPast
            let right = progress[$1.id]?.lastOpenedDate ?? .distantPast

            return left == right
                ? $0.id < $1.id
                : left > right
        }
        .first
    }

    func load(token: String?, userID: String?) async {
        let requestID = UUID()
        generation = requestID

        if ownerID != userID {
            books = []
            progress = [:]
            ownerID = userID
        }

        errorMessage = nil
        progressNotice = nil

        guard let token,
              !token.isEmpty,
              let userID else {
            books = []
            progress = [:]
            isLoading = false
            return
        }

        isLoading = true

        defer {
            if generation == requestID {
                isLoading = false
            }
        }

        do {
            let loans: [Book] = try await Self.fetch(
                "reader/library",
                token: token,
                baseURL: baseURL,
                session: session
            )

            guard generation == requestID,
                  !Task.isCancelled else {
                return
            }

            books = loans

            progress = progress.filter { id, _ in
                loans.contains { $0.id == id }
            }

            var loaded: [Int: ProfileReadingProgress] = [:]
            var failed = 0

            // Request progress for at most four books at a time.
            for start in stride(from: 0, to: loans.count, by: 4) {
                try Task.checkCancellation()

                let batch = Array(
                    loans[start..<min(start + 4, loans.count)]
                )

                let results = await withTaskGroup(
                    of: (Int, ProfileReadingProgress?).self
                ) { group in
                    for book in batch {
                        group.addTask { [baseURL, session] in
                            let value: ProfileReadingProgress? =
                                try? await Self.fetch(
                                    "reading-progress/\(book.id)",
                                    token: token,
                                    baseURL: baseURL,
                                    session: session
                                )

                            return (
                                book.id,
                                value?.bookId == book.id ? value : nil
                            )
                        }
                    }

                    var values: [(Int, ProfileReadingProgress?)] = []

                    for await result in group {
                        values.append(result)
                    }

                    return values
                }

                guard generation == requestID,
                      !Task.isCancelled else {
                    return
                }

                for (id, remote) in results {
                    if remote == nil {
                        failed += 1
                    }

                    let local = ReadingProgressService.shared
                        .profileSnapshot(
                            bookID: id,
                            userID: userID
                        )

                    if let local,
                       remote == nil
                        || local.lastOpenedDate > remote!.lastOpenedDate {
                        loaded[id] = local
                    } else {
                        loaded[id] = remote
                    }
                }
            }

            guard generation == requestID,
                  !Task.isCancelled else {
                return
            }

            progress = loaded

            if failed > 0 {
                progressNotice =
                    "Some reading progress could not be synced. Pull down to retry."
            }
        } catch {
            guard generation == requestID,
                  !Task.isCancelled,
                  (error as? URLError)?.code != .cancelled else {
                return
            }

            errorMessage = error.localizedDescription
        }
    }

    private nonisolated static func fetch<T: Decodable>(
        _ path: String,
        token: String,
        baseURL: URL,
        session: URLSession
    ) async throws -> T {
        var request = URLRequest(
            url: baseURL.appendingPathComponent(path)
        )

        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15

        let (data, response) = try await session.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard (200...299).contains(http.statusCode) else {
            throw NSError(
                domain: "ProfileLibrary",
                code: http.statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Your reading information could not be loaded (HTTP \(http.statusCode))."
                ]
            )
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
}
