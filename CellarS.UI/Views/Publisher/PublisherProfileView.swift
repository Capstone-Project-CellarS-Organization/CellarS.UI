import SwiftUI

struct PublisherProfileView: View {
    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }
    @EnvironmentObject private var auth: AuthStore

    @State private var showLogoutConfirmation = false
    @State private var isLoggingOut = false

    @State private var companyName = ""
    @State private var websiteURL = ""
    @State private var isSaving = false
    @State private var message: String?
    @State private var error: String?

    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)

                    Text(auth.name ?? "Your account")
                        .readerFont(.title2)

                    Text(auth.email ?? "")
                        .readerFont(.subheadline)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            }
            .listRowBackground(Color.clear)

            Section("Publisher profile") {
                TextField(
                    "Publisher or imprint name",
                    text: $companyName
                )
                .textInputAutocapitalization(.words)

                TextField(
                    "Website (optional, HTTPS)",
                    text: $websiteURL
                )
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
                .autocorrectionDisabled()

                Text(
                    "Your reader account stays available. This profile adds publishing tools to the same sign-in."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }

            if let message {
                Text(message)
                    .foregroundStyle(.green)
            }

            if let error {
                Text(error)
                    .foregroundStyle(.red)
            }

            Section {
                Button(
                    isSaving ? "Saving…" : "Save publisher profile"
                ) {
                    Task {
                        await save()
                    }
                }
                .disabled(
                    isSaving
                    || companyName.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty
                )

                if auth.isPublisherProfile && auth.role == .reader {
                    Button("Open publisher workspace") {
                        auth.openPublisherWorkspace()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Return to reader experience") {
                        auth.openReaderWorkspace()
                    }
                }
            }

            Section {
                LogoutButton {
                    showLogoutConfirmation = true
                }
                .disabled(isLoggingOut)
            }
        }
        .scrollContentBackground(.hidden)
        .background(themeBackground.ignoresSafeArea())
        .navigationTitle("Profile")
        .disabled(isLoggingOut)
        .confirmationDialog(
            "Log out of CellarS?",
            isPresented: $showLogoutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Log Out", role: .destructive) {
                guard !isLoggingOut else { return }

                isLoggingOut = true

                Task {
                    await auth.logout()
                    isLoggingOut = false
                }
            }

            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You will need to sign in again.")
        }
        .task {
            await auth.loadPublisherProfile()
            companyName = auth.publisherCompanyName
            websiteURL = auth.publisherWebsiteURL
        }
    }

    @MainActor
    private func save() async {
        isSaving = true
        defer { isSaving = false }

        do {
            try await auth.savePublisherProfile(
                companyName: companyName,
                websiteURL: websiteURL
            )

            message =
                "Publisher profile saved. Your reader account and library remain unchanged."
            error = nil
        } catch let caughtError {
            message = nil
            error = caughtError.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        PublisherProfileView()
    }
    .environmentObject(AuthStore())
}
