import Foundation
import Combine

enum AuthError: Error, LocalizedError {
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server returned an unexpected response. Please try again."
        case .server(let message):
            return message
        }
    }
}

struct AuthUserDTO: Decodable {
    let id: String
    let name: String
    let email: String
    let role: UserRole
    let useDyslexicFont: Bool?
    let fontPreference: String?
}

private struct LoginResponse: Decodable {
    let accessToken: String
    let tokenType: String
    let expiresAt: String
    let user: AuthUserDTO
}

private struct RegistrationResponse: Decodable {
    let requiresEmailVerification: Bool?
    let message: String?
    let accessToken: String?
    let tokenType: String?
    let expiresAt: String?
    let user: AuthUserDTO?
}

enum APIConfiguration {
#if DEBUG
    private static let defaultBaseURL = "https://cellarsreaderayata20260930.azurewebsites.net/api"
#else
    private static let defaultBaseURL = "https://cellarsreaderayata20260930.azurewebsites.net/api"
#endif

    static let baseURL = URL(
        string: ProcessInfo.processInfo.environment["CELLARS_API_BASE_URL"] ?? defaultBaseURL
    )!
    
    static let aiBaseURL: URL = {
        guard let value = ProcessInfo.processInfo.environment[
            "CELLARS_AI_BASE_URL"
        ],
        let url = URL(string: value),
        url.scheme == "https",
        url.host != nil else {
            return baseURL
        }

        return url
    }()
}

private struct MeResponse: Decodable {
    let user: AuthUserDTO
}

private struct MessageResponse: Decodable {
    let message: String
}

private struct ErrorResponse: Decodable {
    let error: String
    let code: String?
}

@MainActor
final class AuthStore: ObservableObject {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var token: String?
    @Published private(set) var email: String?
    @Published private(set) var userID: String?
    @Published private(set) var name: String?
    @Published private(set) var role: UserRole = .reader
    @Published private(set) var isBusy = false
    @Published private(set) var verificationEmail: String?
    @Published private(set) var verificationMessage: String?
    @Published private(set) var fontPreference: ReaderFontChoice = .system

    var useDyslexicFont: Bool {
        fontPreference == .openDyslexic
    }
    @Published private(set) var isSavingFontPreference = false
    @Published private(set) var fontPreferenceError: String?

    private let baseURL: URL
    private let session: URLSession
    private var expiresAt: Date?
    private var expiryTask: Task<Void, Never>?
    private var generation = UUID()
    private var fontPreferenceRevision = 0

    // Tokens stay in memory. Closing the app requires a fresh sign-in.
    init(
        session: URLSession = .shared,
        baseURL: URL = APIConfiguration.baseURL
    ) {
        self.session = session
        self.baseURL = baseURL
    }

    func register(
        name: String,
        email: String,
        password: String,
        role: UserRole,
        agreed: Bool
    ) async throws {
        guard !isBusy else {
            throw AuthError.server("Please wait for the current request to finish.")
        }

        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !name.isEmpty, !email.isEmpty, !password.isEmpty else {
            throw AuthError.server("Please fill in all fields.")
        }

        guard agreed else {
            throw AuthError.server("You must agree to the terms.")
        }

        guard role == .reader
                || role == .student
                || role == .publisher else {
            throw AuthError.server(
                "Registration is available for Reader, Student, or Publisher."
            )
        }

        isBusy = true
        defer { isBusy = false }

        struct Body: Encodable {
            let name: String
            let email: String
            let password: String
            let role: String
            let agreed: Bool
        }

        let response: RegistrationResponse = try await send(
            "auth/register",
            body: Body(
                name: name,
                email: email,
                password: password,
                role: role.rawValue,
                agreed: agreed
            )
        )

        if response.requiresEmailVerification == true {
            guard let message = response.message else {
                throw AuthError.invalidResponse
            }
            verificationEmail = email
            verificationMessage = message
            return
        }

        guard
            let accessToken = response.accessToken,
            let tokenType = response.tokenType,
            let expiresAt = response.expiresAt,
            let user = response.user
        else {
            throw AuthError.invalidResponse
        }

        try acceptSession(
            LoginResponse(
                accessToken: accessToken,
                tokenType: tokenType,
                expiresAt: expiresAt,
                user: user
            )
        )
    }

    func login(email: String, password: String) async throws {
        guard !isBusy else {
            throw AuthError.server("Please wait for the current request to finish.")
        }

        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !email.isEmpty, !password.isEmpty else {
            throw AuthError.server("Please fill in all fields.")
        }

        isBusy = true
        defer { isBusy = false }

        let attempt = generation

        struct Body: Encodable {
            let email: String
            let password: String
        }

        let response: LoginResponse = try await send(
            "auth/login",
            body: Body(email: email, password: password),
            loginEmail: email
        )

        guard attempt == generation else {
            throw CancellationError()
        }

        try acceptSession(response)
    }

    func resendVerification() async throws {
        guard !isBusy, let verificationEmail else {
            return
        }

        isBusy = true
        defer { isBusy = false }

        struct Body: Encodable {
            let email: String
        }

        let response: MessageResponse = try await send(
            "auth/resend-verification",
            body: Body(email: verificationEmail)
        )

        verificationMessage = response.message
    }

    func refreshSession() async {
        guard let token, let expiresAt else {
            return
        }

        guard expiresAt > Date() else {
            resetState()
            return
        }

        let current = generation
        let currentFontRevision = fontPreferenceRevision

        var request = URLRequest(
            url: baseURL.appendingPathComponent("me")
        )

        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )

        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 30

