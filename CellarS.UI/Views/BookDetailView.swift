import SwiftUI

struct BookDetailView: View {
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var libraryStore = LibraryStore()
    @State private var readerURL: URL?
    @State private var isBusy = false
    @State private var alertMessage: String?
    @State private var showingReader = false

    let book: Book

    var body: some View {
        ZStack {
            Color(hex: 0xB7F9F5).ignoresSafeArea(edges: .top)
            ScrollView {
                BookHeaderView(book: book, onRead: openBook, onDownload: downloadBook)
                    .padding(.horizontal)
                    .padding(.top)
                Text(book.description ?? "No description available.")
                    .font(.subheadline)
                    .padding()
                if isBusy {
                    ProgressView("Getting your book…")
                        .padding()
                }
            }
            .navigationTitle(book.title)
        }
        .sheet(isPresented: $showingReader) {
            NavigationStack {
                if let readerURL {
                    BookReaderView(fileURL: readerURL, title: book.title)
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
                alertMessage = "The PDF is saved in the app cache and can be read again while it remains on this device."
            }
        }
    }

    private func fetchBook(forceRefresh: Bool) async {
        guard let token = auth.token else {
            alertMessage = "Sign in to read this book."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            readerURL = try await libraryStore.downloadContent(bookID: book.id, token: token, forceRefresh: forceRefresh)
        } catch {
            alertMessage = error.localizedDescription
        }
    }
}

#Preview {
    BookDetailView(book: sampleBooks[0])
        .environmentObject(AuthStore())
}
