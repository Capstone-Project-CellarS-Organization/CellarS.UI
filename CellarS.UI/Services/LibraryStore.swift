import Foundation
import Combine
import CryptoKit
import PDFKit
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
                saveLoanEntitlements(library, token: token)
            } else {
                library = []
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func borrow(_ book: Book, dueAt: Date, token: String?) async {
        do {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            try await send(
                "reader/library/\(book.id)",
                method: "POST",
                token: token,
                queryItems: [URLQueryItem(name: "dueAt", value: formatter.string(from: dueAt))]
            )
            if let token {
                library = try await request("reader/library", token: token)
                saveLoanEntitlements(library, token: token)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func returnBook(_ book: Book, userID: String?, token: String?) async {
        do {
            try await send("reader/library/\(book.id)", method: "DELETE", token: token)
            library.removeAll { $0.id == book.id }
            if let userID { removeCachedContent(bookID: book.id, userID: userID) }
            if let token { UserDefaults.standard.removeObject(forKey: loanEntitlementKey(bookID: book.id, token: token)) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func downloadContent(bookID: Int, userID: String, token: String, forceRefresh: Bool = false, assignedToClass: Bool = false) async throws -> URL {
        guard let numericID = Int(userID), numericID > 0 else {
            throw LibraryError.message("The reader account could not be identified.")
        }
        var dueDate: Date?
        if !assignedToClass {
            do {
                let currentLoans: [Book] = try await request("reader/library", token: token)
                library = currentLoans
                saveLoanEntitlements(currentLoans, token: token)
                dueDate = currentLoans.first(where: { $0.id == bookID })?.loanDueDate
            } catch is URLError {
                let timestamp = UserDefaults.standard.double(forKey: loanEntitlementKey(bookID: bookID, token: token))
                dueDate = timestamp > 0 ? Date(timeIntervalSince1970: timestamp) : nil
            }
            guard let dueDate, dueDate > Date() else {
                removeCachedContent(bookID: bookID, userID: userID)
                throw LibraryError.message("This loan has expired. Borrow the book again to continue reading.")
            }
        }

        let booksDirectory = cacheDirectory(userID: userID)
        let readingDirectory = booksDirectory.appendingPathComponent("Reading", isDirectory: true)
        try FileManager.default.createDirectory(at: readingDirectory, withIntermediateDirectories: true)

        let protectedCopy = booksDirectory.appendingPathComponent("\(bookID).sealed")
        let readingCopy = readingDirectory.appendingPathComponent("\(bookID)-\(UUID().uuidString).pdf")

        if !forceRefresh, FileManager.default.fileExists(atPath: protectedCopy.path) {
            do {
                try await checkCachedBookAccess(bookID: bookID, token: token)
            } catch let error as LibraryError {
                try? FileManager.default.removeItem(at: protectedCopy)
                throw error
            } catch {
                // Continue with an unexpired cached loan when the device is offline.
                if assignedToClass {
                    try? FileManager.default.removeItem(at: protectedCopy)
                    throw LibraryError.message("Connect to the internet to verify your class assignment before reading.")
                }
            }

            let encryptionKey = try cacheEncryptionKey(userID: userID)
            do {
                let encrypted = try Data(contentsOf: protectedCopy)
                let sealedBox = try AES.GCM.SealedBox(combined: encrypted)
                let clearPDF = try AES.GCM.open(sealedBox, using: encryptionKey)
                try validateReadablePDF(clearPDF)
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
        try validateReadablePDF(clearPDF)
        guard let encrypted = try AES.GCM.seal(clearPDF, using: cacheEncryptionKey(userID: userID)).combined else {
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

    private func validateReadablePDF(_ data: Data) throws {
        guard let document = PDFDocument(data: data), document.pageCount > 0 else {
            throw LibraryError.message("This book file is damaged or cannot be opened. Please contact the publisher.")
        }
    }

    private func checkCachedBookAccess(bookID: Int, token: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("books/\(bookID)/content"))
        request.httpMethod = "HEAD"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 10

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw LibraryError.message("The server returned an unexpected response.")
        }
        if (200...299).contains(http.statusCode) { return }
        if http.statusCode == 401 || http.statusCode == 403 || http.statusCode == 404 {
            let message = (try? JSONDecoder().decode(APIError.self, from: data).error)
                ?? "This book is no longer available in your library."
            throw LibraryError.message(message)
        }
        throw URLError(.badServerResponse)
    }

    private func removeCachedContent(bookID: Int, userID: String) {
        let booksDirectory = cacheDirectory(userID: userID)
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

    private func saveLoanEntitlements(_ books: [Book], token: String) {
        let defaults = UserDefaults.standard
        let prefix = loanEntitlementPrefix(token: token)
        let activeKeys = Set(books.compactMap { book -> String? in
            guard let dueDate = book.loanDueDate else { return nil }
            let key = loanEntitlementKey(bookID: book.id, token: token)
            defaults.set(dueDate.timeIntervalSince1970, forKey: key)
            return key
        })
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) && !activeKeys.contains(key) {
            defaults.removeObject(forKey: key)
        }
    }

    private func loanEntitlementPrefix(token: String) -> String {
        let digest = SHA256.hash(data: Data(token.utf8)).map { String(format: "%02x", $0) }.joined()
        return "CellarS.LoanDueAt.\(digest)."
    }

    private func loanEntitlementKey(bookID: Int, token: String) -> String {
        loanEntitlementPrefix(token: token) + String(bookID)
    }

    func removeReadingCopy(at url: URL) {
        let cacheRoot = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
            .standardizedFileURL.path + "/"
        let standardizedURL = url.standardizedFileURL
        guard standardizedURL.path.hasPrefix(cacheRoot),
              standardizedURL.deletingLastPathComponent().lastPathComponent == "Reading",
              standardizedURL.pathExtension.lowercased() == "pdf" else {
            return
        }
        try? FileManager.default.removeItem(at: standardizedURL)
    }

    private func cacheEncryptionKey(userID: String) throws -> SymmetricKey {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: cacheKeychainService,
            kSecAttrAccount as String: "aes-256-key-\(userID)",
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
            kSecAttrAccount as String: "aes-256-key-\(userID)",
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: keyData
        ]
        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        if addStatus == errSecDuplicateItem {
            return try cacheEncryptionKey(userID: userID)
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
        for file in files where file.pathExtension.lowercased() == "sealed" {
            try? FileManager.default.removeItem(at: file)
        }
        let oldKey: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: cacheKeychainService,
            kSecAttrAccount as String: "aes-256-key"
        ]
        SecItemDelete(oldKey as CFDictionary)
    }

    private func cacheDirectory(userID: String) -> URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
            .appendingPathComponent(userID, isDirectory: true)
    }

    private func removeExpiredReadingFiles() {
        let booksDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
        guard let directories = try? FileManager.default.contentsOfDirectory(
            at: booksDirectory, includingPropertiesForKeys: nil
        ) else { return }
        let expiration = Date().addingTimeInterval(-60 * 60)
        for directory in directories {
            guard directory.lastPathComponent == "Reading" || Int(directory.lastPathComponent) != nil else { continue }
            let readingDirectory = directory.lastPathComponent == "Reading"
                ? directory : directory.appendingPathComponent("Reading", isDirectory: true)
            guard let files = try? FileManager.default.contentsOfDirectory(
                at: readingDirectory, includingPropertiesForKeys: [.contentModificationDateKey]
            ) else { continue }
            for file in files where file.pathExtension.lowercased() == "pdf" {
                let changed = (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
                    ?? .distantPast
                if changed < expiration {
                    try? FileManager.default.removeItem(at: file)
                }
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

    private func send(
        _ path: String,
        method: String,
        token: String?,
        queryItems: [URLQueryItem] = []
    ) async throws {
        guard let token, !token.isEmpty else {
            throw LibraryError.message("Sign in to manage your library.")
        }

        var url = baseURL.appendingPathComponent(path)
        if !queryItems.isEmpty,
           var components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            components.queryItems = queryItems
            if let queryURL = components.url { url = queryURL }
        }
        var request = URLRequest(url: url)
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
