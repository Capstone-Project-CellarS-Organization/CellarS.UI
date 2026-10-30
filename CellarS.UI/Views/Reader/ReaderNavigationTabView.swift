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
                BrowseBooksView()
            }
            Tab("Publish", systemImage: "square.and.pencil") {
                ReaderPublishingWorkspaceView()
            }
            Tab("Profile", systemImage: "person") {
                ProfileView()
            }
        }
    }
}

private struct ReaderPublishingWorkspaceView: View {
    @State private var section = PublishingSection.upload

    var body: some View {
        VStack(spacing: 0) {
            Picker("Publishing", selection: $section) {
                Text("New book").tag(PublishingSection.upload)
                Text("My submissions").tag(PublishingSection.submissions)
            }
            .pickerStyle(.segmented)
            .padding()

            switch section {
            case .upload:
                PublisherUploadView()
            case .submissions:
                PubllisherBooksRepositoryView()
            }
        }
    }

    private enum PublishingSection {
        case upload
        case submissions
    }
}

