//
//  PublisherTabView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-23.
//

import SwiftUI

struct PublisherNavigationTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                PublisherUploadView()
            }

            Tab("Books", systemImage: "books.vertical") {
                PubllisherBooksRepositoryView()
            }

            Tab("Analytics", systemImage: "chart.bar.xaxis") {
                PublisherAnalyticsView()
            }

            Tab("Profile", systemImage: "person") {
                NavigationStack {
                    PublisherProfileView()
                }
            }
        }
    }
}

#Preview {
    PublisherNavigationTabView()
        .environmentObject(
            AuthStore(baseURL: APIConfiguration.baseURL)
        )
}
