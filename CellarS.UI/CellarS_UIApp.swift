//
//  CellarS_UIApp.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

@main
struct CellarS_UIApp: App {
    @StateObject private var auth = AuthStore(
        baseURL: APIConfiguration.baseURL
    )
    
    @AppStorage("cellars.appearance") private var appearance = 0
    @AppStorage("cellars.interfaceTextSize") private var interfaceTextSize = 1.0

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
                            InteractivePDFReaderView(
                                fileURL: url,
                                title: "Sample Book",
                                storageID: "sample-book"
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
            .environmentObject(auth)
            .preferredColorScheme(appearance == 1 ? .light : appearance == 2 ? .dark : nil)
            .dynamicTypeSize(interfaceTextSize < 0.90 ? .xSmall : interfaceTextSize < 0.98 ? .small : interfaceTextSize < 1.08 ? .medium : interfaceTextSize < 1.18 ? .large : interfaceTextSize < 1.30 ? .xLarge : .xxLarge)
        }
    }
}
