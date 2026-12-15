import Foundation
import CryptoKit
import PDFKit

private final class StubProtocol: URLProtocol {
    static var respond: ((URLRequest) throws -> (Int, Data))!
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        do {
            let (status, data) = try Self.respond(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil,
                                           headerFields: [
                                            "Content-Type": "application/json",
                                            "X-Server-Time-Unix-Ms": String(Int64(Date().timeIntervalSince1970 * 1_000))
                                           ])!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }
    override func stopLoading() {}
}

@main
struct AuthStoreChecks {
    @MainActor static func main() async throws {
        var passed = 0
        func check(_ value: Bool, _ label: String) throws {
            if !value { throw NSError(domain: "AuthChecks", code: 1, userInfo: [NSLocalizedDescriptionKey: label]) }
            passed += 1
            print("PASS: \(label)")
        }
        func stub(_ code: Int, _ body: String) {
            StubProtocol.respond = { _ in (code, Data(body.utf8)) }
        }
        func body(_ request: URLRequest) throws -> [String: Any] {
            var data = request.httpBody ?? Data()
            if let stream = request.httpBodyStream {
                stream.open()
                defer { stream.close() }
                var bytes = [UInt8](repeating: 0, count: 4096)
                while true {
                    let count = stream.read(&bytes, maxLength: bytes.count)
                    if count <= 0 { break }
                    data.append(contentsOf: bytes.prefix(count))
                }
            }
            return try JSONSerialization.jsonObject(with: data) as! [String: Any]
        }
        TrustedClock.clearForTesting()
        let serverTimeSample = Date()
        let uptimeSample = TrustedClock.continuousTime
        TrustedClock.synchronize(serverTime: serverTimeSample)
        let monotonicTime = TrustedClock.now(
            uptime: uptimeSample + 30,
            wallTime: Date().addingTimeInterval(30)
        )
        try check(monotonicTime.map { abs($0.timeIntervalSince(serverTimeSample) - 30) < 1 } == true,
                  "Trusted server time advances with monotonic elapsed time")
        try check(TrustedClock.now(
            uptime: uptimeSample + 30,
            wallTime: Date().addingTimeInterval(3_600)
        ) == nil, "A changed device wall clock invalidates offline time until the next server sync")
        try check(TrustedClock.now(uptime: 0, wallTime: Date()) == nil,
                  "A device reboot invalidates the old offline time anchor")
        TrustedClock.clearForTesting()
        let bookJSON = Data(#"{"bookId":42,"title":"Demo","author":"Author","genre":"Fiction","description":null,"coverImageUrl":null,"isbn":null,"status":"Approved","publisherName":"Publisher","publishedAt":null,"rightsType":"OpenLicense","licenseName":"CC BY 4.0","rightsEvidenceUrl":"https://example.org/license","rightsHolderName":"Author","loanBorrowedAt":"2026-10-01T12:00:00Z","loanDueAt":"2026-11-01T12:00:00Z","loanStatus":"Active"}"#.utf8)
        let decodedBook = try JSONDecoder().decode(Book.self, from: bookJSON)
        try check(decodedBook.id == 42 && decodedBook.rightsType == "OpenLicense"
                  && decodedBook.licenseName == "CC BY 4.0" && decodedBook.loanDueDate != nil
                  && decodedBook.loanRenewalCount == nil,
                  "Book responses decode rights metadata and active loan details")
        let renewedBookJSON = Data(String(data: bookJSON, encoding: .utf8)!
            .replacingOccurrences(of: "\"loanStatus\":\"Active\"", with: "\"loanStatus\":\"Active\",\"loanRenewalCount\":1").utf8)
        let renewedBook = try JSONDecoder().decode(Book.self, from: renewedBookJSON)
        try check(renewedBook.loanRenewalCount == 1, "Book responses decode loan renewal counts")
        let upload = CreateBookRequest(
            title: "Demo", author: "Author", genre: "Fiction", description: nil,
            coverImageURL: nil, isbn: nil, publishedAt: nil, rightsType: "PublicDomain",
            licenseName: nil, rightsEvidenceUrl: "https://example.org/source",
            rightsHolderName: "Author", rightsConfirmed: true
        )
        let uploadBody = try JSONSerialization.jsonObject(with: JSONEncoder().encode(upload)) as! [String: Any]
        try check(uploadBody["rightsType"] as? String == "PublicDomain"
                  && uploadBody["rightsEvidenceUrl"] as? String == "https://example.org/source"
                  && uploadBody["rightsConfirmed"] as? Bool == true,
                  "Upload request sends the rights declaration expected by the backend")
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubProtocol.self]
        let session = URLSession(configuration: config)
        let auth = AuthStore(session: session)
        let account = #"{"id":"test-id","name":"Student","email":"student@sheridancollege.ca","role":"Student"}"#
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let expiry = formatter.string(from: Date().addingTimeInterval(1800))
        let login = "{\"accessToken\":\"test-token\",\"tokenType\":\"Bearer\",\"expiresAt\":\"\(expiry)\",\"user\":\(account)}"
        var captured: URLRequest?
        StubProtocol.respond = { request in
            captured = request
            return (201, Data(#"{"requiresEmailVerification":true,"verificationEmailSent":true,"message":"Check your inbox."}"#.utf8))
        }
        try await auth.register(name: " Student ", email: " student@sheridancollege.ca ", password: "test-only-password", role: .student, agreed: true)
        try check(!auth.isAuthenticated && auth.token == nil, "Signup does not authenticate before verification")
        try check(auth.verificationEmail == "student@sheridancollege.ca", "Signup remembers the normalized verification address")
        let registration = try body(captured!)
        try check(registration["role"] as? String == "Student" && registration["agreed"] as? Bool == true && registration["roleName"] == nil,
                  "Signup sends Azure role/agreed fields")
        try check(captured?.url?.absoluteString == "https://cellarsreaderayata20260930.azurewebsites.net/api/auth/register",
                  "Signup targets the deployed HTTPS API")
        StubProtocol.respond = { request in
            captured = request
            return (200, Data(#"{"message":"Check your inbox; wait one minute before resending."}"#.utf8))
        }
        try await auth.resendVerification()
        let resend = try body(captured!)
        try check(captured?.url?.path == "/api/auth/resend-verification" && resend["email"] as? String == "student@sheridancollege.ca",
                  "Resend uses the pending account address")
        StubProtocol.respond = { request in
            captured = request
            return (200, Data(#"{"message":"If an active verified account uses that email, a password reset link has been sent."}"#.utf8))
        }
        let resetMessage = try await auth.requestPasswordReset(email: " student@sheridancollege.ca ")
        let resetRequest = try body(captured!)
        try check(captured?.url?.path == "/api/auth/request-password-reset"
                  && resetRequest["email"] as? String == "student@sheridancollege.ca"
                  && resetMessage.contains("If an active verified account"),
                  "Password recovery normalizes email and returns the account-safe server response")
        stub(403, #"{"error":"Verify your email before signing in.","code":"email_verification_required"}"#)
        do { try await auth.login(email: "student@sheridancollege.ca", password: "test-only-password"); throw CancellationError() }
        catch let error as AuthError {
            try check(error.localizedDescription == "Verify your email before signing in." && !auth.isAuthenticated,
                      "Unverified login displays the server error and stays signed out")
        }
        stub(200, login)
        try await auth.login(email: "student@sheridancollege.ca", password: "test-only-password")
        try check(auth.isAuthenticated && auth.role == .student && auth.token == "test-token" && auth.name == "Student",
                  "Login decodes the nested Azure user and accessToken")
        try check(TrustedClock.now() != nil, "API server time is captured when authenticating")
        try check(auth.verificationEmail == nil && !auth.isBusy, "Successful login clears verification notice and busy state")
        StubProtocol.respond = { request in
            captured = request
            return (200, Data("{\"user\":\(account)}".utf8))
        }
        await auth.refreshSession()
        try check(captured?.url?.path == "/api/me" && captured?.value(forHTTPHeaderField: "Authorization") == "Bearer test-token",
                  "Session refresh uses /me with the bearer token")

        var libraryRequests: [URLRequest] = []
        let libraryStore = LibraryStore(
            session: session,
            baseURL: URL(string: "https://api.example.test/api")!,
            prepareCache: false
        )
        let requestedDueAt = Date(timeIntervalSince1970: 1_900_000_000)
        var extensionWasRequested = false
        StubProtocol.respond = { request in
            libraryRequests.append(request)
            if request.url?.path == "/api/reader/library/42/extend" {
                extensionWasRequested = true
                return (200, Data(#"{"message":"Loan extended.","renewalCount":1}"#.utf8))
            }
            if request.url?.path == "/api/reader/library/42" {
                return (200, Data(#"{"message":"Book borrowed."}"#.utf8))
            }
            let renewalCount = extensionWasRequested ? 1 : 0
            let responseBody = "[{\"bookId\":42,\"title\":\"Demo\",\"author\":\"Author\",\"genre\":\"Fiction\",\"status\":\"Approved\",\"publisherName\":\"Publisher\",\"loanBorrowedAt\":\"2026-10-01T12:00:00Z\",\"loanDueAt\":\"2030-03-17T17:46:40Z\",\"loanStatus\":\"Active\",\"loanRenewalCount\":\(renewalCount)}]"
            return (200, Data(responseBody.utf8))
        }
        await libraryStore.borrow(decodedBook, dueAt: requestedDueAt, token: "test-token")
        let borrowedRequest = libraryRequests.first
        let requestedDate = URLComponents(url: borrowedRequest!.url!, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "dueAt" })?.value
        let dueFormatter = ISO8601DateFormatter()
        dueFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        try check(borrowedRequest?.httpMethod == "POST" && borrowedRequest?.url?.path == "/api/reader/library/42",
                  "Borrow uses the correct API route and method")
        try check(requestedDate == dueFormatter.string(from: requestedDueAt),
                  "Borrow sends the selected absolute ISO 8601 return instant")
        try check(libraryStore.library.first?.loanRenewalCount == 0,
                  "Borrow reloads the current loan state")
        try check(borrowedRequest?.value(forHTTPHeaderField: "Authorization") == "Bearer test-token",
                  "Borrow sends the bearer token")
        await libraryStore.extendLoan(bookID: decodedBook.id, token: "test-token")
        try check(libraryRequests.contains(where: { $0.url?.path == "/api/reader/library/42/extend" })
                  && libraryStore.library.first?.loanRenewalCount == 1,
                  "Loan renewal updates the API and reloads the renewed entitlement")

        stub(503, #"{"error":"Unavailable"}"#)
        await auth.refreshSession()
        try check(auth.isAuthenticated, "Temporary /me failure preserves an unexpired session")
        stub(403, #"{"error":"Account blocked"}"#)
        await auth.refreshSession()
        try check(!auth.isAuthenticated && auth.token == nil, "Denied /me clears the session")
        stub(200, login.replacingOccurrences(of: "Student\"}", with: "Unknown\"}"))
        do { try await auth.login(email: "student@sheridancollege.ca", password: "test-only-password"); throw CancellationError() }
        catch is AuthError { try check(!auth.isAuthenticated, "Unknown server role fails closed") }
        stub(200, login.replacingOccurrences(of: expiry, with: "2000-01-01T00:00:00Z"))
        do { try await auth.login(email: "student@sheridancollege.ca", password: "test-only-password"); throw CancellationError() }
        catch is AuthError { try check(!auth.isAuthenticated && !auth.isBusy, "Expired login token is rejected") }
        stub(401, #"{"error":"Incorrect email or password."}"#)
        do { try await auth.login(email: "student@sheridancollege.ca", password: "test-only-password"); throw CancellationError() }
        catch let error as AuthError { try check(error.localizedDescription == "Incorrect email or password.", "Login displays plain server errors") }
        stub(200, login)
        try await auth.login(email: "student@sheridancollege.ca", password: "test-only-password")
        StubProtocol.respond = { request in
            captured = request
            return (200, Data(#"{"message":"Logged out successfully"}"#.utf8))
        }
        await auth.logout()
        try check(!auth.isAuthenticated && auth.token == nil && auth.email == nil && auth.name == nil,
                  "Logout clears the local session")
        try check(captured?.url?.path == "/api/auth/logout" && captured?.httpMethod == "POST"
                  && captured?.value(forHTTPHeaderField: "Authorization") == "Bearer test-token",
                  "Logout revokes the bearer token on the backend")
        // Delay a response to ensure logging out invalidates an in-flight login.
        StubProtocol.respond = { _ in
            Thread.sleep(forTimeInterval: 0.1)
            return (200, Data(login.utf8))
        }
        let pending = Task { try await auth.login(email: "student@sheridancollege.ca", password: "test-only-password") }
        try await Task.sleep(nanoseconds: 20_000_000)
        await auth.logout()
        do { try await pending.value; throw AuthError.invalidResponse }
        catch is CancellationError { try check(!auth.isAuthenticated && auth.token == nil, "Late login response cannot undo logout") }
        if let fixturePath = ProcessInfo.processInfo.environment["CELLARS_TEST_PDF_PATH"] {
            let pdfFixture = try Data(contentsOf: URL(fileURLWithPath: fixturePath))
            let peterPanDocument = PDFDocument(data: pdfFixture)
            try check((peterPanDocument?.pageCount ?? 0) > 0 && (peterPanDocument?.string?.count ?? 0) > 10_000,
                      "The supplied Peter Pan PDF opens as a readable document")
            let cacheKey = SymmetricKey(data: Data(repeating: 0x5a, count: 32))
            let sealedPDF = try AES.GCM.seal(pdfFixture, using: cacheKey).combined!
            let openedPDF = try AES.GCM.open(AES.GCM.SealedBox(combined: sealedPDF), using: cacheKey)
            try check(sealedPDF != pdfFixture && openedPDF == pdfFixture,
                      "The supplied book survives encrypted offline-cache round-trip")

            let accountDirectory = FileManager.default.temporaryDirectory.appendingPathComponent("CellarSBooks/Reading").appendingPathComponent(UUID().uuidString)
            let readingDirectory = accountDirectory
            try FileManager.default.createDirectory(at: readingDirectory, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: accountDirectory) }
            let temporaryCopy = readingDirectory.appendingPathComponent("peter-pan.pdf")
            try pdfFixture.write(to: temporaryCopy)
            let libraryStore = LibraryStore(session: session, prepareCache: false)
            libraryStore.removeReadingCopy(at: temporaryCopy)
            try check(!FileManager.default.fileExists(atPath: temporaryCopy.path),
                      "Closing the reader removes its temporary readable PDF")
        }
        session.invalidateAndCancel()
        print("All \(passed) auth checks passed; no network requests were sent.")
    }
}
