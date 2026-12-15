import SwiftUI

struct DismissedRecommendationsView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss

    @ObservedObject var store: RecommendationStore

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(
                        """
                        Restore a book to allow it in recommendations \
                        again. It may not appear immediately: availability \
                        and your other preferences still apply.
                        """
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }

                if store.isLoadingDismissed {
                    ProgressView("Loading books…")
                }

                if let message = store.actionNotice {
                    Text(message)
                        .foregroundStyle(.secondary)
                }

                if let error = store.dismissError {
                    Text(error)
                        .foregroundStyle(.red)
                }

                if let error = store.dismissedListError {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)

                        Button("Try again") {
                            Task {
                                await store.loadDismissed(
                                    token: auth.token
                                )
                            }
                        }
                    }
                }

                if store.hasLoadedDismissed
                    && store.dismissedBooks.isEmpty
                    && store.dismissedListError == nil {
                    ContentUnavailableView(
                        "No dismissed books",
                        systemImage: "books.vertical",
                        description: Text(
                            "Books you mark ‘Not interested’ will appear here."
                        )
                    )
                }

                ForEach(store.dismissedBooks) { book in
                    HStack(alignment: .top, spacing: 12) {
                        BookCoverView(
                            source: book.coverImageUrl
                        )
                        .frame(width: 48, height: 70)
                        .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 6) {
                            Text(book.title)
                                .font(.headline)

                            Text(book.author)
                                .font(.subheadline)

                            Button(
                                store.restoring.contains(book.id)
                                    ? "Restoring…"
                                    : "Restore"
                            ) {
                                Task {
                                    await store.restore(
                                        book.id,
                                        token: auth.token
                                    )
                                }
                            }
                            .buttonStyle(.bordered)
                            .disabled(store.isSaving)
                            .accessibilityLabel(
                                "Restore \(book.title) to recommendations"
                            )
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Not interested")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task(id: auth.token) {
                await store.loadDismissed(token: auth.token)
            }
            .refreshable {
                await store.loadDismissed(token: auth.token)
            }
        }
    }
}
