//
//  LoginView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI
import AuthenticationServices
import CryptoKit
import UIKit

struct LoginView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthStore

    @Binding var showSignUp: Bool

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @State private var error: String?
    @State private var showPasswordReset = false
    @State private var showGoogleConsent = false
    @State private var googleError: String?

    private var themeBackground: Color { colorScheme == .dark ? .black : Color(hex: 0xB7F9F5) }
    private var brandColor: Color { colorScheme == .dark ? Color(hex: 0xB7F9F5) : Color(hex: 0x164B60) }
    private var fieldBackground: Color { colorScheme == .dark ? Color(white: 0.16) : .white }

    var body: some View {
        ZStack {
            themeBackground
                .ignoresSafeArea(edges: .all)

            ScrollView {
            VStack(spacing: 18) {

                VStack(spacing: 8) {
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                }

                VStack(spacing: 6) {
                    Text("Welcome back!")
                        .font(.title2.bold())
                    Text("Your next chapter starts here.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(brandColor)
                .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Email address")
                        .font(.subheadline.bold())

                    TextField("Enter your email", text: $email)
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 50)
                        .background(fieldBackground)
                        .cornerRadius(12)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .autocorrectionDisabled()
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Password")
                        .font(.subheadline.bold())

                    HStack {
                        Group {
                            if showPassword {
                                TextField("Enter your password", text: $password)
                            } else {
                                SecureField("Enter your password", text: $password)
                            }
                        }
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 50)
                        .background(fieldBackground)
                        .cornerRadius(12)

                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                .frame(width: 44, height: 44)
                                .accessibilityLabel(showPassword ? "Hide password" : "Show password")
                                .foregroundStyle(brandColor)
                        }
                    }
                }
                .padding(.horizontal)

                Button("Forgot your password?") {
                    showPasswordReset = true
                }
                    .font(.footnote)
                    .foregroundStyle(brandColor)
                    .padding(.top, 2)

                HStack(spacing: 4) {
                    Text("Don't have an account?")

                    Button("Sign up") {
                        withAnimation {
                            showSignUp = true
                        }
                    }
                }

                if let error {
                    InlineError(error)
                }

                if auth.verificationEmail != nil {
                    VerificationNotice()
                }

                Button {
                    Task {
                        do {
                            try await auth.login(email: email, password: password)
                            password = ""
                            error = nil
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                } label: {
                    Text(auth.isBusy ? "Please wait…" : "Log In")
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 50)
                        .background(brandColor)
                        .foregroundStyle(colorScheme == .dark ? Color.black : Color.white)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
                .padding(.top, 10)
                .disabled(auth.isBusy)

                Button {
                    googleError = nil
                    showGoogleConsent = true
                } label: {
                    Label("Continue with Google", systemImage: "g.circle.fill")
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 50)
                }
                .buttonStyle(.plain)
                .foregroundStyle(brandColor)
                .background(fieldBackground, in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
                .disabled(auth.isBusy)

                if let googleError {
                    InlineError(googleError)
                }


            }
            .padding(.horizontal, 12)
            .padding(.vertical, 24)
            .frame(maxWidth: 500)
            .frame(maxWidth: .infinity)
            .foregroundStyle(Color.primary)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .sheet(isPresented: $showPasswordReset) {
            PasswordResetSheet()
                .environmentObject(auth)
        }
        .alert(
            "Continue with Google",
            isPresented: $showGoogleConsent
        ) {
            Button("Agree and continue") {
                Task {
                    await signInWithGoogle()
                }
            }

            Button("Cancel", role: .cancel) {}
        } message: {
            Text(
                "Continuing confirms that you agree to the CellarS Terms and Privacy Policy. New Google accounts are created as Reader accounts."
            )
        }
    }
}

#Preview {
    @Previewable @State var showSignUp: Bool = false
    LoginView(showSignUp: $showSignUp)
}

