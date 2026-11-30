//
//  AssignedBooksScrollView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-30.
//

import SwiftUI

struct AssignedBooksScrollView: View {
    let books: [Book]
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(books) { book in
                    VStack {
                        BookCoverView(source: book.coverImageUrl)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        Text(book.title)
                            .font(.caption2)
                            .lineLimit(2)
                            .frame(width: 80)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
