import SwiftUI
import Charts

private struct PublisherDashboard: Decodable {
    let totalBorrows: Int
    let uniqueReaders: Int
    let uniqueStudents: Int
    let books: [PublisherBookStats]
}

private struct PublisherBookStats: Decodable, Identifiable {
    let bookId: Int
    let title: String
    let author: String
    let coverImageUrl: String?
    let status: String
    let borrowCount: Int
    let activeLoans: Int
    let readerCount: Int
    let studentCount: Int
    let classCount: Int

    var id: Int { bookId }
}

struct PublisherAnalyticsView: View {
    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var dashboard: PublisherDashboard?
    @State private var loadedToken: String?
    @State private var requestID: UUID?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var updatedAt: Date?
    @State private var metric: Metric = .borrows

    private enum Metric: String, CaseIterable, Identifiable {
        case borrows = "Borrows"
        case readers = "Readers"
        case students = "Students"

        var id: String { rawValue }

        func count(_ book: PublisherBookStats) -> Int {
            switch self {
            case .borrows: book.borrowCount
            case .readers: book.readerCount
            case .students: book.studentCount
            }
        }
    }

    private struct LoadKey: Equatable {
        let token: String?
        let active: Bool
    }

    var body: some View {
        NavigationStack {
            List {
                VStack(alignment: .leading, spacing: 24) {
                    if isLoading {
                        ProgressView("Updating analytics…")
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)

                        Button("Try again") {
                            Task { await load() }
                        }
                        .disabled(isLoading)
                    }

                    if let dashboard,
                       loadedToken == auth.token {
                        content(dashboard)
                    }
                }
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
                .padding(20)
                .padding(.bottom, 30)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollBounceBehavior(.always, axes: .vertical)
            .background(
                themeBackground.ignoresSafeArea()
            )
            .navigationTitle("Analytics")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await load() }
                    } label: {
                        Label(
                            "Refresh analytics",
                            systemImage: "arrow.clockwise"
                        )
                    }
                    .disabled(isLoading)
                }
            }
            .refreshable {
                await load()
            }
            .task(id: LoadKey(
                token: auth.token,
                active: scenePhase == .active
            )) {
                guard scenePhase == .active else {
                    return
                }

                await load()
            }
        }
        .environmentObject(auth)
    }

    @ViewBuilder
    private func content(
        _ data: PublisherDashboard
    ) -> some View {
        Text("All recorded activity")
            .font(.headline)

        if let updatedAt {
            Text(
                "Updated \(updatedAt.formatted(date: .omitted, time: .standard))"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }

        LazyVGrid(
            columns: [
                GridItem(.adaptive(minimum: 140))
            ],
            spacing: 12
        ) {
            tile("Uploaded books", data.books.count)
            tile("Reader borrows", data.totalBorrows)
            tile("Distinct readers", data.uniqueReaders)
            tile("Distinct students", data.uniqueStudents)
        }

        Text(
            """
            Readers and students count accounts with saved \
            reading progress, not repeat opens or completed \
            reads. Each person counts once across your catalog \
            in these totals.
            """
        )
        .font(.footnote)
        .foregroundStyle(.secondary)

        if data.books.isEmpty {
            ContentUnavailableView(
                "No uploaded books",
                systemImage: "books.vertical",
                description: Text(
                    "Your books and their activity will appear here."
                )
            )
        } else {
            Text("Top books")
                .font(.title2.bold())

            Picker("Compare books by", selection: $metric) {
                ForEach(Metric.allCases) { item in
                    Text(item.rawValue)
                        .tag(item)
                }
            }
            .pickerStyle(.segmented)

            let top = data.books
                .filter { metric.count($0) > 0 }
                .sorted {
                    let lhs = metric.count($0)
                    let rhs = metric.count($1)

                    return lhs == rhs
                        ? $0.id < $1.id
                        : lhs > rhs
                }
                .prefix(5)

            if top.isEmpty {
                Text(
                    "No \(metric.rawValue.lowercased()) recorded yet."
                )
                .foregroundStyle(.secondary)
            } else {
                Chart(Array(top)) { book in
                    BarMark(
                        x: .value(
                            metric.rawValue,
                            metric.count(book)
                        ),
                        y: .value(
                            "Book",
                            "\(book.title) (#\(book.id))"
                        )
                    )
                    .foregroundStyle(.teal)
                    .annotation(position: .trailing) {
                        Text(metric.count(book).formatted())
                            .font(.caption)
                    }
                    .accessibilityLabel(book.title)
                    .accessibilityValue(
                        "\(metric.count(book)) \(metric.rawValue.lowercased())"
                    )
                }
                .chartXAxisLabel(metric.rawValue)
                .frame(
                    height: CGFloat(top.count * 58 + 40)
                )
            }

            Text("By book")
                .font(.title2.bold())

            Text(
                """
                Students access assigned class books; their \
                access does not create a reader loan. Class \
                assignments show current assignments.
                """
            )
            .font(.footnote)
            .foregroundStyle(.secondary)

            LazyVStack(spacing: 16) {
                ForEach(data.books) { book in
                    bookCard(book)
                }
            }
        }
    }

    private func tile(
        _ title: String,
        _ value: Int
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value.formatted())
                .font(.title.bold())

            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            .background,
            in: RoundedRectangle(cornerRadius: 16)
        )
        .accessibilityElement(children: .combine)
    }

    private func bookCard(
        _ book: PublisherBookStats
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                BookCoverView(source: book.coverImageUrl)
                    .frame(width: 55, height: 80)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(book.title)
                        .font(.headline)

                    Text(book.author)
                        .font(.subheadline)

                    Text(book.status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            LabeledContent(
                "Reader borrows",
                value: book.borrowCount.formatted()
            )

            LabeledContent(
                "Active loans",
                value: book.activeLoans.formatted()
            )

            LabeledContent(
                "Distinct readers",
                value: book.readerCount.formatted()
            )

            LabeledContent(
                "Distinct students",
                value: book.studentCount.formatted()
            )

            LabeledContent(
                "Class assignments",
                value: book.classCount.formatted()
            )
        }
        .padding()
        .background(
            .background,
            in: RoundedRectangle(cornerRadius: 16)
        )
    }

    @MainActor
    private func load() async {
        guard !Task.isCancelled else { return }

        let id = UUID()
        requestID = id
        errorMessage = nil

        if loadedToken != auth.token {
            dashboard = nil
            updatedAt = nil
        }

        guard let token = auth.token,
              (auth.role == .publisher || auth.role == .reader) else {
            dashboard = nil
            isLoading = false
            errorMessage = "Sign in with a reader or publisher account."
            return
        }

        isLoading = true

        defer {
            if requestID == id {
                isLoading = false
            }
        }

        do {
            var request = URLRequest(
                url: APIConfiguration.baseURL
                    .appendingPathComponent(
                        "publisher/analytics"
                    )
            )

            request.cachePolicy =
                .reloadIgnoringLocalCacheData
            request.timeoutInterval = 30

            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )

            let (data, response) =
                try await URLSession.shared.data(for: request)

            try Task.checkCancellation()

            guard requestID == id,
                  auth.token == token else {
                return
            }

            guard let http = response as? HTTPURLResponse else {
                throw URLError(.badServerResponse)
            }

            guard http.statusCode == 200 else {
                switch http.statusCode {
                case 401:
                    dashboard = nil
                    updatedAt = nil
                    errorMessage =
                        "Your session has expired. Please sign in again."

                case 403:
                    dashboard = nil
                    updatedAt = nil
                    errorMessage =
                        "Analytics requires an active, email-verified account with a publisher profile."

                default:
                    errorMessage =
                        "Analytics could not load (\(http.statusCode)). Please try again."
                }

                return
            }

            dashboard = try JSONDecoder().decode(
                PublisherDashboard.self,
                from: data
            )

            loadedToken = token
            updatedAt = Date()
        } catch {
            guard requestID == id,
                  auth.token == token,
                  !Task.isCancelled,
                  !(error is CancellationError),
                  (error as? URLError)?.code != .cancelled else {
                return
            }

            errorMessage =
                "Analytics could not load. \(error.localizedDescription)"
        }
    }
}
