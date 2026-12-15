import SwiftUI

struct BrowseBooksView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var query = ""
    @State private var scope: Scope = .all
    @StateObject private var shelfOrder = LibraryShelfOrder()
    @State private var pendingReturn: Book?
    @State private var libraryEditMode: EditMode = .inactive
    @State private var borrowPresentation: BorrowPresentation?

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
                    
                    if scope == .library {
                        shelfControls
                    }

                    if libraryStore.isLoading && data.isEmpty {
                        ProgressView("Loading books…")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if filtered.isEmpty {
                        ContentUnavailableView(
                            scope == .library ? "Your library is empty" : "No books found",
                            systemImage: "books.vertical",
                            description: Text(scope == .library ? "Borrow a book from All Books to get started." : "Try another title, author, or genre.")
                        )
                    } else if scope == .library {
                        if shelfOrder.layout == .grid {
                            LibraryBookshelfView(
                                books: filtered,
                                order: shelfOrder,
                                canReorder: canReorderLibrary,
                                onReturn: { pendingReturn = $0 }
                            )
                            .id(auth.userID)
                            .refreshable {
                                await refresh()
                            }
                        } else {
                            libraryList
                        }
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
            .task(id: auth.token) {
                libraryEditMode = .inactive
                shelfOrder.configure(
                    userID: auth.userID,
                    api: APIConfiguration.baseURL
                )

                await refresh()
            }
            .onChange(of: shelfOrder.layout) { _, _ in
                libraryEditMode = .inactive
            }
            .onChange(of: canReorderLibrary) { _, allowed in
                if !allowed {
                    libraryEditMode = .inactive
                }
            }
            .onChange(of: libraryStore.library.map(\.id)) { _, _ in
                shelfOrder.synchronize(libraryStore.library)
            }
            .confirmationDialog(
                "Return this book?",
                isPresented: Binding(
                    get: { pendingReturn != nil },
                    set: {
                        if !$0 {
                            pendingReturn = nil
                        }
                    }
                ),
                titleVisibility: .visible
            ) {
                Button("Return book", role: .destructive) {
                    guard let book = pendingReturn else { return }

                    pendingReturn = nil

                    Task {
                        await libraryStore.returnBook(
                            book,
                            userID: auth.userID,
                            token: auth.token
                        )
                    }
                }

                Button("Cancel", role: .cancel) {
                    pendingReturn = nil
                }
            } message: {
                Text(
                    "Return “\(pendingReturn?.title ?? "this book")” and remove its downloaded copy from this device?"
                )
            }
            .alert("Library", isPresented: Binding(
                get: { libraryStore.errorMessage != nil },
                set: { if !$0 { libraryStore.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { libraryStore.errorMessage = nil }
            } message: {
                Text(libraryStore.errorMessage ?? "")
            }
            .sheet(item: $borrowPresentation) { presentation in
                BorrowTimeframeSheet(
                    bookTitle: presentation.book.title,
                    serverNow: presentation.serverNow
                ) { dueAt in
                    Task {
                        await libraryStore.borrow(
                            presentation.book,
                            dueAt: dueAt,
                            token: auth.token,
                            userID: auth.userID
                        )
                    }
                }
            }
        }
    }
    
    private var canReorderLibrary: Bool {
        scope == .library
            && shelfOrder.sort == .custom
            && query
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .isEmpty
            && !libraryStore.isLoading
    }

    private var libraryList: some View {
        List {
            ForEach(shelfOrder.ordered(filtered)) { book in
                NavigationLink {
                    BookDetailView(book: book)
                } label: {
                    BookListItem(book: book)
                }
                .listRowBackground(
                    colorScheme == .dark
                        ? Color(white: 0.10)
                        : Color.white
                )
                .swipeActions(
                    edge: .trailing,
                    allowsFullSwipe: false
                ) {
                    Button(role: .destructive) {
                        pendingReturn = book
                    } label: {
                        Label(
                            "Return",
                            systemImage: "arrow.uturn.backward"
                        )
                    }
                }
                .moveDisabled(!canReorderLibrary)
            }
            .onMove { source, destination in
                guard canReorderLibrary else { return }

                shelfOrder.move(
                    fromOffsets: source,
                    toOffset: destination,
                    books: libraryStore.library
                )
            }
        }
        .environment(\.editMode, $libraryEditMode)
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .refreshable {
            await refresh()
        }
    }

    private var shelfControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker(
                "Library layout",
                selection: Binding(
                    get: { shelfOrder.layout },
                    set: { shelfOrder.setLayout($0) }
                )
            ) {
                Text("Grid").tag(LibraryLayout.grid)
                Text("List").tag(LibraryLayout.list)
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Library layout")

            HStack {
                Text(
                    "\(filtered.count) \(filtered.count == 1 ? "book" : "books")"
                )
                .readerFont(.subheadline)
                .foregroundStyle(.secondary)

                Spacer()

                if shelfOrder.layout == .list && canReorderLibrary {
                    Button(
                        libraryEditMode.isEditing ? "Done" : "Reorder"
                    ) {
                        withAnimation {
                            libraryEditMode = libraryEditMode.isEditing
                                ? .inactive
                                : .active
                        }
                    }
                }

                Menu {
                    Picker(
                        "Sort library",
                        selection: Binding(
                            get: { shelfOrder.sort },
                            set: { shelfOrder.setSort($0) }
                        )
                    ) {
                        ForEach(LibrarySort.allCases) { sort in
                            Text(sort.rawValue)
                                .tag(sort)
                        }
                    }
                } label: {
                    Label(
                        shelfOrder.sort.rawValue,
                        systemImage: "arrow.up.arrow.down"
                    )
                    .padding(.vertical, 10)
                }
                .accessibilityLabel(
                    "Sort library: \(shelfOrder.sort.rawValue)"
                )
            }

            if shelfOrder.sort == .custom {
                Text(reorderingHint)
                    .readerFont(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
    }

    private var reorderingHint: String {
        if !query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .isEmpty {
            return "Clear search to rearrange your full library."
        }

        return shelfOrder.layout == .grid
            ? "Hold a book, then drag it onto another cover to change its position."
            : "Tap Reorder, then drag the handles to change the book order."
    }

    private func refresh() async {
        await libraryStore.load(
            token: auth.token,
            userID: auth.userID,
            includePersonalLibrary: auth.role == .reader
        )

        shelfOrder.synchronize(libraryStore.library)
    }


    private func prepareBorrow(_ book: Book) {
        guard let serverNow = TrustedClock.now() else {
            libraryStore.errorMessage =
                "Connect to CellarS to verify the server time before borrowing this book."
            return
        }

        borrowPresentation = BorrowPresentation(
            book: book,
            serverNow: serverNow
        )
    }
}
