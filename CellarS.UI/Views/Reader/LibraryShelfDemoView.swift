import SwiftUI

struct LibraryShelfDemoView: View {
    @StateObject private var order = LibraryShelfOrder()
    @StateObject private var demoAuth = AuthStore()

    @State private var books: [Book] = sampleBooks + myBook

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack {
                    Text("\(books.count) demo books")
                        .foregroundStyle(.secondary)

                    Spacer()

                    Menu {
                        Picker(
                            "Sort books",
                            selection: Binding(
                                get: { order.sort },
                                set: { order.setSort($0) }
                            )
                        ) {
                            ForEach(LibrarySort.allCases) { sort in
                                Text(sort.rawValue)
                                    .tag(sort)
                            }
                        }
                    } label: {
                        Label(
                            order.sort.rawValue,
                            systemImage: "arrow.up.arrow.down"
                        )
                    }
                }
                .padding(.horizontal)

                if order.sort == .custom {
                    Text("Hold a cover and drag it onto another book.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }

                if order.canUndo && order.sort == .custom {
                    Button("Undo last move") {
                        order.undo()
                    }
                }

                LibraryBookshelfView(
                    books: books,
                    order: order,
                    canReorder: true,
                    onReturn: { book in
                        // Demo only: removes the book from this screen.
                        books.removeAll { $0.id == book.id }
                    }
                )
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Demo Library")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Restore books") {
                        books = sampleBooks + myBook
                        order.synchronize(books)
                    }
                }
            }
            .task {
                // Separate storage key from any real account.
                order.configure(
                    userID: "demo-reader",
                    api: URL(string: "https://shelf-demo.invalid/api")!
                )

                order.synchronize(books)
            }
        }
        // Keep demo navigation separate from your signed-in account.
        .environmentObject(demoAuth)
    }
}

#Preview {
    LibraryShelfDemoView()
}
