//
//  ExploreView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//
//  Explore books by genre, search the catalog, and open book details.
//

import SwiftUI
import UIKit

// MARK: - Explore Page

struct ExploreView: View {
    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @StateObject private var recommendations = RecommendationStore()
    @State private var searchText = ""
    @State private var selectedGenre: String?
    @State private var showingNotInterested = false

    private let accent = Color(red: 0.12, green: 0.70, blue: 0.64)

    private var approvedBooks: [Book] {
        libraryStore.books.filter { $0.status.caseInsensitiveCompare("Approved") == .orderedSame }
    }

    private var genres: [String] {
        Array(Set(approvedBooks.map(\.genre).filter { !$0.isEmpty }))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private var matchingBooks: [Book] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return approvedBooks.filter { book in
            let matchesGenre = selectedGenre == nil || book.genre == selectedGenre
            let matchesSearch = query.isEmpty
                || book.title.localizedCaseInsensitiveContains(query)
                || book.author.localizedCaseInsensitiveContains(query)
                || book.genre.localizedCaseInsensitiveContains(query)
            return matchesGenre && matchesSearch
        }
    }

    private var isFiltering: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || selectedGenre != nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    introduction
                    searchField
                    
                    NavigationLink {
                        SmartDiscoveryView()
                    } label: {
                        Label("Search by meaning", systemImage: "sparkles")
                    }
                    .buttonStyle(.bordered)
                    
                    NavigationLink {
                        AdvancedDiscoveryView()
                    } label: {
                        Label(
                            "Explore by mood or interests",
                            systemImage: "sparkles.rectangle.stack"
                        )
                    }
                    .buttonStyle(.bordered)

                    recommendationControls

