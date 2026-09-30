//
//  PendingBookRowView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-12-01.
//

import SwiftUI

struct PendingBookRowView: View {
    let book: AdminBookDTO
    let onApprove: () -> Void
    let onReject: () -> Void
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            
            HStack(spacing: 12) {
                
                /*
                ResizableAsyncImageView(imageUrl: URL(string: book.coverImageUrl ?? "https://example.com/image.jpg")!)
                    .frame(width: 80, height: 120)
                 */
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(book.title)
                        .font(.headline)
                        .lineLimit(2)
                    
                    Text(book.author)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                    
                    /*
                    Text(book.genre)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                     */
                    
                    Text(book.publisherName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    StatusBadge(status: book.status)
                }
                
                Spacer()
                
                VStack(spacing: 30) {
                    Button("Approve") {
                        onApprove()
                    }
                    .font(.caption)
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    
                    Button("Reject") {
                        onReject()
                    }
                    .font(.caption)
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(.white)
                    .buttonBorderShape(.capsule)
                    .tint(.red)

                }
                .padding(.bottom, 6)
                .padding(.trailing, 6)
                .padding()
            }
            .padding(.vertical, 6)
        }
    }
}

#Preview {
    PendingBookRowView(book: .init(bookId: 1, title: "The Insomnia Breakthrough", author: "Catherine Coleman", publisherName: "Independently published", status: "Approved"), onApprove: {}, onReject: {})
}
