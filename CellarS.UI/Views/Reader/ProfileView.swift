import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var textSize

    @StateObject private var shelf = ProfileLibraryStore()
    @State private var showSettings = false

    @AppStorage(CellarSDisplayPreferences.appearanceKey)
    private var appearance = 0

    @AppStorage(CellarSDisplayPreferences.textSizeKey)
    private var interfaceTextSize = 1.0

    private var panelColor: Color {
        colorScheme == .dark
            ? Color(uiColor: .secondarySystemBackground)
            : Color.white.opacity(0.5)
    }

    private var readingLayout: AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 16))
            : AnyLayout(
                HStackLayout(alignment: .top, spacing: 16)
            )
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .topTrailing) {
                (
                    colorScheme == .dark
                        ? Color.black
                        : Color(hex: 0xB7F9F5)
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        ProfileHeaderView()
                            .padding(20)
                            .background(
                                panelColor,
                                in: RoundedRectangle(cornerRadius: 24)
                            )

                        if let error = shelf.errorMessage {
                            Label(
                                error,
                                systemImage: "wifi.exclamationmark"
                            )
                            .readerFont(.footnote)
                            .foregroundStyle(.secondary)

                            Button("Try again") {
                                Task { await reload() }
                            }
                        }

                        currentlyReading
                        borrowedBooks
                        publishing
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 64)
                    .padding(.bottom, 32)
                    .frame(maxWidth: 820)
                    .frame(maxWidth: .infinity)
                }
                .task(id: auth.token) {
                    await reload()
                }
                .refreshable {
                    await reload()
                }

                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(
                            colorScheme == .dark
                                ? Color.white
                                : Color(hex: 0x164B60)
                        )
                        .frame(width: 44, height: 44)
                        .background(
                            colorScheme == .dark
                                ? Color(white: 0.18)
                                : .white.opacity(0.65),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Settings")
                .padding(.top, 8)
                .padding(.trailing, 18)
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack {
                    SettingsView()
                        .environmentObject(auth)
                }
                .preferredColorScheme(
                    CellarSDisplayPreferences.colorScheme(
                        for: appearance
                    )
                )
                .dynamicTypeSize(
                    CellarSDisplayPreferences.dynamicTypeSize(
                        for: interfaceTextSize
                    )
                )
            }
        }
    }

    private func reload() async {
        await shelf.load(
            token: auth.token,
            userID: auth.userID
        )
    }

    private var currentlyReading: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Currently reading")
                .readerFont(.title2)
                .fontWeight(.bold)
                .accessibilityAddTraits(.isHeader)

            if let book = shelf.currentBook,
               let progress = shelf.progress[book.id] {
                currentBookCard(book, progress: progress)
            } else if shelf.isLoading {
                ProgressView("Loading reading progress…")
            } else {
                Text(
                    shelf.errorMessage != nil
                        || shelf.progressNotice != nil
                    ? "Reading progress is currently unavailable."
                    : "Open one of your borrowed books to start reading. Your latest unfinished book will appear here."
                )
                .readerFont(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(
                    panelColor,
                    in: RoundedRectangle(cornerRadius: 20)
                )
            }

            if let notice = shelf.progressNotice {
                Text(notice)
                    .readerFont(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func currentBookCard(
        _ book: Book,
        progress: ProfileReadingProgress
    ) -> some View {
        NavigationLink {
            BookDetailView(book: book)
        } label: {
            VStack(alignment: .leading, spacing: 18) {
                readingLayout {
                    BookCoverView(
                        source: book.coverImageUrl,
                        contentMode: .fill,
                        cornerRadius: 12
                    )
                    .frame(width: 110, height: 165)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(book.title)
                            .readerFont(.headline)

                        Text(book.author)
                            .readerFont(.subheadline)
                            .foregroundStyle(.secondary)

                        ProgressView(
                            value: progress.progressPct,
                            total: 100
                        )
                        .tint(.green)
                        .accessibilityLabel("Reading progress")
                        .accessibilityValue(
                            "\(Int(progress.progressPct)) percent"
                        )

                        Text("\(Int(progress.progressPct))% read")
                            .readerFont(.caption)

                        if let page = progress.page, page > 0 {
                            Text("Page \(page)")
                                .readerFont(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                }

                Text(book.description ?? "No description available.")
                    .readerFont(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .lineLimit(4)

                Label(
                    "Open book details",
                    systemImage: "arrow.right.circle"
                )
                .readerFont(.subheadline)
                .foregroundStyle(.blue)
            }
            .padding(20)
            .background(
                panelColor,
                in: RoundedRectangle(cornerRadius: 24)
            )
        }
        .buttonStyle(.plain)
    }

    private var borrowedBooks: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Borrowed books")
                .readerFont(.title2)
                .fontWeight(.bold)
                .accessibilityAddTraits(.isHeader)

            if shelf.books.isEmpty {
                if shelf.isLoading {
                    ProgressView("Loading borrowed books…")
                } else if shelf.errorMessage == nil {
                    Text(
                        "No active loans yet. Borrow a book from Browse or Explore."
                    )
                    .readerFont(.subheadline)
                    .foregroundStyle(.secondary)
                }
            } else {
                Text(
                    "Showing \(min(shelf.books.count, 6)) of \(shelf.books.count) borrowed books"
                )
                .readerFont(.caption)
                .foregroundStyle(.secondary)

                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 18) {
                        ForEach(Array(shelf.books.prefix(6))) { book in
                            NavigationLink {
                                BookDetailView(book: book)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    BookCoverView(
                                        source: book.coverImageUrl,
                                        contentMode: .fill,
                                        cornerRadius: 12
                                    )
                                    .frame(width: 120, height: 180)

                                    Text(book.title)
                                        .readerFont(.subheadline)
                                        .fontWeight(.semibold)
                                        .lineLimit(2, reservesSpace: true)

                                    Text(book.author)
                                        .readerFont(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                .frame(
                                    width: 120,
                                    alignment: .topLeading
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private var publishing: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Publishing")
                .readerFont(.headline)

            NavigationLink {
                PublisherProfileView()
            } label: {
                Label(
                    auth.isPublisherProfile
                        ? "Publisher profile"
                        : "Become a publisher",
                    systemImage: "building.2"
                )
            }

            if auth.isPublisherProfile {
                Button {
                    auth.openPublisherWorkspace()
                } label: {
                    Label(
                        "Open publisher workspace",
                        systemImage: "arrow.right.circle"
                    )
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            panelColor,
            in: RoundedRectangle(cornerRadius: 24)
        )
    }
}
