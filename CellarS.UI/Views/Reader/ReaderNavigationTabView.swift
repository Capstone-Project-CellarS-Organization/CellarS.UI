//
//  TabView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct ReaderNavigationTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
            }
            Tab("Explore", systemImage: "safari") {
                ExploreView()
            }
            Tab("Browse", systemImage: "book.closed") {
                BrowseBooksView()
            }
            Tab("Publish", systemImage: "square.and.pencil") {
                ReaderPublishingWorkspaceView()
            }
            Tab("Profile", systemImage: "person") {
                ProfileView()
            }
        }
    }
}

private struct ReaderPublishingWorkspaceView: View {
    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }

    @State private var section = PublishingSection.upload
    @EnvironmentObject private var auth: AuthStore
    @State private var profile: PublisherProfileDTO?
    @State private var companyName = ""
    @State private var websiteURL = ""
    @State private var isLoading = true
    @State private var loadFailed = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    private let profileURL = APIConfiguration.baseURL.appendingPathComponent("publisher/me")

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading publisher profile…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if loadFailed {
                NavigationStack {
                    ContentUnavailableView {
                        Label("Publisher profile unavailable", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(errorMessage ?? "Check your connection and try again.")
                    } actions: {
                        Button("Try again") {
                            isLoading = true
                            Task { await loadProfile() }
                        }
                    }
                    .navigationTitle("Publish")
                }
            } else if profile == nil {
                publisherSetup
            } else {
                publisherWorkspace
            }
        }
        .background(themeBackground.ignoresSafeArea())
        .task { await loadProfile() }
    }

    private var publishingPicker: some View {
        Picker("Publishing", selection: $section) {
            Text("New book")
                .tag(PublishingSection.upload)

            Text("My submissions")
                .tag(PublishingSection.submissions)

            Text("Profile")
                .tag(PublishingSection.profile)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(themeBackground)
    }

    private var publisherWorkspace: some View {
        Group {
            switch section {
            case .upload:
                PublisherUploadView(
                    workspaceHeader: AnyView(publishingPicker)
                )

            case .submissions:
                PubllisherBooksRepositoryView(
                    workspaceHeader: AnyView(publishingPicker)
                )

            case .profile:
                publisherProfile
            }
        }
    }

    private var publisherProfile: some View {
        NavigationStack {
            Form {
                Section("Publisher details") {
                    TextField("Publisher or display name", text: $companyName)
                        .textContentType(.organizationName)
                    TextField("Website (optional, https://…)", text: $websiteURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                }
                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(.red) }
                }
                Section {
                    Button {
                        Task { await createProfile() }
                    } label: {
                        if isSaving { ProgressView() }
                        else { Text("Save publisher profile").frame(maxWidth: .infinity) }
                    }
                    .disabled(isSaving || companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .scrollContentBackground(.hidden)
            .background(themeBackground.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) {
                publishingPicker
            }
            .navigationTitle("Publisher profile")
        }
    }

    private var publisherSetup: some View {
        NavigationStack {
            Form {
                Section("Become a publisher") {
                    Text("Create a publisher profile to submit books for review. Your Reader account and library stay available after you opt in.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    TextField("Publisher or display name", text: $companyName)
                        .textContentType(.organizationName)
                    TextField("Website (optional, https://…)", text: $websiteURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                }
                if let errorMessage {
                    Section { Text(errorMessage).foregroundStyle(.red) }
                }
                Section {
                    Button {
                        Task { await createProfile() }
                    } label: {
                        if isSaving { ProgressView() }
                        else { Text("Create publisher profile").frame(maxWidth: .infinity) }
                    }
                    .disabled(isSaving || companyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .scrollContentBackground(.hidden)
            .background(themeBackground.ignoresSafeArea())
            .navigationTitle("Publish")
        }
    }

    @MainActor
    private func loadProfile() async {
        guard let token = auth.token else {
            isLoading = false
            loadFailed = true
            errorMessage = "Sign in again to load your publisher profile."
            return
        }
        defer { isLoading = false }
        do {
            var request = URLRequest(url: profileURL)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            TrustedClock.synchronize(from: response)
            try validateProfileResponse(response, data: data)
            let result = try JSONDecoder().decode(PublisherProfileStateDTO.self, from: data)
            profile = result.profile
            loadFailed = false
            companyName = result.profile?.companyName ?? ""
            websiteURL = result.profile?.websiteUrl ?? ""
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            profile = nil
            loadFailed = true
        }
    }

    @MainActor
    private func createProfile() async {
        guard let token = auth.token else {
            errorMessage = "Sign in again to create a publisher profile."
            return
        }
        let trimmedName = companyName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedWebsite = websiteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedWebsite.isEmpty,
           let url = URL(string: trimmedWebsite), url.scheme?.lowercased() != "https" {
            errorMessage = "Enter a website that starts with https://."
            return
        }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            var request = URLRequest(url: profileURL)
            request.httpMethod = "PUT"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.httpBody = try JSONEncoder().encode(SavePublisherProfileDTO(
                companyName: trimmedName,
                websiteUrl: trimmedWebsite.isEmpty ? nil : trimmedWebsite
            ))
            let (data, response) = try await URLSession.shared.data(for: request)
            TrustedClock.synchronize(from: response)
            try validateProfileResponse(response, data: data)
            profile = try JSONDecoder().decode(PublisherProfileStateDTO.self, from: data).profile
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func validateProfileResponse(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            let failure = try? JSONDecoder().decode(PublisherProfileErrorDTO.self, from: data)
            throw AuthError.server(failure?.error ?? "Unable to load your publisher profile.")
        }
    }

    private enum PublishingSection {
        case upload
        case submissions
        case profile
    }
}

private struct PublisherProfileDTO: Decodable {
    let companyName: String?
    let websiteUrl: String?
}

private struct PublisherProfileStateDTO: Decodable {
    let isPublisher: Bool
    let profile: PublisherProfileDTO?
}

private struct SavePublisherProfileDTO: Encodable {
    let companyName: String
    let websiteUrl: String?
}

private struct PublisherProfileErrorDTO: Decodable {
    let error: String
}