extension LoginView {
    @MainActor
    fileprivate func signInWithGoogle() async {
        guard let clientID = Bundle.main.object(forInfoDictionaryKey: "GoogleOAuthClientID") as? String,
              let callbackScheme = Bundle.main.object(forInfoDictionaryKey: "GoogleOAuthCallbackScheme") as? String,
              !clientID.isEmpty, !callbackScheme.isEmpty else {
            googleError = "Google sign-in needs the iOS OAuth client ID and callback scheme configured in the app target."
            return
        }

        do {
            let credential = try await GoogleOAuthClient().authenticate(clientID: clientID, callbackScheme: callbackScheme)
            try await auth.loginWithGoogle(idToken: credential.idToken, nonce: credential.nonce, agreed: true)
            googleError = nil
        } catch let failure as ASWebAuthenticationSessionError
            where failure.code == .canceledLogin {
            googleError = nil
        } catch {
            googleError = error.localizedDescription
        }
    }
}

private struct PasswordResetSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var message: String?
    @State private var error: String?
    @State private var isSending = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Reset your password") {
                    Text("Enter the email address for your account. If it can be recovered, CellarS will email a reset link.")
                    TextField("Email address", text: $email)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()
                }
                if let message { Text(message).foregroundStyle(.secondary) }
                if let error { Text(error).foregroundStyle(.red) }
                Section {
                    Button(isSending ? "Sending…" : "Send reset link") {
                        Task { await sendResetLink() }
                    }
                    .disabled(isSending || message != nil)
                }
            }
            .scrollContentBackground(.hidden)
            .background((colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)).ignoresSafeArea())
            .navigationTitle("Account recovery")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(message == nil ? "Cancel" : "Done") { dismiss() }
                }
            }
        }
    }

    @MainActor
    private func sendResetLink() async {
        isSending = true
        defer { isSending = false }
        do {
            message = try await auth.requestPasswordReset(email: email)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct GoogleOAuthCredential {
    let idToken: String
    let nonce: String
}

@MainActor
private final class GoogleOAuthClient: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var session: ASWebAuthenticationSession?

    func authenticate(clientID: String, callbackScheme: String) async throws -> GoogleOAuthCredential {
        let state = Self.randomURLSafeString()
        let nonce = Self.randomURLSafeString()
        let verifier = Self.randomURLSafeString() + Self.randomURLSafeString()
        let challenge = Self.base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
        let redirectURI = "\(callbackScheme):/oauth2redirect"

        var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "openid email profile"),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "nonce", value: nonce),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "prompt", value: "select_account")
        ]
        guard let authorizationURL = components.url else { throw AuthError.invalidResponse }

        let authorizationCode: String = try await withCheckedThrowingContinuation { continuation in
            let authSession = ASWebAuthenticationSession(url: authorizationURL, callbackURLScheme: callbackScheme) { [weak self] callbackURL, error in
                self?.session = nil
                if let error { continuation.resume(throwing: error); return }
                guard let callbackURL,
                      let callback = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
                      callback.queryItems?.first(where: { $0.name == "state" })?.value == state,
                      let code = callback.queryItems?.first(where: { $0.name == "code" })?.value else {
                    continuation.resume(throwing: AuthError.server("Google sign-in returned an invalid response."))
                    return
                }
                continuation.resume(returning: code)
            }
            authSession.presentationContextProvider = self
            authSession.prefersEphemeralWebBrowserSession = true
            session = authSession
            if !authSession.start() {
                session = nil
                continuation.resume(throwing: AuthError.server("Google sign-in could not be started."))
            }
        }

        var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "code", value: authorizationCode),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "code_verifier", value: verifier)
        ]
        request.httpBody = form.percentEncodedQuery?.data(using: .utf8)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let tokens = try? JSONDecoder().decode(GoogleTokenResponse.self, from: data),
              !tokens.idToken.isEmpty else {
            throw AuthError.server("Google could not complete sign-in. Check the iOS OAuth client configuration and try again.")
        }
        return GoogleOAuthCredential(idToken: tokens.idToken, nonce: nonce)
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? UIWindow()
    }

    private static func randomURLSafeString() -> String {
        base64URL(Data((0..<32).map { _ in UInt8.random(in: 0...255) }))
    }

    private static func base64URL<D: DataProtocol>(_ data: D) -> String {
        Data(data).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

private struct GoogleTokenResponse: Decodable {
    let idToken: String
    enum CodingKeys: String, CodingKey { case idToken = "id_token" }
}
