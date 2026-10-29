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
            } else {
                AuthContainerView()
            }
        }
        .environmentObject(auth)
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
