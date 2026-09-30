//
//  AdminNavigationTabView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-23.
//

import SwiftUI

struct AdminNavigationTabView: View {
    var body: some View {
        TabView {
            Tab("Users", systemImage: "person") {
                UserManagementView()
            }
            Tab("Books", systemImage: "book") {
                BookManagementView()
            }
            Tab("Pending", systemImage: "exclamationmark.triangle") {
                PendingBooksView()
            }
            Tab("Profile", systemImage: "person") {
                AdminProfileView()
            }
        }
    }
}

#Preview {
    AdminNavigationTabView()
}
