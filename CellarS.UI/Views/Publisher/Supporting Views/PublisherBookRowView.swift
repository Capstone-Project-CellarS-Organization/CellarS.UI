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

#Preview {
    PublisherBookRowView(book: .init(id: 1, title: "The Insomnia Breakthrough", author: "Catherine Coleman", genre: "Health", description: "Imagine drifting into a deep, unbroken sleep with ease and waking up each day feeling refreshed and full of energy. This isn't an unreachable dream—it's entirely within your grasp. The advice in this book will help you get there!", coverImageUrl: "https://m.media-amazon.com/images/I/611rzgZ9v4L._SL1499_.jpg", isbn: "29437693746", status: "Approved", publisherName: "Independently published", publishedAt: ""))
}
