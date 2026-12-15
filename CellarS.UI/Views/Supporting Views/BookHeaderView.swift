import SwiftUI

struct BookHeaderView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var textSize

    let book: Book
    var isReader = true
    var isInLibrary = true
    var onAddToLibrary: () -> Void = {}
    var onRead: () -> Void = {}
    var onDownload: () -> Void = {}

    private var layout: AnyLayout {
        if sizeClass == .regular && !textSize.isAccessibilitySize {
            return AnyLayout(HStackLayout(spacing: 24))
        }

        return AnyLayout(VStackLayout(spacing: 20))
    }

    var body: some View {
        layout {
            BookCoverView(
                source: book.coverImageUrl,
                contentMode: .fill,
                cornerRadius: 16
            )
            .frame(width: 160, height: 240)
            .shadow(
                color: .black.opacity(0.15),
                radius: 8,
                y: 4
            )

            VStack(alignment: .leading, spacing: 12) {
                Text(book.title)
                    .readerFont(.title2)
                    .fontWeight(.bold)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text("by \(book.author)")
                    .readerFont(.subheadline)
                    .foregroundStyle(.secondary)

                if !book.genre.isEmpty {
                    Text(book.genre)
                        .readerFont(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            .teal.opacity(0.12),
                            in: Capsule()
                        )
                }

                if isReader {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) {
                            actionButtons
                        }
                        .fixedSize(horizontal: true, vertical: false)

                        VStack(alignment: .leading, spacing: 12) {
                            actionButtons
                        }
                    }
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var actionButtons: some View {
        if isInLibrary {
            Button("Read", action: onRead)
                .buttonStyle(.borderedProminent)
                .tint(.green)

            Button("Download", action: onDownload)
                .buttonStyle(.borderedProminent)
                .tint(.blue)
        } else {
            Button("Borrow", action: onAddToLibrary)
                .buttonStyle(.borderedProminent)
                .tint(.green)
        }
    }
}
