//
//  ContentView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if auth.isAuthenticated {
                if auth.role == .reader && auth.isViewingPublisherWorkspace {
                    PublisherNavigationTabView()
                } else {
                switch auth.role {
                case .reader:
                    ReaderNavigationTabView()
                        .readerFont()
                        .environment(
                            \.readerFontChoice,
                            auth.fontPreference
                        )
                case .student:
                    StudentNavigationTabView()
                case .educator:
                    EducatorNavigationTabView()
                case .publisher:
                    PublisherNavigationTabView()
                case .admin:
                    AdminNavigationTabView()
                }
                }
            } else {
                AuthContainerView()
            }
        }
        .environmentObject(auth)
        .task(id: auth.userID) {
            if auth.userID != nil { await auth.loadPublisherProfile() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await auth.refreshSession()
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(
            AuthStore(baseURL: APIConfiguration.baseURL)
        )
}
