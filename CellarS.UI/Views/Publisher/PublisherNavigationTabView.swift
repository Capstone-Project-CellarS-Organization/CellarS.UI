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
                PublisherHomeView()
            }
            Tab("Profile", systemImage: "person") {
                PublisherProfileView()
            }
        }
    }
}

#Preview {
    PublisherNavigationTabView()
}
