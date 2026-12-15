//
//  ResizableAsyncImageView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-30.
//

import SwiftUI

struct ResizableAsyncImageView: View {
    let imageUrl: URL
    
    var body: some View {
        AsyncImage(url: imageUrl) { phase in
            switch phase {
            case .empty:
                ProgressView()
                    .frame(width: 80, height: 120)
            case .success(let image):
                image
                    .resizable() // Apply resizable() to the loaded Image
                    .scaledToFit()
                    .frame(width: 80, height: 120) // Set a frame for the image
                    .clipped()
                    .cornerRadius(6)
            case .failure:
                Image(systemName: "photo") // Placeholder for failed loading
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 120)
                    .foregroundStyle(.gray.opacity(0.5))
            @unknown default:
                EmptyView()
            }
        }
    }
}

#Preview {
    ResizableAsyncImageView(imageUrl: URL(string: "https://example.com/image.jpg")!)
}
