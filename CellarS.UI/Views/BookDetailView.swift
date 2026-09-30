//
//  BookDetailView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct BookDetailView: View {
    let book: Book
    
    var body: some View {
        ZStack {
            Color(hex: 0xB7F9F5)
                .edgesIgnoringSafeArea(.top)
            
            VStack {
                ScrollView {
                    BookHeaderView(book: book)
                        .padding(.horizontal)
                        .padding(.top)
                    
                    Text(book.description ?? "None")
                        .readerFont(.subheadline)
                        .padding()
                }
            }
            .navigationTitle(book.title)
        }
    }
}


#Preview {
    BookDetailView(book: .init(id: 1, title: "The Insomnia Breakthrough", author: "Catherine Coleman", genre: "Health", description: "Imagine drifting into a deep, unbroken sleep with ease and waking up each day feeling refreshed and full of energy. This isn't an unreachable dream—it's entirely within your grasp. The advice in this book will help you get there!", coverImageUrl: "TIB", isbn: "", status: "Approved", publisherName: "Independently published", publishedAt: ""))
}
