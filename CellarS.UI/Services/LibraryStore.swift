import Foundation
import Combine
import CryptoKit
import Security

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var books: [Book] = []
    @Published private(set) var library: [Book] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let baseURL = APIConfiguration.baseURL
    private let session = URLSession.shared
    private let cacheKeychainService = "com.cellars.ui.book-cache"

    init() {
        removeLegacyPlaintextCache()
        removeExpiredReadingFiles()
    }

    func load(token: String?, includePersonalLibrary: Bool = true) async {
        guard let token, !token.isEmpty else {
            errorMessage = "Sign in to browse your library."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            books = try await request("books", token: token)
            if includePersonalLibrary {
                library = try await request("reader/library", token: token)
            } else {
                library = []
            }
            errorMessage = nil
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
            removeCachedContent(bookID: book.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func downloadContent(bookID: Int, token: String, forceRefresh: Bool = false) async throws -> URL {
        let booksDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
        let readingDirectory = booksDirectory.appendingPathComponent("Reading", isDirectory: true)
        try FileManager.default.createDirectory(at: readingDirectory, withIntermediateDirectories: true)

        let protectedCopy = booksDirectory.appendingPathComponent("\(bookID).sealed")
        let readingCopy = readingDirectory.appendingPathComponent("\(bookID)-\(UUID().uuidString).pdf")

        if !forceRefresh, FileManager.default.fileExists(atPath: protectedCopy.path) {
            let encryptionKey = try cacheEncryptionKey()
            do {
                let encrypted = try Data(contentsOf: protectedCopy)
                let sealedBox = try AES.GCM.SealedBox(combined: encrypted)
                let clearPDF = try AES.GCM.open(sealedBox, using: encryptionKey)
                try writeReadingCopy(clearPDF, to: readingCopy)
                return readingCopy
            } catch {
                try? FileManager.default.removeItem(at: protectedCopy)
            }
        }

        var request = URLRequest(url: baseURL.appendingPathComponent("books/\(bookID)/content"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (temporaryURL, response) = try await session.download(for: request)
        defer { try? FileManager.default.removeItem(at: temporaryURL) }
        guard let http = response as? HTTPURLResponse else {
            throw LibraryError.message("The server returned an unexpected response.")
        }
        guard (200...299).contains(http.statusCode) else {
            let data = (try? Data(contentsOf: temporaryURL)) ?? Data()
            let message = (try? JSONDecoder().decode(APIError.self, from: data).error)
                ?? "The book could not be downloaded (\(http.statusCode))."
            throw LibraryError.message(message)
        }

        let clearPDF = try Data(contentsOf: temporaryURL)
        guard clearPDF.starts(with: Data("%PDF-".utf8)) else {
            throw LibraryError.message("The server did not return a valid PDF.")
        }
        guard let encrypted = try AES.GCM.seal(clearPDF, using: cacheEncryptionKey()).combined else {
            throw LibraryError.message("The book could not be protected for offline reading.")
        }
        try encrypted.write(to: protectedCopy, options: .atomic)
        try? FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
            ofItemAtPath: protectedCopy.path
        )
        try writeReadingCopy(clearPDF, to: readingCopy)
        return readingCopy
    }

    private func removeCachedContent(bookID: Int) {
        let booksDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
        let protectedCopy = booksDirectory.appendingPathComponent("\(bookID).sealed")
        try? FileManager.default.removeItem(at: protectedCopy)

        let readingDirectory = booksDirectory.appendingPathComponent("Reading", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: readingDirectory,
            includingPropertiesForKeys: nil
        ) else { return }
        for file in files where file.lastPathComponent.hasPrefix("\(bookID)-") && file.pathExtension == "pdf" {
            try? FileManager.default.removeItem(at: file)
        }
    }

    func removeReadingCopy(at url: URL) {
        let readingDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks/Reading", isDirectory: true)
        guard url.standardizedFileURL.path.hasPrefix(readingDirectory.standardizedFileURL.path + "/") else {
            return
        }
        try? FileManager.default.removeItem(at: url)
    }

    private func cacheEncryptionKey() throws -> SymmetricKey {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: cacheKeychainService,
            kSecAttrAccount as String: "aes-256-key",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data {
            return SymmetricKey(data: data)
        }
        guard status == errSecItemNotFound else {
            throw LibraryError.message("The protected book cache could not be opened.")
        }

        let keyData = Data((0..<32).map { _ in UInt8.random(in: .min ... .max) })
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: cacheKeychainService,
            kSecAttrAccount as String: "aes-256-key",
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: keyData
        ]
        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        if addStatus == errSecDuplicateItem {
            return try cacheEncryptionKey()
        }
        guard addStatus == errSecSuccess else {
            throw LibraryError.message("The protected book cache could not be created.")
        }
        return SymmetricKey(data: keyData)
    }

    private func writeReadingCopy(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
            ofItemAtPath: url.path
        )
    }

    private func removeLegacyPlaintextCache() {
        let booksDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: booksDirectory,
            includingPropertiesForKeys: nil
        ) else { return }
        for file in files where file.pathExtension.lowercased() == "pdf" {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func removeExpiredReadingFiles() {
        let readingDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks/Reading", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: readingDirectory,
            includingPropertiesForKeys: [.contentModificationDateKey]
        ) else { return }

        let expiration = Date().addingTimeInterval(-60 * 60)
        for file in files {
            let changed = (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
                ?? .distantPast
            if changed < expiration {
                try? FileManager.default.removeItem(at: file)
            }
        }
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
