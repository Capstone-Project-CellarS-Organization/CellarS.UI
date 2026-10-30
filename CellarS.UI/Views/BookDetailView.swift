import SwiftUI

struct BookDetailView: View {
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var readerURL: URL?
    @State private var isBusy = false
    @State private var alertMessage: String?
    @State private var showingReader = false
    @State private var showingBorrowTimeframe = false
    @State private var showingReturnConfirmation = false

    let book: Book
    var isAssigned = false

    var body: some View {
        ZStack {
            Color(hex: 0xB7F9F5).ignoresSafeArea(edges: .top)
            ScrollView {
                BookHeaderView(
                    book: book,
                    isReader: auth.role == .reader || (auth.role == .student && isAssigned),
                    isInLibrary: isInLibrary,
                    canReturn: auth.role == .reader && isInLibrary,
                    onAddToLibrary: addToLibrary,
                    onRead: openBook,
                    onSaveOffline: saveOfflineCopy,
                    onReturn: { showingReturnConfirmation = true }
                )
                    .padding(.horizontal)
                    .padding(.top)
                Text(book.description ?? "No description available.")
                    .font(.subheadline)
                    .padding()
                if let rightsType = book.rightsType {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(rightsType == "PublicDomain" ? "Public domain" : (book.licenseName ?? "Open license"))
                            .font(.headline)
                        if let rightsEvidenceUrl = book.rightsEvidenceUrl,
                           let url = URL(string: rightsEvidenceUrl) {
                            Link("View rights source", destination: url)
                        }
                        if let loan = libraryStore.library.first(where: { $0.id == book.id }) {
                            if let borrowedDate = loan.loanBorrowedDate {
                                Text("Borrowed from \(borrowedDate.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            if let dueDate = loan.loanDueDate {
                                Text("Access ends \(dueDate.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                }
                if isBusy {
                    ProgressView("Getting your book…")
                        .padding()
                }
            }
            .navigationTitle(book.title)
        }
        .sheet(isPresented: $showingReader, onDismiss: removeTemporaryReaderFile) {
            NavigationStack {
                if let readerURL {
                    BookReaderView(
                        fileURL: readerURL,
                        title: book.title,
                        watermark: auth.email ?? "",
                        expiresAt: libraryStore.library.first(where: { $0.id == book.id })?.loanDueDate,
                        progressIdentifier: "\(auth.userID ?? "user")_\(book.id)"
                    )
                }
            }
        }
        .sheet(isPresented: $showingBorrowTimeframe) {
            BorrowTimeframeSheet(bookTitle: book.title) { dueAt in
                Task { await libraryStore.borrow(book, dueAt: dueAt, token: auth.token) }
            }
        }
        .confirmationDialog(
            "Return \(book.title)?",
            isPresented: $showingReturnConfirmation,
            titleVisibility: .visible
        ) {
            Button("Return Book", role: .destructive) {
                Task {
                    await libraryStore.returnBook(book, userID: auth.userID, token: auth.token)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Returning now ends access and removes this book's offline copy.")
        }
        .alert("Book", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
        .task {
            guard auth.role == .reader else { return }
            await libraryStore.load(token: auth.token)
        }
        .onChange(of: libraryStore.errorMessage) { _, message in
            if let message { alertMessage = message }
        }
    }

    private var isInLibrary: Bool {
        (auth.role == .student && isAssigned) || libraryStore.library.contains { $0.id == book.id }
    }

    private func addToLibrary() {
        showingBorrowTimeframe = true
    }

    private func openBook() {
        Task {
            await fetchBook(forceRefresh: false)
            if readerURL != nil { showingReader = true }
        }
    }

    private func saveOfflineCopy() {
        Task {
            await fetchBook(forceRefresh: true)
            if readerURL != nil {
                removeTemporaryReaderFile()
                if let dueDate = libraryStore.library.first(where: { $0.id == book.id })?.loanDueDate {
                    alertMessage = "Saved in CellarS for offline reading until \(dueDate.formatted(date: .abbreviated, time: .shortened)). It is not saved to Files."
                } else {
                    alertMessage = "Saved in CellarS for offline reading while this book remains available in your library."
                }
            }
        }
    }

    private func removeTemporaryReaderFile() {
        if let readerURL {
            libraryStore.removeReadingCopy(at: readerURL)
            self.readerURL = nil
        }
    }

    private func fetchBook(forceRefresh: Bool) async {
        guard let token = auth.token, let userID = auth.userID else {
            alertMessage = "Sign in to read this book."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            readerURL = try await libraryStore.downloadContent(
                bookID: book.id,
                userID: userID,
                token: token,
                forceRefresh: forceRefresh,
                assignedToClass: auth.role == .student && isAssigned
            )
        } catch {
            if error.localizedDescription.contains("expired") {
                await libraryStore.load(token: token)
            }
            alertMessage = error.localizedDescription
        }
    }
}

struct BorrowTimeframeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var dueAt: Date

    let bookTitle: String
    let onBorrow: (Date) -> Void

    init(bookTitle: String, onBorrow: @escaping (Date) -> Void) {
        self.bookTitle = bookTitle
        self.onBorrow = onBorrow
        _dueAt = State(initialValue: Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date().addingTimeInterval(14 * 86_400))
    }

    private var earliestReturn: Date { Date().addingTimeInterval(5 * 60) }
    private var latestReturn: Date { Date().addingTimeInterval(89 * 86_400) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Borrow \(bookTitle)") {
                    Text("Your loan starts when you confirm. Choose when access should end.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("The return time must be within 90 days.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    DatePicker(
                        "Return by",
                        selection: $dueAt,
                        in: earliestReturn...latestReturn,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    Text("Access ends at \(dueAt.formatted(date: .long, time: .shortened)). You can read offline in CellarS until then.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section {
                    Button("Borrow until \(dueAt.formatted(date: .abbreviated, time: .shortened))") {
                        onBorrow(dueAt)
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Loan timeframe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

