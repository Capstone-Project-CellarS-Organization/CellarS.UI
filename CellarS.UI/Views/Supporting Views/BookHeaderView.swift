import SwiftUI

struct BookHeaderView: View {
    let book: Book
    var isReader = true
    var isInLibrary = true
    var onAddToLibrary: () -> Void = {}
    var onRead: () -> Void = {}
    var onDownload: () -> Void = {}

    var body: some View {
        HStack(spacing: 10) {
            Image(book.coverImageUrl ?? "https://islandpress.org/files/default_book_cover_2015.jpg")
                .resizable()
                .scaledToFit()
                .frame(width: 150, height: 250)

            VStack(alignment: .leading, spacing: 8) {
                Text(book.title)
                    .font(.title)
                Text("by \(book.author)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if isReader {
                    HStack(spacing: 12) {
                        if isInLibrary {
                            Button("Read", action: onRead)
                                .buttonStyle(.borderedProminent)
                                .tint(.green)
                            Button("Download", action: onDownload)
                                .buttonStyle(.borderedProminent)
                                .tint(.blue)
                        } else {
                            Button("Add to Library", action: onAddToLibrary)
                                .buttonStyle(.borderedProminent)
                                .tint(.green)
                        }
                    }
                    .padding(.top)
                }
            }
        }
    }
}
