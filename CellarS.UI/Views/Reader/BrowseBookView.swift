//
//  BrowseBookView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-10-26.
//
//was looking at Astors code and noticed that there were a couple views simimlar to this that weren't structured the same:
//HomeView:  containshorizontally scrolling big covers from sampleBooks, a search bar at the top, dot indicator, and “Add To Library” button (frontend only not attached to anything)
//ExploreView: Shows top 3 books and "you may like" cards
//This is going to be slightly different because it will have a focused browse screen with a segmented scope that has all, library, and featured books, it will reference libraryList and sampleBooks, have a search feild, a simple list that has small cover images, and pushes to the BookDetailView Astor Created

import SwiftUI

struct BrowseBooksView: View {
    @State private var query = ""
    @State private var scope: Scope = .sample // I wanted the first books the user sees to be the the featured books (for profitability reasons), without this the picker wouldn't know what its picker andfrom experience, will not work!
    //might change this later to be .all so that they get a starting view of all the books but i will confer with teammates first

    enum Scope: String, CaseIterable, Identifiable {
        case all = "All Books"
        case library = "Library"
        case sample = "Featured Books"
        var id: String { rawValue } //use enums text value as id for the picker work
    }

    var data: [Book] {
        switch scope {
        case .all:     return libraryList + sampleBooks //returns featured + library books
        case .library: return libraryList
        case .sample:  return sampleBooks
        }
    }

    var filtered: [Book] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() //remove extra spaces
        
        if text.isEmpty{
            return data
        }// if the user didnt enter anything in the search bar just show them all the books
        var searchMatch: [Book] = [] //go through the list of books until you find one that matches swift
        
        
        //title.lowercased().contains(text) ---> make book title lower case and see if ot contains lowercase search word
        
        
        for book in data{
            let MatchingTitle = book.title.lowercased().contains(text)
            let MatchingAuthor = book.author.lowercased().contains(text)
            let MatchingGenre = book.genre.lowercased().contains(text)
            
            if MatchingTitle || MatchingAuthor || MatchingGenre {
                searchMatch.append(book)
            }
        }
        return searchMatch
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: 0xB7F9F5)
                    .edgesIgnoringSafeArea(.top)
                
                VStack(spacing: 10) {
                    Picker("", selection: $scope) {
                        ForEach(Scope.allCases) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    TextField("Search books, authors, genres", text: $query)
                        .textFieldStyle(.roundedBorder)
                        .padding(.horizontal)
                    
                    List(filtered, id: \.id) { book in
                        NavigationLink {
                            BookDetailView(book: book)
                        } label: {
                            BookListItem(book: book)
                        }
                    }
                    .listStyle(.plain)
                }
                .navigationTitle("Browse")
            }
        }
    }
}

#Preview {
    BrowseBooksView()
}
