//
//  BookCardView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct BookCardView<Details: View>: View {
    let book: Book
    let index: Int
    @Binding var currentIndex: Int
    let canBorrow: Bool
    let isInLibrary: Bool
    let onBorrow: () -> Void
    let details: () -> Details
    
    var body: some View {
        GeometryReader { geometry in
            VStack {
                Image(book.coverImageUrl ?? "https://islandpress.org/files/default_book_cover_2015.jpg")
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(radius: 5, x: 5, y: 5)
                    .frame(width: UIScreen.main.bounds.width - 100, height: 320)
                    .scrollTransition { content, phase in
                        content
                            .opacity(phase.isIdentity ? 1 : 0.5)
                            .scaleEffect(y: phase.isIdentity ? 1 : 0.7)
                    }
                    .onAppear {
                        withAnimation {
                            currentIndex = index
                        }
                    }
                
                Text(book.title)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .frame(width: 120)
                
                ScrollView {
                    Text(book.description ?? "None")
                        .readerFont(.subheadline)
                        .multilineTextAlignment(.center)
                        .frame(width: 280)
                }
                
                details()
                    .buttonStyle(.bordered)
                    .padding(.top, 4)

                if canBorrow {
                    if isInLibrary {
                        Label("In My Library", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.green)
                    } else {
                        Button("Borrow") { onBorrow() }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                    }
                }
            }
            .onChange(of: geometry.frame(in: .global).midX) { newValue, _ in
                let screenMid = UIScreen.main.bounds.width / 2
                if abs(newValue - screenMid) < 50 {
                    currentIndex = index
                }
            }
        }
        .frame(width: UIScreen.main.bounds.width - 100)
    }
}
