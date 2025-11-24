//
//  ContentView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var auth = AuthStore()
    

    var body: some View {
        Group {
            if auth.isAuthenticated {
                switch auth.currentUser?.role {
                case .reader:
                    ReaderNavigationTabView()
                case .student:
                    StudentNavigationTabView()
                case .educator:
                    EducatorNavigationTabView()
                case .publisher:
                    PublisherNavigationTabView()
                case .admin:
                    AdminNavigationTabView()
                default:
                    ReaderNavigationTabView()
                }
            } else {
                AuthContainerView()
            }
        }
        .environmentObject(auth)
    }
}

#Preview {
    ContentView()
}
