//
//  StudentClassView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-11-23.
//
import SwiftUI

struct StudentClassView: View {
   //since I dont have a backend yet ill brute force the assigned books by basically stealing them from the libraryList
    var assignedBooks: [Book] = [
        libraryList[0],
        libraryList[1],
        libraryList[2]
    ] //not ideal, good enough for now
    
    var body: some View {
        NavigationStack {
            List{
                Section("Current Class"){
                    Text("ENG 123 - Fiction and the Macbre for Dummies")
                    Text("Instructor: West Anderson")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                
                    Section("Assigned Reading"){
                        ForEach(assignedBooks){ book in
                            NavigationLink{
                                BookDetailView(book: book)
                            } label: {
                                BookListItem(book: book)
                            }
                        }
                    }
                }
                .navigationTitle("My Class")
            }
        }
    
}
