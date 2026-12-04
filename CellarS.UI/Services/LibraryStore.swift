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

    private let baseURL: URL
    private let session: URLSession
    private let cacheKeychainService = "com.cellars.ui.book-cache"
    private let entitlementKeychainService = "com.cellars.ui.loan-entitlement"
    private var lastServerTime: Date?
    private var lastServerUptime: TimeInterval?

    private struct OfflineEntitlement: Codable {
        let dueAt: TimeInterval
        let serverTime: TimeInterval
        let uptimeAtSync: TimeInterval
    }

    init(session: URLSession = .shared, baseURL: URL = APIConfiguration.baseURL, prepareCache: Bool = true) {
        self.session = session
        self.baseURL = baseURL
        guard prepareCache else { return }
        for key in UserDefaults.standard.dictionaryRepresentation().keys where key.hasPrefix("CellarS.LoanDueAt.") {
            UserDefaults.standard.removeObject(forKey: key)
        }
        removeLegacyPlaintextCache()
        removeExpiredReadingFiles()
    }

    func load(
        token: String?,
        userID: String? = nil,
        includePersonalLibrary: Bool = true,
        offlineBookID: Int? = nil
    ) async {
        guard let token, !token.isEmpty else {
            errorMessage = "Sign in to browse your library."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            books = try await request("books", token: token)

            if includePersonalLibrary {
                library = try await request(
                    "reader/library",
                    token: token
                )

                if let userID {
                    saveLoanEntitlements(
                        library,
                        userID: userID
                    )
                }
            } else {
                library = []
            }

            errorMessage = nil
        } catch is CancellationError {
            return
        } catch let error as URLError
            where error.code == .cancelled {
            return
        } catch let error as URLError {
            guard !Task.isCancelled else { return }

            let connectionUnavailable = [
                URLError.Code.notConnectedToInternet,
                .networkConnectionLost,
                .timedOut,
                .cannotConnectToHost,
                .cannotFindHost,
                .dnsLookupFailed
            ].contains(error.code)

            if connectionUnavailable,
               let userID,
               let offlineBookID,
               canReadOffline(
                   bookID: offlineBookID,
                   userID: userID
               ) {
                // This book remains readable from its saved download.
                errorMessage = nil
            } else {
                errorMessage = error.localizedDescription
            }
        } catch {
            guard !Task.isCancelled else { return }

            // Keep genuine server and permission errors visible.
            errorMessage = error.localizedDescription
        }
    }

    func borrow(_ book: Book, dueAt: Date? = nil, token: String?, userID: String? = nil) async {
        do {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let query = dueAt.map { [URLQueryItem(name: "dueAt", value: formatter.string(from: $0))] } ?? []
            try await send("reader/library/\(book.id)", method: "POST", token: token, queryItems: query)
            if let token {
                library = try await request("reader/library", token: token)
                if let userID { saveLoanEntitlements(library, userID: userID) }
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
            if let userID { deleteOfflineEntitlement(bookID: book.id, userID: userID) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @discardableResult
    func extendLoan(bookID: Int, token: String?, userID: String? = nil) async -> Bool {
        errorMessage = nil
        do {
            try await send("reader/library/\(bookID)/extend", method: "POST", token: token)
            if let token {
                library = try await request("reader/library", token: token)
                if let userID { saveLoanEntitlements(library, userID: userID) }
            }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func downloadContent(bookID: Int, userID: String, token: String, forceRefresh: Bool = false, assignedToClass: Bool = false) async throws -> URL {
        guard let numericID = Int(userID), numericID > 0 else {
            throw LibraryError.message(
                "The reader account could not be identified."
            )
        }
        
        var usingOfflineLoan = false
        
        if !assignedToClass {
            do {
                let currentLoans: [Book] = try await request(
                    "reader/library",
                    token: token,
                    timeout: 5
                )
                library = currentLoans
                saveLoanEntitlements(currentLoans, userID: userID)
                guard currentLoans.contains(where: { $0.id == bookID && $0.loanDueDate != nil }) else {
                    removeCachedContent(bookID: bookID, userID: userID)
                    deleteOfflineEntitlement(bookID: bookID, userID: userID)
                    throw LibraryError.message("This book is not currently on loan to your account.")
                }
            } catch let error as URLError
                where isConnectionUnavailable(error) {
                try Task.checkCancellation()

                usingOfflineLoan = true

                guard remainingLoanSeconds(
                    bookID: bookID,
                    userID: userID
                ) > 0 else {
                    removeCachedContent(
                        bookID: bookID,
                        userID: userID
                    )

                    throw LibraryError.message(
                        "Connect to the internet to verify this loan, or renew it after reconnecting."
                    )
                }
            }
            guard remainingLoanSeconds(bookID: bookID, userID: userID) > 0 else {
                removeCachedContent(bookID: bookID, userID: userID)
                throw LibraryError.message("This loan has expired. Borrow the book again to continue reading.")
            }
        }

        let booksDirectory = cacheDirectory(userID: userID)
        let readingDirectory = temporaryReadingRoot().appendingPathComponent(userID, isDirectory: true)
        try FileManager.default.createDirectory(at: readingDirectory, withIntermediateDirectories: true)

        let protectedCopy = booksDirectory.appendingPathComponent("\(bookID).sealed")
        let readingCopy = readingDirectory.appendingPathComponent("\(bookID)-\(UUID().uuidString).pdf")

        if !forceRefresh, FileManager.default.fileExists(atPath: protectedCopy.path) {
            if !usingOfflineLoan {
                do {
                    try await checkCachedBookAccess(
                        bookID: bookID,
                        token: token
                    )
                } catch let error as LibraryError {
                    try? FileManager.default.removeItem(at: protectedCopy)
                    throw error
                } catch let error as URLError
                    where isConnectionUnavailable(error) {
                    try Task.checkCancellation()

                    if assignedToClass {
                        throw LibraryError.message(
                            "Connect to the internet to verify your class assignment before reading."
                        )
                    }

                    usingOfflineLoan = true
                }
            }

            try Task.checkCancellation()

            let encryptionKey = try cacheEncryptionKey(userID: userID)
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
        
        guard !usingOfflineLoan else {
            throw LibraryError.message(
                "The saved copy could not be opened. Reconnect and download this book again."
            )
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
        guard let encrypted = try AES.GCM.seal(clearPDF, using: cacheEncryptionKey(userID: userID)).combined else {
            throw LibraryError.message("The book could not be protected for offline reading.")
        }
        try encrypted.write(to: protectedCopy, options: .atomic)
        try? FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.complete],
            ofItemAtPath: protectedCopy.path
        )
        try writeReadingCopy(clearPDF, to: readingCopy)
        return readingCopy
    }

    private func checkCachedBookAccess(bookID: Int, token: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("books/\(bookID)/content"))
        request.httpMethod = "HEAD"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 5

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

        let readingDirectory = temporaryReadingRoot().appendingPathComponent(userID, isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: readingDirectory,
            includingPropertiesForKeys: nil
        ) else { return }
        for file in files where file.lastPathComponent.hasPrefix("\(bookID)-") && file.pathExtension == "pdf" {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func saveLoanEntitlements(_ books: [Book], userID: String) {
        guard let serverTime = lastServerTime?.timeIntervalSince1970,
              let uptime = lastServerUptime else { return }
        let activeAccounts = Set(books.compactMap { book in
            book.loanDueDate == nil ? nil : entitlementAccount(bookID: book.id, userID: userID)
        })
        let lookup: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: entitlementKeychainService,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll
        ]
        var storedItems: CFTypeRef?
        if SecItemCopyMatching(lookup as CFDictionary, &storedItems) == errSecSuccess,
           let items = storedItems as? [[String: Any]] {
            let prefix = "\(userID)-"
            for item in items {
                guard let account = item[kSecAttrAccount as String] as? String,
                      account.hasPrefix(prefix), !activeAccounts.contains(account) else { continue }
                deleteOfflineEntitlement(account: account)
            }
        }
        for book in books {
            guard let dueAt = book.loanDueDate?.timeIntervalSince1970 else { continue }
            saveOfflineEntitlement(
                OfflineEntitlement(dueAt: dueAt, serverTime: serverTime, uptimeAtSync: uptime),
                bookID: book.id,
                userID: userID
            )
        }
    }
    
    func canReadOffline(bookID: Int, userID: String) -> Bool {
        guard bookID > 0,
              let numericUserID = Int(userID),
              numericUserID > 0,
              remainingLoanSeconds(
                  bookID: bookID,
                  userID: userID
              ) > 0 else {
            return false
        }

        let file = cacheDirectory(userID: userID)
            .appendingPathComponent("\(bookID).sealed")

        return FileManager.default.fileExists(atPath: file.path)
    }

    func remainingLoanSeconds(bookID: Int, userID: String) -> TimeInterval {
        guard let entitlement = loadOfflineEntitlement(bookID: bookID, userID: userID),
              let trustedNow = trustedTime(for: entitlement) else { return 0 }
        return max(0, entitlement.dueAt - trustedNow)
    }

    private func trustedTime(for entitlement: OfflineEntitlement) -> TimeInterval? {
        let nowUptime = ProcessInfo.processInfo.systemUptime
        guard nowUptime >= entitlement.uptimeAtSync else { return nil }
        return entitlement.serverTime + nowUptime - entitlement.uptimeAtSync
    }

    private func entitlementAccount(bookID: Int, userID: String) -> String {
        "\(userID)-\(bookID)"
    }

    private func loadOfflineEntitlement(bookID: Int, userID: String) -> OfflineEntitlement? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: entitlementKeychainService,
            kSecAttrAccount as String: entitlementAccount(bookID: bookID, userID: userID),
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(OfflineEntitlement.self, from: data)
    }

    private func saveOfflineEntitlement(_ entitlement: OfflineEntitlement, bookID: Int, userID: String) {
        guard let data = try? JSONEncoder().encode(entitlement) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: entitlementKeychainService,
            kSecAttrAccount as String: entitlementAccount(bookID: bookID, userID: userID)
        ]
        let update = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecItemNotFound {
            var add = query
            add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            add[kSecValueData as String] = data
            SecItemAdd(add as CFDictionary, nil)
        }
    }

    private func deleteOfflineEntitlement(bookID: Int, userID: String) {
        deleteOfflineEntitlement(account: entitlementAccount(bookID: bookID, userID: userID))
    }

    private func deleteOfflineEntitlement(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: entitlementKeychainService,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }

    func removeReadingCopy(at url: URL) {
        guard url.isFileURL else { return }

        let file = url
            .resolvingSymlinksInPath()
            .standardizedFileURL

        guard file.pathExtension.lowercased() == "pdf" else {
            return
        }

        let cacheRoot = FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        )[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
            .resolvingSymlinksInPath()
            .standardizedFileURL

        let tempRoot = temporaryReadingRoot()
            .resolvingSymlinksInPath()
            .standardizedFileURL

        let parent = file.deletingLastPathComponent()
        let grandparent = parent.deletingLastPathComponent()

        let isLegacyReadingCopy =
            parent.lastPathComponent == "Reading" &&
            (Int(grandparent.lastPathComponent) ?? 0) > 0 &&
            grandparent.deletingLastPathComponent().path == cacheRoot.path

        let isTemporaryReadingCopy =
            (Int(parent.lastPathComponent) ?? 0) > 0 &&
            grandparent.path == tempRoot.path

        guard isLegacyReadingCopy || isTemporaryReadingCopy else {
            return
        }

        try? FileManager.default.removeItem(at: file)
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

        var keyData = Data(count: 32)
        let randomStatus = keyData.withUnsafeMutableBytes { bytes in
            guard let address = bytes.baseAddress else { return errSecParam }
            return SecRandomCopyBytes(kSecRandomDefault, bytes.count, address)
        }
        guard randomStatus == errSecSuccess else {
            throw LibraryError.message("The protected book cache key could not be generated.")
        }
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: cacheKeychainService,
            kSecAttrAccount as String: "aes-256-key-\(userID)",
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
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
            [.protectionKey: FileProtectionType.complete],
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
        let oldKey: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: cacheKeychainService,
            kSecAttrAccount as String: "aes-256-key"
        ]
        SecItemDelete(oldKey as CFDictionary)
    }

    private func cacheDirectory(userID: String) -> URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
            .appendingPathComponent(userID, isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        var protectedDirectory = directory
        try? protectedDirectory.setResourceValues(resourceValues)
        let oldDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CellarSBooks", isDirectory: true)
            .appendingPathComponent(userID, isDirectory: true)
        if let oldFiles = try? FileManager.default.contentsOfDirectory(at: oldDirectory, includingPropertiesForKeys: nil) {
            for file in oldFiles where file.pathExtension.lowercased() == "sealed" {
                let destination = directory.appendingPathComponent(file.lastPathComponent)
                if !FileManager.default.fileExists(atPath: destination.path) {
                    try? FileManager.default.moveItem(at: file, to: destination)
                }
            }
        }
        return directory
    }

    private func temporaryReadingRoot() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("CellarSBooks/Reading", isDirectory: true)
    }

    private func removeExpiredReadingFiles() {
        let roots = [
            FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("CellarSBooks", isDirectory: true),
            temporaryReadingRoot()
        ]
        for root in roots {
            guard let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { continue }
            for case let file as URL in files where file.pathExtension.lowercased() == "pdf" {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    private func request<Response: Decodable>(
        _ path: String,
        token: String,
        timeout: TimeInterval = 60
    ) async throws -> Response {
        var request = URLRequest(
            url: baseURL.appendingPathComponent(path)
        )
        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = timeout

        let (data, response) = try await session.data(for: request)

        captureServerTime(from: response)
        try check(response, data: data)

        return try JSONDecoder().decode(Response.self, from: data)
    }
    
    private func isConnectionUnavailable(_ error: URLError) -> Bool {
        [
            URLError.Code.notConnectedToInternet,
            .networkConnectionLost,
            .timedOut,
            .cannotConnectToHost,
            .cannotFindHost,
            .dnsLookupFailed
        ].contains(error.code)
    }

    private func captureServerTime(from response: URLResponse) {
        TrustedClock.synchronize(from: response)
        guard let http = response as? HTTPURLResponse else { return }
        if let millis = http.value(forHTTPHeaderField: "X-Server-Time-Unix-Ms").flatMap(Double.init), millis.isFinite {
            lastServerTime = Date(timeIntervalSince1970: millis / 1000)
            lastServerUptime = ProcessInfo.processInfo.systemUptime
            return
        }
        let value = http.value(forHTTPHeaderField: "X-CellarS-Server-Time-Utc")
            ?? http.value(forHTTPHeaderField: "Date")
        guard let value else { return }
        let fractionalISO = ISO8601DateFormatter()
        fractionalISO.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let standardISO = ISO8601DateFormatter()
        let parsed = fractionalISO.date(from: value)
            ?? standardISO.date(from: value)
            ?? Self.httpDateFormatter.date(from: value)
        guard let parsed else { return }
        lastServerTime = parsed
        lastServerUptime = ProcessInfo.processInfo.systemUptime
    }

    private static let httpDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss z"
        return formatter
    }()

    private func send(_ path: String, method: String, token: String?, queryItems: [URLQueryItem] = []) async throws {
        guard let token, !token.isEmpty else {
            throw LibraryError.message("Sign in to manage your library.")
        }

        var request = URLRequest(url: baseURL.appendingPathComponent(path).appending(queryItems: queryItems))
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
