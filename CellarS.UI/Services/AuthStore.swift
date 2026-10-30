import Foundation
import Combine

enum AuthError: Error, LocalizedError {
    case invalidResponse
    case server(String)
    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "The server returned an unexpected response. Please try again."
        case .server(let message): return message
        }
    }
}

enum APIConfiguration {
    private static let defaultBaseURL = "https://cellarsreaderayata20260930.azurewebsites.net/api"
    static let baseURL = URL(
        string: ProcessInfo.processInfo.environment["CELLARS_API_BASE_URL"] ?? defaultBaseURL
    )!

    static var isLocalDevelopmentEndpoint: Bool {
        guard let host = baseURL.host?.lowercased() else { return false }
        return host == "localhost" || host == "127.0.0.1" || host == "::1"
    }
}

struct AuthUserDTO: Decodable {
    let id: String
    let name: String
    let email: String
    let role: UserRole
    let useDyslexicFont: Bool?
}
private struct LoginResponse: Decodable {
    let accessToken: String
    let tokenType: String
    let expiresAt: String
    let user: AuthUserDTO
}
private struct RegistrationResponse: Decodable {
    let requiresEmailVerification: Bool
    let verificationEmailSent: Bool?
    let message: String
}
private struct MeResponse: Decodable { let user: AuthUserDTO }
private struct MessageResponse: Decodable { let message: String }
private struct ErrorResponse: Decodable { let error: String; let code: String? }

@MainActor
final class AuthStore: ObservableObject {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var token: String?
    @Published private(set) var email: String?
    @Published private(set) var userID: String?
    @Published private(set) var name: String?
    @Published private(set) var role: UserRole = .reader
    @Published private(set) var useDyslexicFont = false
    @Published private(set) var isSavingFontPreference = false
    @Published private(set) var fontPreferenceError: String?
    @Published private(set) var isBusy = false
    @Published private(set) var verificationEmail: String?
    @Published private(set) var verificationMessage: String?
    private let baseURL: URL
    private let session: URLSession
    private var expiresAt: Date?
    private var expiryTask: Task<Void, Never>?
    private var generation = UUID()
    private var sessionGeneration = UUID()

    // Tokens stay in memory. Closing the app requires a fresh sign-in
    init(session: URLSession = .shared, baseURL: URL = APIConfiguration.baseURL) {
        self.session = session
        self.baseURL = baseURL
    }

    func register(name: String, email: String, password: String, role: UserRole, agreed: Bool) async throws {
        guard !isBusy else { throw AuthError.server("Please wait for the current request to finish.") }
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !email.isEmpty, !password.isEmpty else {
            throw AuthError.server("Please fill in all fields.")
        }
        guard agreed else { throw AuthError.server("You must agree to the terms.") }
        guard role == .reader || role == .student else {
            throw AuthError.server("Registration is currently available for Reader or Student.")
        }
        isBusy = true
        defer { isBusy = false }
        struct Body: Encodable {
            let name: String; let email: String; let password: String; let role: String; let agreed: Bool
        }
        let response: RegistrationResponse = try await send("auth/register", body:
            Body(name: name, email: email, password: password, role: role.rawValue, agreed: agreed))
        guard response.requiresEmailVerification else { throw AuthError.invalidResponse }
        verificationEmail = email
        verificationMessage = APIConfiguration.isLocalDevelopmentEndpoint
            ? "Your local account was created. Use the verification link in the backend log."
            : response.message
        // A registration response never authenticates the user
    }

