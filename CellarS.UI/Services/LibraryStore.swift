import Foundation
import Combine

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var books: [Book] = []
    @Published private(set) var library: [Book] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let baseURL = APIConfiguration.baseURL
    private let session = URLSession.shared

    func load(token: String?) async {
        guard let token, !token.isEmpty else {
            errorMessage = "Sign in to browse your library."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            books = try await request("books", token: token)
            library = try await request("reader/library", token: token)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func add(_ book: Book, token: String?) async {
        do {
            try await send("reader/library/\(book.id)", method: "POST", token: token)
            if let token { library = try await request("reader/library", token: token) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func remove(_ book: Book, token: String?) async {
        do {
            try await send("reader/library/\(book.id)", method: "DELETE", token: token)
            library.removeAll { $0.id == book.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func downloadContent(bookID: Int, token: String, forceRefresh: Bool = false) async throws -> URL {
        let booksDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
        try FileManager.default.createDirectory(at: booksDirectory, withIntermediateDirectories: true)
        let destination = booksDirectory.appendingPathComponent("\(bookID).pdf")
        if !forceRefresh, FileManager.default.fileExists(atPath: destination.path) {
            return destination
        }

        var request = URLRequest(url: baseURL.appendingPathComponent("books/\(bookID)/content"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (temporaryURL, response) = try await session.download(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw LibraryError.message("The server returned an unexpected response.")
        }
        guard (200...299).contains(http.statusCode) else {
            let data = (try? Data(contentsOf: temporaryURL)) ?? Data()
            let message = (try? JSONDecoder().decode(APIError.self, from: data).error)
                ?? "The book could not be downloaded (\(http.statusCode))."
            throw LibraryError.message(message)
        }

        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.moveItem(at: temporaryURL, to: destination)
        return destination
    }

    private func request<Response: Decodable>(_ path: String, token: String) async throws -> Response {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await session.data(for: request)
        try check(response, data: data)
        return try JSONDecoder().decode(Response.self, from: data)
    }

    private func send(_ path: String, method: String, token: String?) async throws {
        guard let token, !token.isEmpty else {
            throw LibraryError.message("Sign in to manage your library.")
        }

        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)
        try check(response, data: data)
    }

    private func check(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else {
            throw LibraryError.message("The server returned an unexpected response.")
        }
        guard (200...299).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(APIError.self, from: data).error)
                ?? "The library request failed (\(http.statusCode))."
            throw LibraryError.message(message)
        }
    }
}

private struct APIError: Decodable {
    let error: String
}

private enum LibraryError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        if case .message(let text) = self { return text }
        return nil
    }
}
