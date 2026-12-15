import SwiftUI

struct VerificationNotice: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var error: String?

    var body: some View {
        VStack(spacing: 8) {
            Text(auth.verificationMessage ?? "Verify your email before signing in.")
                .font(.footnote)
                .multilineTextAlignment(.center)

            if let email = auth.verificationEmail {
                Text(email)
                    .font(.footnote.bold())
            }

            Button("Resend verification email") {
                Task {
                    do {
                        try await auth.resendVerification()
                        error = nil
                    } catch {
                        self.error = error.localizedDescription
                    }
                }
            }
            .disabled(auth.isBusy)

            if let error {
                InlineError(error)
            }
        }
        .padding(.horizontal)
    }
}
