//
//  BookCoverView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2026-12-01.
//


import SwiftUI
import UIKit

struct BookCoverView: View {
    let source: String?

    private var coverSource: String {
        source?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var remoteURL: URL? {
        guard let url = URL(string: coverSource),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    var body: some View {
        Group {
            if let remoteURL {
                AsyncImage(url: remoteURL) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    case .success(let image):
                        image.resizable().scaledToFit()
                    case .failure:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
            } else if !coverSource.isEmpty, let image = UIImage(named: coverSource) {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                placeholder
            }
        }
    }

    private var placeholder: some View {
        Image(systemName: "book.closed")
            .resizable()
            .scaledToFit()
            .foregroundStyle(.secondary)
            .padding(12)
            .accessibilityLabel("Cover unavailable")
    }
}
