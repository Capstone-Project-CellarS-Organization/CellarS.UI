//
//  BookDetailView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct BookDetailView: View {
    var book: Book
    
    var body: some View {
        ZStack {
            AppBackground()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    
                    HStack(alignment: .top, spacing: 16) {
                        Image(book.image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 140, height: 220)
                            .cornerRadius(4)
                            .shadow(radius: 4)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            // title
                            Text(book.title)
                                .font(.title3)
                                .fontWeight(.semibold)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                            
                            // author
                            Text("by \(book.author)")
                                .font(.subheadline)
                                .foregroundColor(.primary)
                            
                            
                            // buttons
                            HStack(spacing: 12) {
                                NavigationLink {
                                    ReadingView()
                                } label: {
                                    Text("Continue")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 6)
                                        .background(Color.green)
                                        .clipShape(RoundedRectangle(cornerRadius: 14))
                                        .fixedSize()
                                }
                                
                                Button {
                                    // download action
                                } label: {
                                    Text("Download")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 6)
                                        .background(Color.blue)
                                        .clipShape(RoundedRectangle(cornerRadius: 14))
                                        .fixedSize()
                                }
                            }
                            .padding(.top, 4)
                        }
                        
                        .frame(maxWidth: 200, alignment: .leading)
                        
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 16)
                    
                  
                    VStack(alignment: .leading, spacing: 8) {
                        
                        Text("About this book")
                            .font(.headline)
                        
                        Text(book.description)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Products related to this item")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(0..<relatedBooks.count, id: \.self) { index in
                                    let related = relatedBooks[index]
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Image(related.image)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 140, height: 190)
                                            .clipShape(Rectangle())
                                            .shadow(radius: 3)
                                        
                                        Text(related.title)
                                            .font(.caption)
                                            .lineLimit(2)
                                        
                                        Text(related.author)
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                        
                                        HStack(spacing: 2) {
                                            ForEach(0..<5, id: \.self) { _ in
                                                Image(systemName: "star.fill")
                                                    .font(.caption2)
                                                    .foregroundColor(.orange)
                                            }
                                        }
                                        
                                        Text("$21.99")
                                            .font(.caption2)
                                    }
                                    .frame(width: 150, alignment: .leading)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 16)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}


#Preview {
    BookDetailView(book: .init(title: "The Return of the King", author: "J.R.R. Tolkien", genre: "Fantasy", description: "Concluding the story of The Hobbit, this is the final part of Tolkien’s epic masterpiece, The Lord of the Rings, featuring a striking black cover based on Tolkien’s own design, the definitive text, and a detailed map of Middle-earth. The armies of the Dark Lord Sauron are massing as his evil shadow spreads even wider. Men, Dwarves, Elves and Ents unite forces to do battle against the Dark. Meanwhile, Frodo and Sam struggle further into Mordor, guided by the treacherous creature Gollum, in their heroic quest to destroy the One Ring… JRR Tolkien’s great work of imaginative fiction has been labelled both a heroic romance and a classic fantasy fiction. By turns comic and homely, epic and diabolic, the narrative moves through countless changes of scene and character in an imaginary world which is totally convincing in its detail. Tolkien created a vast new mythology in an invented world which has proved timeless in its appeal.", image: "TROTK"))
}
