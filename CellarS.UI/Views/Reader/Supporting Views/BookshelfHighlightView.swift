//
//  BookshelfHighlightView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct BookshelfHighlightView: View {
    var body: some View {
        VStack(alignment: .leading) {
            Text("My Bookshelf")
                .font(.title2)
            
            HStack {
                Image("ITW")
                    .resizable()
                    .scaledToFit()
                    .clipShape(Rectangle())
                    .shadow(radius: 5, x: 5, y: 5)
                    .frame(width: 80, height: 100)
                
                VStack {
                    Image("TAA")
                        .resizable()
                        .scaledToFit()
                        .clipShape(Rectangle())
                        .shadow(radius: 5, x: 5, y: 5)
                        .frame(width: 100, height: 150)
                    
                    HStack {
                        VStack {
                            Image(systemName: "book")
                                .font(.title3)
                            Text("214/430")
                                .font(.caption)
                                .lineLimit(1)
                                .frame(minWidth: 50)
                                .layoutPriority(1)
                        }
                        
                        VStack {
                            ProgressView(value: 0.51)
                                .progressViewStyle(.linear)
                                .frame(width: 50, height: 8)
                                .tint(.green)
                            
                            Text("51%")
                                .font(.caption)
                        }
                    }
                }
                
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Author: James Kent")
                            .font(.caption)
                            .fontWeight(.bold)
                        
                        Text("Overview: Experiencing a recurring pattern of anxious thoughts or becoming gripped by worry over a sudden difficult situation can feel overwhelming. But you don’t have to stay under the control of your anxiety. You can create a specific plan to relieve your anxiety and stress—one that is just right for you. It’s what father-and-son authors Ronnie Kent (a medical doctor and behavioral specialist) and James Kent (a therapist) call The Anxiety Algorithm. It is based on Philippians 4:8 in the Bible and is supported by other passages of Scripture and trusted counseling techniques.")
                            .font(.caption2)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(width: 200)
                    .frame(minHeight: 80)
                }
            }
        }
    }
}

