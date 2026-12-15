import SwiftUI

struct AccountLogoutView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var showLogoutConfirmation = false
    @State private var isLoggingOut = false

    let roleTitle: String

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)

                    VStack(spacing: 8) {
                        Text(auth.name ?? roleTitle)
                            .readerFont(.title2)

                        Text(auth.email ?? "")
                            .readerFont(.subheadline)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)

                        Text(roleTitle)
                            .readerFont(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)

                    LogoutButton {
                        showLogoutConfirmation = true
                    }
                    .disabled(isLoggingOut)
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(24)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Profile")
            .confirmationDialog(
                "Log out of CellarS?",
                isPresented: $showLogoutConfirmation,
                titleVisibility: .visible
            ) {
                Button("Log Out", role: .destructive) {
                    isLoggingOut = true

                    Task {
                        await auth.logout()
                        isLoggingOut = false
                    }
                }

                Button("Cancel", role: .cancel) { }
            } message: {
                Text("You will need to sign in again.")
            }
        }
    }
}
