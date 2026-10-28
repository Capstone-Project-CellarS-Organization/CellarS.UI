import SwiftUI
import UIKit

struct LibraryBookshelfView: View {
    let books: [Book]

    @ObservedObject var order: LibraryShelfOrder

    let canReorder: Bool
    let onReturn: (Book) -> Void

    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var dragSession = UUID().uuidString

    private var sorted: [Book] {
        order.ordered(books)
    }

    private var rearranging: Bool {
        canReorder && order.sort == .custom
    }

    private var columns: [GridItem] {
        textSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [
                GridItem(
                    .adaptive(minimum: 130, maximum: 190),
                    spacing: 24
                )
            ]
    }

    var body: some View {
        ScrollView {
            LazyVGrid(
                columns: columns,
                alignment: .center,
                spacing: 28
            ) {
                ForEach(sorted) { book in
                    tile(book)
                }
            }
            .padding(20)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func tile(_ book: Book) -> some View {
        ShelfDropTarget(
            book: book,
            enabled: rearranging,
            payload: "\(dragSession):\(book.id)",
            onDrop: { items in
                let prefix = "\(dragSession):"

                guard rearranging,
                      items.count == 1,
                      items[0].hasPrefix(prefix),
                      let id = Int(
                        items[0].dropFirst(prefix.count)
                      ) else {
                    return false
                }

                return withAnimation(
                    reduceMotion ? nil : .easeInOut(duration: 0.2)
                ) {
                    order.move(
                        id,
                        onto: book.id,
                        books: books
                    )
                }
            }
        )
        .contextMenu {
            if rearranging {
                Button(
                    "Move earlier",
                    systemImage: "arrow.left"
                ) {
                    move(book, offset: -1)
                }
                .disabled(sorted.first?.id == book.id)

                Button(
                    "Move later",
                    systemImage: "arrow.right"
                ) {
                    move(book, offset: 1)
                }
                .disabled(sorted.last?.id == book.id)
            }

            Button(
                "Return book",
                systemImage: "arrow.uturn.backward",
                role: .destructive
            ) {
                onReturn(book)
            }
        }
        .accessibilityActions {
            if rearranging {
                Button("Move earlier") {
                    move(book, offset: -1)
                }

                Button("Move later") {
                    move(book, offset: 1)
                }
            }

            Button("Return book") {
                onReturn(book)
            }
        }
    }

    private func move(_ book: Book, offset: Int) {
        guard rearranging,
              let index = sorted.firstIndex(
                where: { $0.id == book.id }
              ),
              sorted.indices.contains(index + offset) else {
            return
        }

        withAnimation(
            reduceMotion ? nil : .easeInOut(duration: 0.2)
        ) {
            order.move(
                book.id,
                onto: sorted[index + offset].id,
                books: books
            )
        }
    }
}

private struct ShelfDropTarget: View {
    let book: Book
    let enabled: Bool
    let payload: String
    let onDrop: ([String]) -> Bool

    @State private var targeted = false

    var body: some View {
        Group {
            if enabled {
                link.draggable(payload)
            } else {
                link
            }
        }
        .padding(8)
        .background(
            enabled && targeted
                ? Color.accentColor.opacity(0.12)
                : Color.clear,
            in: RoundedRectangle(cornerRadius: 12)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    enabled && targeted
                        ? Color.accentColor
                        : .clear,
                    lineWidth: 2
                )
        }
        .dropDestination(for: String.self) { items, _ in
            enabled && onDrop(items)
        } isTargeted: {
            targeted = $0
        }
    }

    private var link: some View {
        NavigationLink {
            BookDetailView(book: book)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                ShelfCover(book: book)
                    .aspectRatio(
                        2.0 / 3.0,
                        contentMode: .fit
                    )
                    .frame(maxWidth: 190)
                    .frame(maxWidth: .infinity)
                    .shadow(
                        color: .black.opacity(0.15),
                        radius: 5,
                        x: 2,
                        y: 4
                    )
                    .padding(.bottom, 6)

                Text(book.title)
                    .readerFont(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )

                Text(book.author)
                    .readerFont(.subheadline)
                    .foregroundStyle(.secondary)

                Text(book.genre)
                    .readerFont(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(
            enabled
                ? "Opens details. Drag onto another book to reorder, or use the move actions."
                : "Opens book details"
        )
    }
}

private struct ShelfCover: View {
    let book: Book

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let value = book.coverImageUrl,
                   let url = URL(string: value),
                   ["https", "http"].contains(
                    url.scheme?.lowercased() ?? ""
                   ) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image
                                .resizable()
                                .scaledToFit()
                        } else {
                            placeholder
                        }
                    }
                } else if let value = book.coverImageUrl,
                          let image = UIImage(named: value) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else {
                    placeholder
                }
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
            .background(
                Color(uiColor: .secondarySystemGroupedBackground)
            )
            .clipShape(
                RoundedRectangle(cornerRadius: 5)
            )
        }
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        ZStack {
            Color.accentColor.opacity(0.10)

            Image(systemName: "book.closed")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
        }
    }
}
