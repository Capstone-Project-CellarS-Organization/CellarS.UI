//
//  BookRowView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct PublisherBookRowView: View {
    let book: Book
    
    var body: some View {
        HStack(spacing: 12) {
            
            ResizableAsyncImageView(imageUrl: URL(string: book.coverImageUrl ?? "https://example.com/image.jpg")!)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.headline)
                    .lineLimit(2)
                
                Text(book.author)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                
                Text(book.genre)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                StatusBadge(status: book.status)
            }
            Spacer()
        }
        .padding(.vertical, 6)
    }
}

