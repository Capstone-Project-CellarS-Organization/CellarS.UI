//
//  BookListItem.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-10-26.
//

import SwiftUI

struct BookListItem: View {
    let book: Book
    var body: some View {
        HStack(spacing: 12) {
            Image(book.coverImageUrl ?? "https://islandpress.org/files/default_book_cover_2015.jpg")
                .resizable()
                .scaledToFit()
                .frame(width: 56, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .shadow(radius: 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.headline)
                    .lineLimit(2)
                Text(book.author)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(book.genre)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    BookListItem(book: sampleBooks.first!)
        .padding()
}
