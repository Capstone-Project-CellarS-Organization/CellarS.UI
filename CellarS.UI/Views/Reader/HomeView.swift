//
//  HomeView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var searchText: String = ""
    @State private var currentIndex: Int = 0
    @State private var bookToBorrow: Book?

    private var visibleBooks: [Book] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return libraryStore.books }
        return libraryStore.books.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || $0.author.localizedCaseInsensitiveContains(query)
                || $0.genre.localizedCaseInsensitiveContains(query)
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: 0xB7F9F5)
                    .edgesIgnoringSafeArea(.top)
                
                VStack {
                    SearchBar(searchText: $searchText)
                        .padding()
                    
                    if libraryStore.isLoading && visibleBooks.isEmpty {
                        ProgressView("Loading books…")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if visibleBooks.isEmpty {
                        ContentUnavailableView("No books found", systemImage: "books.vertical", description: Text("Try another search or refresh the catalog."))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        carousel
                        pageIndicator
                            .padding(.bottom, 50)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Text("Home")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task { await libraryStore.load(token: auth.token, includePersonalLibrary: auth.role == .reader) }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .accessibilityLabel("Refresh catalog")
                    }
                }
            }
            .task {
                await libraryStore.load(token: auth.token, includePersonalLibrary: auth.role == .reader)
            }
            .alert("Catalog", isPresented: Binding(
                get: { libraryStore.errorMessage != nil },
                set: { if !$0 { libraryStore.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { libraryStore.errorMessage = nil }
            } message: {
                Text(libraryStore.errorMessage ?? "")
            }
            .sheet(item: $bookToBorrow) { book in
                BorrowTimeframeSheet(bookTitle: book.title) { dueAt in
                    Task { await libraryStore.borrow(book, dueAt: dueAt, token: auth.token) }
                }
            }
        }
    }
    
    // MARK: - Subviews
    
    @ViewBuilder
    private var carousel: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 25) {
                ForEach(visibleBooks.indices, id: \.self) { index in
                    BookCardView(
                        book: visibleBooks[index],
                        index: index,
                        currentIndex: $currentIndex,
                        canBorrow: auth.role == .reader,
                        isInLibrary: libraryStore.library.contains { $0.id == visibleBooks[index].id },
                        onBorrow: { bookToBorrow = visibleBooks[index] },
                        details: {
                            NavigationLink("View Details") {
                                BookDetailView(book: visibleBooks[index])
                            }
                        }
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
                        dotIndex == currentIndex ? .black : .gray.opacity(0.5)
                    )
            }
        }
    }
}


