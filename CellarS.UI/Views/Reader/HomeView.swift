//
//  HomeView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct HomeView: View {
    @State private var searchText: String = ""
    @State private var currentIndex: Int = 0
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: 0xB7F9F5)
                    .edgesIgnoringSafeArea(.top)
                
                VStack {
                    SearchBar(searchText: $searchText)
                        .padding()
                    
                    carousel
                    
                    pageIndicator
                        .padding(.bottom, 50)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Text("Home")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                }
            }
        }
    }
    
    // MARK: - Subviews
    
    @ViewBuilder
    private var carousel: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 25) {
                ForEach(sampleBooks.indices, id: \.self) { index in
                    BookCardView(
                        book: sampleBooks[index],
                        index: index,
                        currentIndex: $currentIndex
                    )
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(50, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
    }
    
    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(sampleBooks.indices, id: \.self) { dotIndex in
                Circle()
                    .frame(width: 10, height: 10)
                    .foregroundColor(
                        dotIndex == currentIndex ? .black : .gray.opacity(0.5)
                    )
            }
        }
    }
}


#Preview {
    HomeView()
}
