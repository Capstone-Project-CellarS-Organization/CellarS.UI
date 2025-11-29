//
//  BookDatabaseView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-23.
//

import SwiftUI

struct BookManagementView: View {
    @EnvironmentObject private var auth: AuthStore
    
    @State private var books: [AdminBookDTO] = []
    @State private var isLoading: Bool = false
    @State private var error: String?
    
    var body: some View {
        NavigationStack {
            Group {
                
            }
        }
    }
}

#Preview {
    BookManagementView()
}