                    if libraryStore.isLoading && libraryStore.books.isEmpty {
                        ProgressView("Loading books...")
                            .frame(maxWidth: .infinity, minHeight: 180)
                    } else if let error = libraryStore.errorMessage,
                              libraryStore.books.isEmpty {
                        errorState(error)
                    } else if isFiltering {
                        filteredResults
                    } else if approvedBooks.isEmpty {
                        emptyState
                    } else {
                        recommendationSections
                        categoriesSection
                        discoverSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 40) // Keep the last book above the floating tab bar.
            }
            .background(themeBackground.ignoresSafeArea())
            .navigationTitle("Explore")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable {
                await loadExplore()
            }
            .task(id: auth.token) {
                await loadExplore()
            }
        }
        .sheet(isPresented: $showingNotInterested) {
            DismissedRecommendationsView(store: recommendations)
                .environmentObject(auth)
        }
    }
    
    private var recommendationControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                showingNotInterested = true
            } label: {
                Label(
                    "Not interested books",
                    systemImage: "line.3.horizontal.decrease.circle"
                )
            }

            if let bookID = recommendations.lastDismissedBookID {
                HStack {
                    Text("Book marked not interested.")

                    Spacer()

                    Button("Undo") {
                        Task {
                            await recommendations.restore(
                                bookID,
                                token: auth.token
                            )
                        }
                    }
                    .disabled(recommendations.isSaving)
                }
            }

            if let message = recommendations.actionNotice {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if let error = recommendations.dismissError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
    }

    // MARK: - Header and Search

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Find your next great read")
                .font(.title2.bold())
                .foregroundStyle(.primary)

            Text("Explore books and discover stories by category.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(accent)

            TextField("Search books, authors, or genres", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityLabel("Search books")

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func loadExplore() async {
        async let catalog: Void = libraryStore.load(
            token: auth.token,
            includePersonalLibrary: false
        )

        async let suggestions: Void = recommendations.load(
            token: auth.token
        )

        _ = await (catalog, suggestions)
    }

    @ViewBuilder
    private var recommendationSections: some View {
        VStack(alignment: .leading, spacing: 14) {
            ExploreSectionHeading(
                title: "Recommended for You",
                icon: "sparkles"
            )

            if recommendations.isLoading && recommendations.feed == nil {
                ProgressView("Finding books for you…")
            }

            if let error = recommendations.errorMessage {
                Text(error)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button("Retry recommendations") {
                    Task {
                        await recommendations.load(token: auth.token)
                    }
                }
                .buttonStyle(.bordered)
            }

            if let feed = recommendations.feed {
                Text(
                    feed.personalized
                    ? "Based on your borrowing history and preferred genres."
                    : "Explore available books. Borrowing books helps personalize these suggestions."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if feed.recommended.isEmpty {
                    Text(
                        "No new suggestions right now. You can still browse the catalog below."
                    )
                    .foregroundStyle(.secondary)
                }

                ForEach(feed.recommended) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        NavigationLink {
                            BookDetailView(book: item.book)
                        } label: {
                            ExploreBookRow(book: item.book)
                        }
                        .buttonStyle(.plain)

                        Text(item.reason)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Button {
                            Task {
                                await recommendations.dismiss(
                                    item.id,
                                    token: auth.token
                                )
                            }
                        } label: {
                            Label(
                                recommendations.dismissing.contains(item.id)
                                    ? "Saving…"
                                    : "Not interested",
                                systemImage: "hand.thumbsdown"
                            )
                            .font(.subheadline)
                            .frame(minHeight: 44)
                        }
                        .disabled(recommendations.isSaving)
                        .accessibilityLabel(
                            "Not interested in \(item.book.title)"
                        )
                    }
                }
            }
        }

        if let feed = recommendations.feed {
            if !feed.popular.isEmpty {
                recommendationShelf(
                    "Popular This Month",
                    icon: "chart.bar.fill",
                    books: feed.popular
                )
            }

            if !feed.recent.isEmpty {
                recommendationShelf(
                    "Recently Added",
                    icon: "clock",
                    books: feed.recent
                )
            }
        }
    }

    private func recommendationShelf(
        _ title: String,
        icon: String,
        books: [Book]
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ExploreSectionHeading(title: title, icon: icon)

            ForEach(books) { book in
                NavigationLink {
                    BookDetailView(book: book)
                } label: {
                    ExploreBookRow(book: book)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Categories

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ExploreSectionHeading(title: "Browse Categories", icon: "square.grid.2x2.fill")

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                spacing: 12
            ) {
                ForEach(genres, id: \.self) { genre in
                    Button {
                        selectedGenre = genre
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: icon(for: genre))
                                .font(.title3)
                                .foregroundStyle(accent)
                                .frame(width: 26)

                            Text(genre)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(2)

                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Discover More

    private var discoverSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ExploreSectionHeading(title: "Discover More", icon: "books.vertical.fill")

            ForEach(approvedBooks) { book in
                NavigationLink {
                    BookDetailView(book: book)
                } label: {
                    ExploreBookRow(book: book)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Search and Category Results

    private var filteredResults: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(selectedGenre ?? "Search Results")
                        .font(.title3.bold())
                    Text("\(matchingBooks.count) book(s) found")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if selectedGenre != nil {
                    Button("All categories") {
                        selectedGenre = nil
                    }
                    .font(.subheadline)
                    .foregroundStyle(accent)
                }
            }

            if matchingBooks.isEmpty {
                ContentUnavailableView.search(text: searchText.isEmpty ? (selectedGenre ?? "") : searchText)
            } else {
                ForEach(matchingBooks) { book in
                    NavigationLink {
                        BookDetailView(book: book)
                    } label: {
                        ExploreBookRow(book: book)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Empty and Error States

    private var emptyState: some View {
        ContentUnavailableView(
            "No Books Available",
            systemImage: "books.vertical",
            description: Text("Approved books will appear here when they are available.")
        )
    }

    private func errorState(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Unable to Load Books")
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Try Again") {
                Task { await loadExplore() }
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
    }

    private func icon(for genre: String) -> String {
        let value = genre.lowercased()
        if value.contains("health") || value.contains("fitness") { return "heart.text.square" }
        if value.contains("religion") || value.contains("spiritual") { return "sparkles" }
        if value.contains("education") || value.contains("science") { return "graduationcap" }
        if value.contains("fantasy") || value.contains("fiction") { return "book.closed" }
        if value.contains("history") { return "clock.arrow.circlepath" }
        return "books.vertical"
    }
}

// MARK: - Reusable Explore Components

private struct ExploreSectionHeading: View {
    let title: String
    let icon: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.title3.bold())
            .foregroundStyle(.primary)
    }
}

private struct ExploreBookRow: View {
    let book: Book

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ExploreBookCover(book: book)
                .frame(width: 76, height: 108)

            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Text(book.author)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(book.genre)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let description = book.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

private struct ExploreBookCover: View {
    let book: Book

    var body: some View {
        BookCoverView(
            source: book.coverImageUrl,
            contentMode: .fill,
            cornerRadius: 9
        )
    }
}

#Preview {
    ExploreView()
        .environmentObject(AuthStore())
}


private struct AdvancedDiscoveryView: View {
    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }
    @EnvironmentObject private var auth: AuthStore
    @State private var query = ""
    @State private var mode = "personalized"
    @State private var books: [Book] = []
    @State private var notice: String?
    @State private var error: String?
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            List {
                Section("What are you in the mood for?") {
                    TextField("Try cozy, adventurous, funny, or thoughtful", text: $query)
                        .textInputAutocapitalization(.never)
                    Button {
                        Task { await loadBooks() }
                    } label: {
                        if isLoading { ProgressView("Finding books…") }
                        else { Label("Find books", systemImage: "sparkles") }
                    }
                    .disabled(isLoading || query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                Section("Explore another way") {
                    Picker("Explore", selection: $mode) {
                        Text("For you").tag("personalized")
                        Text("Broaden my taste").tag("broaden")
                        Text("Learn something").tag("learning")
                    }
                    Button("Show books") { Task { await loadBooks() } }
                        .disabled(isLoading)
                }
                if let notice { Section { Text(notice).foregroundStyle(.secondary) } }
                if let error { Section { Text(error).foregroundStyle(.red) } }
                Section("Books") {
                    if isLoading && books.isEmpty {
                        ProgressView("Loading…")
                    } else if books.isEmpty {
                        ContentUnavailableView("No matches yet", systemImage: "books.vertical", description: Text("Try another mood or choose a discovery mode."))
                    } else {
                        ForEach(books) { book in
                            NavigationLink {
                                BookDetailView(book: book)
                            } label: {
                                BookListItem(book: book)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(themeBackground.ignoresSafeArea())
            .navigationTitle("Explore")
            .task { await loadBooks() }
        }
    }

    @MainActor
    private func loadBooks() async {
        guard let token = auth.token else { error = "Sign in to personalize discovery."; return }
        isLoading = true
        error = nil
        notice = nil
        defer { isLoading = false }

        let hasMood = !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let path = hasMood ? "discovery/themes" : "readers/me/discovery"
        guard var components = URLComponents(url: APIConfiguration.baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            error = "The discovery request could not be created."
            return
        }
        components.queryItems = [URLQueryItem(name: hasMood ? "query" : "mode", value: hasMood ? query.trimmingCharacters(in: .whitespacesAndNewlines) : mode)]
        guard let url = components.url else { error = "The discovery request could not be created."; return }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            guard (200...299).contains(http.statusCode) else {
                throw AuthError.server((try? JSONDecoder().decode(DiscoveryError.self, from: data).error)
                    ?? "Discovery failed (\(http.statusCode)).")
            }
            if hasMood {
                let result = try JSONDecoder().decode(BookDiscoveryResponse.self, from: data)
                books = result.books
                notice = result.notice
            } else {
                books = try JSONDecoder().decode([Book].self, from: data)
            }
        } catch {
            self.error = error.localizedDescription
            books = []
        }
    }
}

private struct BookDiscoveryResponse: Decodable {
    let books: [Book]
    let notice: String?
}

private struct DiscoveryError: Decodable {
    let error: String
}

