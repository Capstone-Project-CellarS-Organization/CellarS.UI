import SwiftUI

struct VerificationNotice: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var error: String?
    let onReturnToSignIn: (() -> Void)?

    init(onReturnToSignIn: (() -> Void)? = nil) {
        self.onReturnToSignIn = onReturnToSignIn
    }

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "envelope.badge")
                .font(.system(size: 40))
                .foregroundStyle(.blue)
                .accessibilityHidden(true)
            Text("Verify your email")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            Text(auth.verificationMessage ?? "Verify your email before signing in.")
                .font(.body)
                .multilineTextAlignment(.center)
            if let email = auth.verificationEmail {
                Text(email)
                    .font(.body.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .textSelection(.enabled)
            }
            if APIConfiguration.isLocalDevelopmentEndpoint {
                Text("This local Development backend logs verification links instead of sending email.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button("Resend verification email") {
                Task {
                    do {
                        try await auth.resendVerification()
                        error = nil
                    } catch { self.error = error.localizedDescription }
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(auth.isBusy)
            if let error { InlineError(error) }
            if let onReturnToSignIn {
                Button("Return to sign in", action: onReturnToSignIn)
                    .buttonStyle(.bordered)
            }
        }
        .padding(24)
        .frame(maxWidth: 460)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.08), radius: 16, y: 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
