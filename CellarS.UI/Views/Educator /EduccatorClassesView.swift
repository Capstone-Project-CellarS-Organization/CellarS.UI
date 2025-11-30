//
//  EduccatorClassesView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-11-23.
//

import SwiftUI
struct EduccatorClassesView: View {
    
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
                    ClassSectionView(classItem: c)
                }
            }
            .navigationTitle("My Classes")
        }
    }
}

#Preview {
    EduccatorClassesView()
}
              
        
