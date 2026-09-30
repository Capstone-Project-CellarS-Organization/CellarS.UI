import Foundation

private final class StubProtocol: URLProtocol {
    static var respond: ((URLRequest) throws -> (Int, Data))!
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        do {
            let (status, data) = try Self.respond(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil,
                                           headerFields: ["Content-Type": "application/json"])!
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
        try check(captured?.url?.absoluteString == "https://cellarsapi1728-hgh9g2hqb7cfa2bg.canadacentral-01.azurewebsites.net/api/auth/register",
                  "Signup targets the deployed HTTPS API")
        StubProtocol.respond = { request in
            captured = request
            return (200, Data(#"{"message":"Check your inbox; wait one minute before resending."}"#.utf8))
        }
        try await auth.resendVerification()
        let resend = try body(captured!)
        try check(captured?.url?.path == "/api/auth/resend-verification" && resend["email"] as? String == "student@sheridancollege.ca",
                  "Resend uses the pending account address")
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
        try check(auth.verificationEmail == nil && !auth.isBusy, "Successful login clears verification notice and busy state")
        StubProtocol.respond = { request in
            captured = request
            return (200, Data("{\"user\":\(account)}".utf8))
        }
        await auth.refreshSession()
        try check(captured?.url?.path == "/api/me" && captured?.value(forHTTPHeaderField: "Authorization") == "Bearer test-token",
                  "Session refresh uses /me with the bearer token")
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
        StubProtocol.respond = { _ in fatalError("Logout must not call an unavailable endpoint") }
        await auth.logout()
        try check(!auth.isAuthenticated && auth.token == nil && auth.email == nil && auth.name == nil,
                  "Logout clears session locally without a nonexistent logout API")
        StubProtocol.respond = { _ in
            Thread.sleep(forTimeInterval: 0.1)
            return (200, Data(login.utf8))
        }
        let pending = Task { try await auth.login(email: "student@sheridancollege.ca", password: "test-only-password") }
        try await Task.sleep(nanoseconds: 20_000_000)
        await auth.logout()
        do { try await pending.value; throw AuthError.invalidResponse }
        catch is CancellationError { try check(!auth.isAuthenticated && auth.token == nil, "Late login response cannot undo logout") }
        session.invalidateAndCancel()
        print("All \(passed) auth checks passed; no network requests were sent.")
    }
}
