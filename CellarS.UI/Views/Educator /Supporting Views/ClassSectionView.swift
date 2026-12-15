//
//  ClassSectionView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-30.
//

import SwiftUI

struct ClassSectionView: View {
    let classItem: ClassInformation
    
    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text(classItem.name)
                    .font(.headline)
                Text(classItem.code)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(classItem.students) students")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            AssignedBooksScrollView(books: classItem.assignedBooks)
        }
    }
}

#Preview {
    ClassSectionView(classItem: .init(name: "Python", code: "PROG10004", students: 20, assignedBooks: sampleBooks))
}
