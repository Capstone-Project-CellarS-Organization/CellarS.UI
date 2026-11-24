import SwiftUI

struct BookDetailView: View {
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var readerURL: URL?
    @State private var isBusy = false
    @State private var alertMessage: String?
    @State private var showingReader = false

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
                if auth.role == .reader {
                    NavigationLink {
                        SmartDiscoveryView(source: book)
                    } label: {
                        Label("Find similar books", systemImage: "sparkles")
                    }
                    .buttonStyle(.bordered)
                    .padding()
                }
                if isBusy {
                    ProgressView("Getting your book…")
                        .padding()
                }
            }
            .navigationTitle(book.title)
        }
        .sheet(
            isPresented: $showingReader,
            onDismiss: removeTemporaryReaderFile
        ) {
            NavigationStack {
                if let readerURL, let userID = auth.userID {
                    BookReaderView(
                        fileURL: readerURL,
                        title: book.title,
                        bookID: book.id,
                        userID: userID,
                        watermark: auth.email ?? "",
                        expiresAt: libraryStore.library
                            .first(where: { $0.id == book.id })?
                            .loanDueDate
                    )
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
        Task { await libraryStore.borrow(book, token: auth.token) }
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
                await libraryStore.load(token: token)
            }
            alertMessage = error.localizedDescription
        }
    }
}

#Preview {
    BookDetailView(book: sampleBooks[0])
        .environmentObject(AuthStore())
}
