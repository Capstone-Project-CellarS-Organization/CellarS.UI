import SwiftUI

struct BookHeaderView: View {
    let book: Book
    var isReader = true
    var isInLibrary = true
    var canReturn = false
    var onAddToLibrary: () -> Void = {}
    var onRead: () -> Void = {}
    var onSaveOffline: () -> Void = {}
    var onReturn: () -> Void = {}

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
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 12) {
                                    Button("Read", action: onRead)
                                        .buttonStyle(.borderedProminent)
                                        .tint(.green)
                                    Button("Save Offline", action: onSaveOffline)
                                        .buttonStyle(.borderedProminent)
                                        .tint(.blue)
                                }
                                if canReturn {
                                    Button("Return Book", action: onReturn)
                                        .buttonStyle(.bordered)
                                        .tint(.red)
                                }
                            }
                        } else {
                            Button("Borrow", action: onAddToLibrary)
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