        do {
            let (data, response) = try await session.data(for: request)

            guard
                current == generation,
                let http = response as? HTTPURLResponse
            else {
                return
            }

            if http.statusCode == 401 || http.statusCode == 403 {
                resetState()
                return
            }

            guard http.statusCode == 200 else {
                return
            }

            guard
                let result = try? JSONDecoder().decode(
                    MeResponse.self,
                    from: data
                )
            else {
                resetState()
                return
            }

            guard !isSavingFontPreference,
                  currentFontRevision == fontPreferenceRevision else {
                return
            }

            apply(result.user)
        } catch {
            // Keep an unexpired session during temporary network failures.
        }
    }

    func logout() async {
        resetState()
    }

    private func send<Body: Encodable, Response: Decodable>(
        _ path: String,
        body: Body,
        loginEmail: String? = nil
    ) async throws -> Response {
        let requestGeneration = generation

        var request = URLRequest(
            url: baseURL.appendingPathComponent(path)
        )

        request.httpMethod = "POST"
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 60
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await session.data(for: request)

        guard requestGeneration == generation else {
            throw CancellationError()
        }

        guard let http = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }

        guard (200...299).contains(http.statusCode) else {
            let failure = try? JSONDecoder().decode(
                ErrorResponse.self,
                from: data
            )

            if
                failure?.code == "email_verification_required",
                let loginEmail
            {
                verificationEmail = loginEmail
                verificationMessage = failure?.error
            }

            throw AuthError.server(
                failure?.error ?? "Request failed. Please try again."
            )
        }

        do {
            return try JSONDecoder().decode(
                Response.self,
                from: data
            )
        } catch {
            throw AuthError.invalidResponse
        }
    }

    private func acceptSession(_ response: LoginResponse) throws {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        guard
            response.tokenType.caseInsensitiveCompare("Bearer") == .orderedSame,
            !response.accessToken.isEmpty,
            let expiry =
                formatter.date(from: response.expiresAt)
                ?? ISO8601DateFormatter().date(from: response.expiresAt),
            expiry > Date()
        else {
            throw AuthError.invalidResponse
        }

        let authenticatedGeneration = UUID()
        generation = authenticatedGeneration
        token = response.accessToken
        expiresAt = expiry
        apply(response.user)
        verificationEmail = nil
        verificationMessage = nil
        isAuthenticated = true

        expiryTask?.cancel()
        let delay = min(expiry.timeIntervalSinceNow, 30 * 60)
        expiryTask = Task { [weak self] in
            do {
                try await Task.sleep(
                    nanoseconds: UInt64(max(0, delay) * 1_000_000_000)
                )
            } catch {
                return
            }

            guard let self, self.generation == authenticatedGeneration else {
                return
            }
            self.resetState()
        }
    }

    private func apply(_ user: AuthUserDTO) {
        userID = user.id
        name = user.name
        email = user.email
        role = user.role

        if user.role == .reader {
            fontPreference = user.fontPreference
                .flatMap(ReaderFontChoice.init(rawValue:))
                ?? ((user.useDyslexicFont ?? false)
                    ? .openDyslexic
                    : .system)
        } else {
            fontPreference = .system
        }
    }

    func setDyslexicFont(_ enabled: Bool) async {
        await setFontPreference(
            enabled ? .openDyslexic : .system
        )
    }

    func setFontPreference(_ choice: ReaderFontChoice) async {
        guard isAuthenticated,
              role == .reader,
              let token,
              !isSavingFontPreference,
              choice != fontPreference else {
            return
        }

        struct Preferences: Codable {
            let fontPreference: ReaderFontChoice
        }

        let currentGeneration = generation
        let previousValue = fontPreference

        fontPreferenceRevision += 1
        fontPreference = choice
        isSavingFontPreference = true
        fontPreferenceError = nil

        defer {
            if generation == currentGeneration {
                fontPreferenceRevision += 1
                isSavingFontPreference = false
            }
        }

        do {
            let url = baseURL.appendingPathComponent(
                "readers/me/preferences"
            )

            var request = URLRequest(url: url)
            request.httpMethod = "PUT"
            request.timeoutInterval = 15
            request.cachePolicy = .reloadIgnoringLocalCacheData

            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type"
            )

            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )

            request.httpBody = try JSONEncoder().encode(
                Preferences(fontPreference: choice)
            )

            let (data, response) = try await session.data(
                for: request
            )

            guard generation == currentGeneration else {
                return
            }

            guard let http = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }

            guard (200...299).contains(http.statusCode) else {
                throw AuthError.server(
                    "Saving the font preference failed: HTTP \(http.statusCode)."
                )
            }

            let saved = try JSONDecoder().decode(
                Preferences.self,
                from: data
            )

            fontPreference = saved.fontPreference
        } catch {
            // Ignore responses belonging to a session that ended.
            guard generation == currentGeneration else {
                return
            }

            fontPreference = previousValue
            fontPreferenceError =
                "Your font preference could not be saved. "
                + "Your previous font has been restored. "
                + "Please try again."
        }
    }

    private func resetState() {
        generation = UUID()

        fontPreference = .system
        isSavingFontPreference = false
        fontPreferenceError = nil

        expiryTask?.cancel()
        expiryTask = nil
        expiresAt = nil

        token = nil
        email = nil
        userID = nil
        name = nil
        role = .reader

        isAuthenticated = false

        verificationEmail = nil
        verificationMessage = nil
    }
}
