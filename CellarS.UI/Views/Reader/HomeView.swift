//
//  HomeView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct HomeView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var searchText: String = ""
    @State private var currentIndex: Int = 0

    private var visibleBooks: [Book] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return libraryStore.books }
        return libraryStore.books.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || $0.author.localizedCaseInsensitiveContains(query)
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                (colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5))
                    .ignoresSafeArea()
                
                VStack {
                    SearchBar(searchText: $searchText)
                        .environment(\.colorScheme, colorScheme)
                        .padding()
                    
                    if libraryStore.isLoading && libraryStore.books.isEmpty {
                        ProgressView("Loading books…")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if visibleBooks.isEmpty {
                        ContentUnavailableView(
                            searchText.isEmpty ? "No approved books yet" : "No books found",
                            systemImage: "books.vertical",
                            description: Text(searchText.isEmpty ? "Approved books will appear here." : "Try another title or author.")
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        carousel
                        if visibleBooks.count > 1 {
                            pageIndicator
                                .padding(.bottom, 50)
                        }
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Text("Home")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task { await libraryStore.load(token: auth.token, includePersonalLibrary: auth.role == .reader) }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .accessibilityLabel("Refresh books")
                    }
                }
            }
            .foregroundStyle(colorScheme == .dark ? .white : .black)
            .toolbarColorScheme(colorScheme, for: .navigationBar)
            .task { await libraryStore.load(token: auth.token, includePersonalLibrary: auth.role == .reader) }
            .alert("Library", isPresented: Binding(
                get: { libraryStore.errorMessage != nil },
                set: { if !$0 { libraryStore.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { libraryStore.errorMessage = nil }
            } message: {
                Text(libraryStore.errorMessage ?? "")
            }
            .onChange(of: searchText) { _, _ in currentIndex = 0 }
        }
    }
    
    // MARK: - Subviews
    
    @ViewBuilder
    private var carousel: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 25) {
                ForEach(visibleBooks.indices, id: \.self) { index in
                    let book = visibleBooks[index]
                    BookCardView(
                        book: book,
                        index: index,
                        currentIndex: $currentIndex,
                        isReader: auth.role == .reader,
                        isInLibrary: libraryStore.library.contains { $0.id == book.id },
                        onAddToLibrary: { Task { await libraryStore.borrow(book, token: auth.token) } }
                    )
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(50, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
    }
    
    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(visibleBooks.indices, id: \.self) { dotIndex in
                Circle()
                    .frame(width: 10, height: 10)
                    .foregroundColor(
                        dotIndex == currentIndex ? (colorScheme == .dark ? .white : .black) : .gray.opacity(0.5)
                    )
            }
        }
    }
}


#Preview {
    HomeView().environmentObject(AuthStore())
}
