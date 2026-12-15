import SwiftUI

struct BookDetailView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.colorScheme) private var colorScheme
    @StateObject private var libraryStore = LibraryStore()
    @State private var readerURL: URL?
    @State private var isBusy = false
    @State private var alertMessage: String?
    @State private var showingReader = false
    
    @State private var borrowPresentation: BorrowPresentation?

    let book: Book
    var isAssigned = false

    var body: some View {
        ZStack {
            (colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5))
                .ignoresSafeArea()

            ScrollView {
                bookContent
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
            }
            .navigationTitle("Book Details")
            .navigationBarTitleDisplayMode(.inline)
        }
        .fullScreenCover(
            isPresented: $showingReader,
            onDismiss: removeTemporaryReaderFile
        ) {
            readerSheet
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
        .alert("Book", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) {
                alertMessage = nil
            }
        } message: {
            Text(alertMessage ?? "")
        }
        .task {
            guard auth.role == .reader else { return }

            await libraryStore.load(
                token: auth.token,
                userID: auth.userID,
                offlineBookID: book.id
            )
        }
        .onChange(of: libraryStore.errorMessage) { _, message in
            if let message {
                alertMessage = message
            }
        }
    }

    // MARK: - Book Content

    private var panelColor: Color {
        colorScheme == .dark
            ? Color(uiColor: .secondarySystemBackground)
            : Color.white.opacity(0.5)
    }

    private var bookContent: some View {
        VStack(alignment: .leading, spacing: 24) {
            BookHeaderView(
                book: book,
                isReader: auth.role == .reader
                    || (auth.role == .student && isAssigned),
                isInLibrary: isInLibrary,
                onAddToLibrary: addToLibrary,
                onRead: openBook,
                onDownload: downloadBook
            )
            .disabled(isBusy)
            .padding(20)
            .background(
                panelColor,
                in: RoundedRectangle(cornerRadius: 24)
            )

            VStack(alignment: .leading, spacing: 12) {
                Text("About this book")
                    .readerFont(.headline)
                    .accessibilityAddTraits(.isHeader)

                Text(book.description ?? "No description available.")
                    .readerFont(.body)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                panelColor,
                in: RoundedRectangle(cornerRadius: 24)
            )

            rightsSection
            discoverySection
            loanExtensionSection

            if isBusy {
                ProgressView("Getting your book...")
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(20)
        .padding(.bottom, 20)
    }

    // MARK: - Rights Information

    private var currentLoan: Book? {
        libraryStore.library.first {
            $0.id == book.id
        }
    }

    private var rightsTitle: String {
        if book.rightsType == "PublicDomain" {
            return "Public domain"
        }

        return book.licenseName ?? "Open license"
    }

    @ViewBuilder
    private var rightsSection: some View {
        if book.rightsType != nil {
            VStack(alignment: .leading, spacing: 6) {
                Text(rightsTitle)
                    .font(.headline)

                if let evidence = book.rightsEvidenceUrl,
                   let url = URL(string: evidence) {
                    Link("View rights source", destination: url)
                }

                if let dueDate = currentLoan?.loanDueDate {
                    Text(
                        "Borrowed until \(dueDate.formatted(date: .abbreviated, time: .shortened))"
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
        }
    }

    // MARK: - Smart Discovery

    @ViewBuilder
    private var discoverySection: some View {
        if auth.role == .reader {
            NavigationLink {
                SmartDiscoveryView(source: book)
            } label: {
                Label(
                    "Find similar books",
                    systemImage: "sparkles"
                )
            }
            .buttonStyle(.bordered)
            .padding()
        }
    }

    // MARK: - Loan Extension

    @ViewBuilder
    private var loanExtensionSection: some View {
        if auth.role == .reader,
           let loan = currentLoan,
           (loan.loanRenewalCount ?? 0) == 0 {

            Button("Extend loan") {
                Task {
                    await extendCurrentLoan()
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .padding(.horizontal)
            .disabled(isBusy)
        }
    }

    @MainActor
    private func extendCurrentLoan() async {
        guard !isBusy else { return }

        isBusy = true
        defer { isBusy = false }

        let success = await libraryStore.extendLoan(
            bookID: book.id,
            token: auth.token,
            userID: auth.userID
        )

        if success {
            alertMessage = "Your loan has been extended. The new due date is shown in your library."
        }
    }

    // MARK: - Reader Sheet

    private func remainingTime(userID: String) -> TimeInterval? {
        guard auth.role == .reader else { return nil }

        return libraryStore.remainingLoanSeconds(
            bookID: book.id,
            userID: userID
        )
    }

    private var readerSheet: some View {
        NavigationStack {
            if let readerURL,
               let userID = auth.userID {

                BookReaderView(
                    fileURL: readerURL,
                    title: book.title,
                    bookID: book.id,
                    userID: userID,
                    watermark: auth.email ?? "",
                    expiresIn: remainingTime(userID: userID)
                )
            }
        }
    }

    private var isInLibrary: Bool {
        if auth.role == .student {
            return isAssigned
        }

        guard auth.role == .reader,
              let userID = auth.userID else {
            return false
        }

        return libraryStore.library.contains {
            $0.id == book.id
        } || libraryStore.canReadOffline(
            bookID: book.id,
            userID: userID
        )
    }

    private func addToLibrary() {
        guard let serverNow = TrustedClock.now() else {
            alertMessage = "Connect to CellarS to verify the return time."
            return
        }

        borrowPresentation = BorrowPresentation(
            book: book,
            serverNow: serverNow
        )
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
            alertMessage = error.localizedDescription
        }
    }
}

#Preview {
    BookDetailView(book: sampleBooks[0])
        .environmentObject(AuthStore())
}

struct BorrowPresentation: Identifiable {
    let id = UUID()
    let book: Book
    let serverNow: Date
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
