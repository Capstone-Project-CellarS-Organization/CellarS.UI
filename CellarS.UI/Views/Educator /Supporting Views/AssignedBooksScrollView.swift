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
                        AsyncImage(url: URL(string: book.coverImageUrl ?? "https://islandpress.org/files/default_book_cover_2015.jpg")) { phase in
                            switch phase {
                            case .empty:
                                ProgressView()
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                            case .failure:
                                Image(systemName: "photo")
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                            @unknown default:
                                EmptyView()
                            }
                            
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
}
