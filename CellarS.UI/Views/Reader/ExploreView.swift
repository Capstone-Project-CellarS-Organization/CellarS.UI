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
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var searchText = ""
    @State private var selectedGenre: String?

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
                        topBooksSection
                        categoriesSection
                        discoverSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 40) // Keep the last book above the floating tab bar.
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Explore")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable {
                await libraryStore.load(token: auth.token)
            }
            .task(id: auth.token) {
                await libraryStore.load(token: auth.token)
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

    // MARK: - Top Three per Genre

    private var topBooksSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            ExploreSectionHeading(title: "Top Books by Category", icon: "trophy.fill")

            Text("Showing up to 3 available books per category. Popularity rankings are not available yet.")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(genres, id: \.self) { genre in
                let books = approvedBooks.filter { $0.genre == genre }

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(genre)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Spacer()

                        Button("See all") {
                            selectedGenre = genre
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accent)
                    }

                    GeometryReader { geometry in
                        let spacing: CGFloat = 12
                        let tileWidth = min(110, (geometry.size.width - spacing * 2) / 3)

                        HStack(alignment: .top, spacing: spacing) {
                            ForEach(Array(books.prefix(3).enumerated()), id: \.element.id) { index, book in
                                NavigationLink {
                                    BookDetailView(book: book)
                                } label: {
                                    ExploreBookTile(book: book, position: index + 1)
                                        .frame(width: tileWidth, alignment: .topLeading)
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    .frame(height: 218)
                }
                .padding(16)
                .background(Color(uiColor: .secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18))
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
                Task { await libraryStore.load(token: auth.token) }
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

private struct ExploreBookTile: View {
    let book: Book
    let position: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topLeading) {
                ExploreBookCover(book: book)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(0.72, contentMode: .fit)

                Text("\(position)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Circle())
                    .padding(8)
            }

            Text(book.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(book.author)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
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

    private var cover: String? {
        guard let value = book.coverImageUrl?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty else { return nil }
        return value
    }

    var body: some View {
        Group {
            if let cover, let url = URL(string: cover),
               let scheme = url.scheme?.lowercased(),
               scheme == "https" || scheme == "http" {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    placeholder
                }
            } else if let cover, UIImage(named: cover) != nil {
                Image(cover)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .background(Color(uiColor: .tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .accessibilityLabel("Cover of \(book.title)")
    }

    private var placeholder: some View {
        ZStack {
            Color(red: 0.83, green: 0.93, blue: 0.91)
            Image(systemName: "book.closed.fill")
                .font(.system(size: 28))
                .foregroundStyle(Color(red: 0.13, green: 0.50, blue: 0.47))
        }
    }
}

#Preview {
    ExploreView()
        .environmentObject(AuthStore())
}
