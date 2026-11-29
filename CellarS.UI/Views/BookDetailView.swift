import SwiftUI

struct BookDetailView: View {
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var readerURL: URL?
    @State private var isBusy = false
    @State private var alertMessage: String?
    @State private var showingReader = false

    @State private var borrowServerTime: Date?
    @State private var showBorrowSheet = false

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
                    onAddToLibrary: addToLibrary,
                    onRead: openBook,
                    onDownload: downloadBook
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
                        if let dueDate = libraryStore.library.first(where: { $0.id == book.id })?.loanDueDate {
                            Text("Borrowed until \(dueDate.formatted(date: .abbreviated, time: .shortened))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                }
                if auth.role == .reader,
                   let loan = libraryStore.library.first(where: { $0.id == book.id }),
                   (loan.loanRenewalCount ?? 0) == 0 {
                    Button("Extend loan") {
                        Task {
                            if await libraryStore.extendLoan(bookID: book.id, token: auth.token, userID: auth.userID) {
                                alertMessage = "Your loan has been extended. The new due date is shown in your library."
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .padding(.horizontal)
                    .disabled(isBusy)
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
                        expiresIn: auth.role == .reader ? libraryStore.remainingLoanSeconds(bookID: book.id, userID: auth.userID ?? "") : nil,
                        bookID: book.id,
                        userID: auth.userID ?? "",
                        token: auth.token ?? ""
                    )
                }
            }
        }
        .sheet(isPresented: $showBorrowSheet) {
            if let borrowServerTime {
                BorrowTimeframeSheet(bookTitle: book.title, serverNow: borrowServerTime) { dueAt in
                    Task { await libraryStore.borrow(book, dueAt: dueAt, token: auth.token, userID: auth.userID) }
                }
            }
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
            await libraryStore.load(token: auth.token, userID: auth.userID)
        }
        .onChange(of: libraryStore.errorMessage) { _, message in
            if let message { alertMessage = message }
        }
    }

    private var isInLibrary: Bool {
        (auth.role == .student && isAssigned) || libraryStore.library.contains { $0.id == book.id }
    }

    private func addToLibrary() {
        guard let serverNow = TrustedClock.now() else {
            alertMessage = "Connect to CellarS to verify the return time."
            return
        }
        borrowServerTime = serverNow
        showBorrowSheet = true
    }

    private func openBook() {
        Task {
            await fetchBook(forceRefresh: false)
            if readerURL != nil { showingReader = true }
        }
    }

    private func downloadBook() {
        Task {
            await fetchBook(forceRefresh: true)
            if readerURL != nil {
                removeTemporaryReaderFile()
                alertMessage = "An encrypted copy is saved on this device and can be read again while it remains available."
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
                await libraryStore.load(token: token, userID: userID)
            }
            alertMessage = error.localizedDescription
        }
    }
}

#Preview {
    BookDetailView(book: sampleBooks[0])
        .environmentObject(AuthStore())
}

struct BorrowTimeframeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var dueAt: Date

    let bookTitle: String
    let onBorrow: (Date) -> Void

    init(bookTitle: String, serverNow: Date, onBorrow: @escaping (Date) -> Void) {
        self.bookTitle = bookTitle
        self.serverNow = serverNow
        self.onBorrow = onBorrow
        _dueAt = State(initialValue: serverNow.addingTimeInterval(14 * 86_400))
    }

    let serverNow: Date
    private var earliestReturn: Date { serverNow.addingTimeInterval(5 * 60) }
    private var latestReturn: Date { serverNow.addingTimeInterval(89 * 86_400) }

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
