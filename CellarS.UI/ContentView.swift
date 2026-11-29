//
//  ContentView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var auth = AuthStore(baseURL: APIConfiguration.baseURL)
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
                            \.useDyslexicFont,
                            auth.useDyslexicFont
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
}
