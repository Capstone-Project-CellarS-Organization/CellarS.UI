//
//  SettingsView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-10-26.
//

//import SwiftUI

/*struct SettingsView: View {

 //for now this is empty because it has not been discussed but the implementation I am thinking of going for should contain:
    /*
     1.)Payment Information/ subscription plan
     2.)an option to disable or delete the account
     3.)account summary?
     4.)preferences for text fonts etc.
     5.)notifications enabling/ disabling

     */
}*/

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var auth: AuthStore

    @Environment(\.dismiss) private var dismiss
    @AppStorage("cellars.appearance") private var selection = 0
    @AppStorage("cellars.interfaceTextSize") private var interfaceTextSize = 1.0
    @State private var showLogoutConfirmation = false

    @Environment(\.colorScheme) private var colorScheme

    private var isDark: Bool { colorScheme == .dark }
    private var pageBackground: Color { isDark ? .black : Color(hex: 0xB7F9F5) }
    private var cardBackground: Color { isDark ? Color(red: 0.15, green: 0.15, blue: 0.15) : .white }
    private var primaryText: Color { isDark ? .white : .black }

    
    @State private var preferredGenres = ""
    @State private var isLoadingGenres = false
    @State private var isSavingGenres = false
    @State private var genresMessage: String?
    @State private var genresError: String?
    
    var body: some View {
        ZStack {
            pageBackground
                .ignoresSafeArea()

            VStack {
                ScrollView {

                    // Appearance
                    VStack {
                        Text("Appearance")
                            .font(.title2)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Picker(selection: $selection, label: Text("Appearance")) {
                            Text("Automatic").tag(0)
                            Text("Light").tag(1)
                            Text("Dark").tag(2)
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Discovery interests").font(.title2)
                        Text("Add genres separated by commas. CellarS uses these interests to rank available books for you.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        TextField("Fantasy, history, science", text: $preferredGenres, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .lineLimit(2...4)
                        if isLoadingGenres { ProgressView("Loading interests…") }
                        if let genresMessage { Text(genresMessage).foregroundStyle(.green) }
                        if let genresError { Text(genresError).foregroundStyle(.red) }
                        Button(isSavingGenres ? "Saving…" : "Save interests") {
                            Task { await saveGenres() }
                        }
                        .disabled(isLoadingGenres || isSavingGenres)
                    }
                    .padding()
                    
                    // Font options
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Interface font")
                            .readerFont(.title2)

                        Picker(
                            "Font",
                            selection: Binding(
                                get: { auth.fontPreference },
                                set: { choice in
                                    Task {
                                        await auth.setFontPreference(choice)
                                    }
                                }
                            )
                        ) {
                            ForEach(ReaderFontChoice.allCases) { choice in
                                Text(choice.title)
                                    .tag(choice)
                            }
                        }
                        .pickerStyle(.menu)
                        .disabled(auth.isSavingFontPreference)
                        .accessibilityHint(
                            "Saves your selected font to your reader account."
                        )

                        Text("Your choice is restored when you sign in.")
                            .readerFont(.footnote)
                            .foregroundStyle(.secondary)

                        Text("The quick brown fox jumps over the lazy dog. 0123456789")
                            .readerFont(.body)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 12)
                            )

                        Text("Fonts inside PDF pages remain unchanged.")
                            .readerFont(.footnote)
                            .foregroundStyle(.secondary)

                        if auth.isSavingFontPreference {
                            ProgressView("Saving font preference…")
                        }

                        if let error = auth.fontPreferenceError {
                            Text(error)
                                .readerFont(.footnote)
                                .foregroundStyle(.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding()

                    // Text size
                    VStack {
                        Text("Text Size")
                            .font(.title2)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Slider(value: $interfaceTextSize, in: 0.8...1.4, step: 0.05) {

                        } minimumValueLabel: {
                            Text("T")
                        } maximumValueLabel: {
                            Text("T")
                                .font(.title)
                        }
                    }
                    .padding()

                    // Other settings
                    VStack {
                        Text("Other settings")
                            .font(.title2)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        VStack {

                            Button(action: {

                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.down")
                                        .font(.headline)
                                    Text("My Download")
                                        .font(.headline)
                                }
                                .foregroundStyle(primaryText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(cardBackground)

                            Button(action: {

                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "text.page.badge.magnifyingglass")
                                        .font(.headline)
                                    Text("Reader's Guide")
                                        .font(.headline)
                                }
                                .foregroundStyle(primaryText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(cardBackground)

                            Button(action: {

                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "questionmark.circle.dashed")
                                        .font(.headline)
                                    Text("Frequently Asked Questions")
                                        .font(.headline)
                                }
                                .foregroundStyle(primaryText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(cardBackground)

                            Button(action: {

                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "icloud.and.arrow.up")
                                        .font(.headline)
                                    Text("Cloud Sync")
                                        .font(.headline)
                                }
                                .foregroundStyle(primaryText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(cardBackground)

                            Button(action: {
                                showLogoutConfirmation = true
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                        .font(.headline)
                                    Text("Log Out")
                                        .font(.headline)
                                }
                                .foregroundStyle(primaryText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(cardBackground)
                        }
                    }
                    .padding()
                }
            }
            .padding(25)
        }
        .foregroundStyle(primaryText)
        // Apply the saved display preferences to this presented Settings screen too.
        .preferredColorScheme(CellarSDisplayPreferences.colorScheme(for: selection))
        .dynamicTypeSize(CellarSDisplayPreferences.dynamicTypeSize(for: interfaceTextSize))
        .tint(isDark ? Color(hex: 0xB7F9F5) : Color(hex: 0x164B60))
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("Back to Profile")
            }
        }
        .confirmationDialog("Log out of CellarS?", isPresented: $showLogoutConfirmation, titleVisibility: .visible) {
            Button("Log Out", role: .destructive) { Task { await auth.logout() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You will need to sign in again.")
        }
        .task { await loadGenres() }
    }

    @MainActor
    private func loadGenres() async {
        guard auth.role == .reader, let token = auth.token else { return }
        isLoadingGenres = true
        defer { isLoadingGenres = false }
        do {
            var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent("readers/me/preferences"))
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw AuthError.server("Your discovery interests could not be loaded.")
            }
            preferredGenres = try JSONDecoder().decode(PreferencesResponse.self, from: data).preferredGenres ?? ""
            genresError = nil
        } catch { genresError = error.localizedDescription }
    }

    @MainActor
    private func saveGenres() async {
        guard let token = auth.token else { return }
        isSavingGenres = true
        defer { isSavingGenres = false }
        struct Payload: Encodable { let preferredGenres: String }
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent("readers/me/preferences"))
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONEncoder().encode(Payload(preferredGenres: preferredGenres))
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            guard (200...299).contains(http.statusCode) else {
                throw AuthError.server((try? JSONDecoder().decode(PreferencesError.self, from: data).error)
                    ?? "Your discovery interests could not be saved.")
            }
            preferredGenres = try JSONDecoder().decode(PreferencesResponse.self, from: data).preferredGenres ?? ""
            genresMessage = "Your interests are saved. Personalized lists will use them the next time you explore."
            genresError = nil
        } catch { genresMessage = nil; genresError = error.localizedDescription }
    }
}

private struct PreferencesResponse: Decodable { let preferredGenres: String? }
private struct PreferencesError: Decodable { let error: String }

#Preview {
    SettingsView()
        .environmentObject(AuthStore())
}
