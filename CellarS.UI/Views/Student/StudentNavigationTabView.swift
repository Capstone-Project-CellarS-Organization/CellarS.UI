//
//  StudentNavigationTabView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-11-23.
//
import SwiftUI

struct StudentNavigationTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
            }
            Tab("Class", systemImage: "person.3") {
                StudentClassView()
            }
            Tab("Library", systemImage: "book.closed") {
                LibraryView()
            }
            Tab("Profile", systemImage: "person") {
                ProfileView()
            }
        }
    }
}
#Preview {
    StudentNavigationTabView()
}

