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
                if let url = Bundle.main.url(
                    forResource: "sample",
                    withExtension: "pdf"
                ) {
                    BookReaderView(
                        fileURL: url,
                        title: "Sample Book"
                    )
                } else {
                    Text("Sample PDF not found")
                }
            }
        }
    }
}
