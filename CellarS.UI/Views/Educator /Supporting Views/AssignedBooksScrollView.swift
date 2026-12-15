import SwiftUI

struct AssignedBooksScrollView: View {
    let books: [Book]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(books) { book in
                    VStack(spacing: 6) {
                        BookCoverView(source: book.coverImageUrl)
                            .frame(width: 80, height: 120)

                        Text(book.title)
                            .font(.caption2)
                            .lineLimit(2)
                            .frame(width: 80)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }
}
