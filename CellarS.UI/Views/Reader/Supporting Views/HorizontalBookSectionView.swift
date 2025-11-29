//
//  HorizontalBookSectionView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct HorizontalBooksSectionView: View {
    let title: String
    let images: [String]
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.title2)
            
            ScrollView(.horizontal) {
                HStack {
                    ForEach(images.indices, id: \.self) { index in
                        Image(images[index])
                            .resizable()
                            .scaledToFit()
                            .clipShape(Rectangle())
                            .shadow(radius: 5, x: 5, y: 5)
                            .frame(width: 100, height: 150)
                    }
                }
            }
        }
    }
}

