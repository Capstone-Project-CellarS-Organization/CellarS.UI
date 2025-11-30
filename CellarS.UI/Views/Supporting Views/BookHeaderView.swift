//
//  BookHeaderView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct BookHeaderView: View {
    let book: Book
    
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
                
                HStack(spacing: 20) {
                    Button("Read") {
                        // TODO: open reader
                    }
                    .buttonStyle(.bordered)
                    .foregroundStyle(.white)
                    .background(.green)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    
                    Button("Download") {
                        // TODO: download book
                    }
                    .buttonStyle(.bordered)
                    .foregroundStyle(.white)
                    .background(.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .padding(.top)
            }
        }
    }
}

