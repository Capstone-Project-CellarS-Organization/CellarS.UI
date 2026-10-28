//
//  TabView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct ReaderNavigationTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
            }
            Tab("Explore", systemImage: "safari") {
                ExploreView()
            }
            Tab("Browse", systemImage: "book.closed") {
                LibraryShelfDemoView()
            }
            Tab("Profile", systemImage: "person") {
                ProfileView()
            }
        }
    }
}

#Preview {
    ReaderNavigationTabView()
}
