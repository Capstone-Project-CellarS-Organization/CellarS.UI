//
//  EduccatorClassesView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-11-23.
//

import SwiftUI
struct EduccatorClassesView: View {
    struct ClassInformation: Identifiable{
        var id = UUID()
        var name: String
        var code: String
        var students: Int
        var assignedBooks: [Book]
    }
    
    let classes: [ClassInformation] = [
        .init(name: "ENG 123 - Fiction and the Macbre for Dummies", code: "ENG123", students: 24, assignedBooks: Array(libraryList.prefix(2))),
        .init(name: "ENG 205 – Fantasy Worlds and Knights of the Round Table",
                   code: "ENG205",
                   students: 18,
                   assignedBooks: Array(sampleBooks.prefix(2)))
    ]
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(classes) { c in
                    Section {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(c.name)
                                .font(.headline)
                            Text(c.code)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text("\(c.students) students")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(c.assignedBooks) { book in
                                    VStack {
                                        Image(book.coverImageUrl)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 80, height: 120)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .shadow(radius: 3)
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
            .navigationTitle("My Classes")
        }
    }
}

#Preview {
    EduccatorClassesView()
}
              
        
