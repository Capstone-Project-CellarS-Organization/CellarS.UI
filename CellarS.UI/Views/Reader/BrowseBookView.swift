import SwiftUI

struct BrowseBooksView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var query = ""
    @State private var scope: Scope = .all
    @State private var bookToBorrow: Book?
    @State private var borrowServerTime: Date?

    enum Scope: String, CaseIterable, Identifiable {
        case all = "All Books"
        case library = "My Library"
        var id: String { rawValue }
    }

    private var data: [Book] {
        switch scope {
        case .all: libraryStore.books
        case .library: libraryStore.library
        }
    }

    private var filtered: [Book] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !text.isEmpty else { return data }
        return data.filter {
            $0.title.lowercased().contains(text)
                || $0.author.lowercased().contains(text)
                || $0.genre.lowercased().contains(text)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                (colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)).ignoresSafeArea()

                VStack(spacing: 10) {
                    if auth.role == .reader {
                        Picker("Book list", selection: $scope) {
                            ForEach(Scope.allCases) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                        .pickerStyle(.segmented)
                        .colorScheme(colorScheme)
                        .padding(.horizontal)
                    }

                    TextField("Search books, authors, genres", text: $query)
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(colorScheme == .dark ? Color(white: 0.14) : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal)

                    if libraryStore.isLoading && data.isEmpty {
                        ProgressView("Loading books…")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if filtered.isEmpty {
                        ContentUnavailableView(
                            scope == .library ? "Your library is empty" : "No books found",
                            systemImage: "books.vertical",
                            description: Text(scope == .library ? "Borrow a book from All Books to get started." : "Try another title, author, or genre.")
                        )
                    } else {
                        List(filtered) { book in
                            NavigationLink {
                                BookDetailView(book: book)
                            } label: {
                                BookListItem(book: book)
                            }
                            .listRowBackground(colorScheme == .dark ? Color(white: 0.10) : Color.white)
                            .swipeActions(edge: .trailing) {
                                if auth.role == .reader && scope == .all {
                                    Button {
                                        prepareBorrow(book)
                                    } label: {
                                        Label("Borrow", systemImage: "book.closed")
                                    }
                                    .tint(.green)
                                } else if auth.role == .reader && scope == .library {
                                    Button(role: .destructive) {
                                        Task { await libraryStore.returnBook(book, userID: auth.userID, token: auth.token) }
                                    } label: {
                                        Label("Return", systemImage: "arrow.uturn.backward")
                                    }
                                }
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                        .refreshable { await libraryStore.load(token: auth.token, userID: auth.userID, includePersonalLibrary: auth.role == .reader) }
                    }
                }
                .navigationTitle("Browse")
                .foregroundStyle(colorScheme == .dark ? .white : .black)
            }
            .onAppear {
                Task {
                    await libraryStore.load(
                        token: auth.token,
                        userID: auth.userID,
                        includePersonalLibrary: auth.role == .reader
                    )
                }
            }
            .alert("Library", isPresented: Binding(
                get: { libraryStore.errorMessage != nil },
                set: { if !$0 { libraryStore.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { libraryStore.errorMessage = nil }
            } message: {
                Text(libraryStore.errorMessage ?? "")
            }
            .sheet(item: $bookToBorrow) { book in
                if let borrowServerTime {
                    BorrowTimeframeSheet(bookTitle: book.title, serverNow: borrowServerTime) { dueAt in
                        Task { await libraryStore.borrow(book, dueAt: dueAt, token: auth.token, userID: auth.userID) }
                    }
                }
            }
        }
    }

    private func prepareBorrow(_ book: Book) {
        guard let serverNow = TrustedClock.now() else {
            libraryStore.errorMessage = "Connect to CellarS to verify the server time before borrowing this book."
            return
        }
        borrowServerTime = serverNow
        bookToBorrow = book
    }
}
