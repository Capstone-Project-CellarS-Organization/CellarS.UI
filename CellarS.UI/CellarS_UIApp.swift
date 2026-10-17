//
//  CellarS_UIApp.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

@main
struct CellarS_UIApp: App {

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                VStack(spacing: 24) {

                    Text("CellarS")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Development Mode")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    NavigationLink {
                        ContentView()
                    } label: {
                        Label("Open CellarS App", systemImage: "books.vertical")
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)

                    if let url = Bundle.main.url(
                        forResource: "sample",
                        withExtension: "pdf"
                    ) {
                        NavigationLink {
                            SamplePDFTestView(
                                fileURL: url,
                                title: "Sample Book"
                            )
                        } label: {
                            Label("Sample PDF Test", systemImage: "doc.text")
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                        .buttonStyle(.bordered)
                    } else {
                        Text("Sample PDF not found")
                            .foregroundStyle(.red)
                    }
                }
                .padding()
                .navigationTitle("Developer Menu")
            }
        }
    }
}