    func login(email: String, password: String) async throws {
        guard !isBusy else { throw AuthError.server("Please wait for the current request to finish.") }
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty, !password.isEmpty else { throw AuthError.server("Please fill in all fields.") }
        isBusy = true
        defer { isBusy = false }
        let attempt = generation
        struct Body: Encodable { let email: String; let password: String }
        let response: LoginResponse = try await send("auth/login", body:
            Body(email: email, password: password), loginEmail: email)
        guard attempt == generation else { throw CancellationError() }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard response.tokenType.caseInsensitiveCompare("Bearer") == .orderedSame,
              !response.accessToken.isEmpty,
              let expiry = formatter.date(from: response.expiresAt) ?? ISO8601DateFormatter().date(from: response.expiresAt),
              expiry > Date() else { throw AuthError.invalidResponse }
        let authenticatedGeneration = UUID()
        generation = authenticatedGeneration
        sessionGeneration = UUID()
        token = response.accessToken
        expiresAt = expiry
        apply(response.user)
        verificationEmail = nil
        verificationMessage = nil
        isAuthenticated = true
        expiryTask?.cancel()
        let delay = expiry.timeIntervalSinceNow
        expiryTask = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: UInt64(max(0, delay) * 1_000_000_000)) }
            catch { return }
            guard let self, self.generation == authenticatedGeneration else { return }
            self.resetState()
        }
    }

    func resendVerification() async throws {
        guard !isBusy, let verificationEmail else { return }
        isBusy = true
        defer { isBusy = false }
        struct Body: Encodable { let email: String }
        let response: MessageResponse = try await send("auth/resend-verification", body: Body(email: verificationEmail))
        verificationMessage = APIConfiguration.isLocalDevelopmentEndpoint
            ? "The verification link was written to the backend log; no email was sent."
            : response.message
    }

    func refreshSession() async {
        guard let token, let expiresAt else { return }
        guard expiresAt > Date() else { resetState(); return }
        let current = generation
        var request = URLRequest(url: baseURL.appendingPathComponent("me"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 30
        do {
            let (data, response) = try await session.data(for: request)
            guard current == generation, let http = response as? HTTPURLResponse else { return }
            if http.statusCode == 401 || http.statusCode == 403 { resetState(); return }
            guard http.statusCode == 200 else { return }
            guard let result = try? JSONDecoder().decode(MeResponse.self, from: data) else { resetState(); return }
            apply(result.user)
        } catch { /* Keep an unexpired session during temporary network failures. */ }
    }

    func logout() async {
        guard let token else {
            resetState()
            return
        }
        resetState()
        var request = URLRequest(url: baseURL.appendingPathComponent("auth/logout"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        do { _ = try await session.data(for: request) }
        catch { /* Local sign-out remains complete if the server is unavailable. */ }
    }

    private func send<Body: Encodable, Response: Decodable>(
        _ path: String, body: Body, loginEmail: String? = nil
    ) async throws -> Response {
        let requestGeneration = generation
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 60
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await session.data(for: request)
        guard requestGeneration == generation else { throw CancellationError() }
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            let failure = try? JSONDecoder().decode(ErrorResponse.self, from: data)
            if failure?.code == "email_verification_required", let loginEmail {
                verificationEmail = loginEmail
                verificationMessage = failure?.error
            }
            throw AuthError.server(failure?.error ?? "Request failed. Please try again.")
        }
        do { return try JSONDecoder().decode(Response.self, from: data) }
        catch { throw AuthError.invalidResponse }
    }

    private func apply(_ user: AuthUserDTO) {
        name = user.name
        email = user.email
        role = user.role
        userID = user.id
        useDyslexicFont = user.role == .reader && (user.useDyslexicFont ?? false)
    }
    private func resetState() {
        generation = UUID()
        sessionGeneration = UUID()
        expiryTask?.cancel()
        expiryTask = nil
        expiresAt = nil
        token = nil
        email = nil
        userID = nil
        name = nil
        role = .reader
        isAuthenticated = false
        useDyslexicFont = false
        isSavingFontPreference = false
        fontPreferenceError = nil
        verificationEmail = nil
        verificationMessage = nil
    }

    func setDyslexicFont(_ enabled: Bool) async {
        guard isAuthenticated, role == .reader, let token,
              !isSavingFontPreference, enabled != useDyslexicFont else { return }
        struct Preferences: Codable { let useDyslexicFont: Bool }

        let requestSession = sessionGeneration
        let previous = useDyslexicFont
        useDyslexicFont = enabled
        isSavingFontPreference = true
        fontPreferenceError = nil
        defer {
            if sessionGeneration == requestSession { isSavingFontPreference = false }
        }

        do {
            var request = URLRequest(url: baseURL.appendingPathComponent("readers/me/preferences"))
            request.httpMethod = "PUT"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.httpBody = try JSONEncoder().encode(Preferences(useDyslexicFont: enabled))
            let (data, response) = try await session.data(for: request)
            guard sessionGeneration == requestSession else { return }
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw AuthError.server("Unable to save your font preference.")
            }
            useDyslexicFont = try JSONDecoder().decode(Preferences.self, from: data).useDyslexicFont
        } catch {
            guard sessionGeneration == requestSession else { return }
            useDyslexicFont = previous
            fontPreferenceError = "Your font preference could not be saved. Check your connection and try again."
        }
    }
}
