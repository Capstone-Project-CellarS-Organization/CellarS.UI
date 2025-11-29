//
//  ReaderGuideView.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-29.
//

import SwiftUI

struct ReaderGuideView: View {
    var body: some View {
        ZStack {
            AppBackground()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Reader’s Guide")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        Text("Learn how to get the best reading experience with CellarS — from opening your first book to using AI tools.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
         
                    GuideCard(
                        icon: "book.fill",
                        title: "Getting started with reading",
                        description: "Open books, move between chapters, and never lose your place.",
                        bullets: [
                            "Tap any book in **My Book** or **Library** to open it.",
                            "Swipe left or right, or use the bottom scrubber, to switch pages.",
                            "Use the **bookmark icon** to save important pages.",
                            "Your last page is saved automatically — no manual saving needed."
                        ]
                    )
         
                    GuideCard(
                        icon: "textformat.size",
                        title: "Customize your reading view",
                        description: "Make reading comfortable for your eyes in any environment.",
                        bullets: [
                            "Tap the **Aa** or settings icon inside the reader to open text options.",
                            "Adjust **font size**, **line spacing**, and **margin width**.",
                            "Switch between **Light / Dark / Automatic** appearance.",
                            "Use **Text size** in Settings to change global text across the app."
                        ]
                    )
                    
                    GuideCard(
                        icon: "highlighter",
                        title: "Highlights & notes",
                        description: "Mark important ideas and keep your thoughts organised.",
                        bullets: [
                            "Long-press on any word, then drag to select a full sentence or paragraph.",
                            "Choose **Highlight** to mark the text in colour.",
                            "Choose **Note** to attach your own comment or summary.",
                            "View all your highlights and notes from the book’s menu."
                        ]
                    )
                    
                    GuideCard(
                        icon: "sparkles",
                        title: "AI reading tools",
                        description: "Use AI to simplify, explain, or translate difficult passages.",
                        bullets: [
                            "Select a paragraph and tap **AI Simplify** to see a easier version of the text.",
                            "Use **AI Explain** to get a clear explanation in everyday language.",
                            "If available, choose **Translate** to see the text in another language.",
                            "Remember: AI is a helper — always double-check important information."
                        ]
                    )
                
                    GuideCard(
                        icon: "tray.full",
                        title: "Manage your library",
                        description: "Keep your collection organised and ready to read anywhere.",
                        bullets: [
                            "Tap **Add to Library** on book details pages to save a book.",
                            "Use **My Book** and **My Collection** on your profile to browse what you own.",
                            "Download books for offline reading when you have Wi-Fi.",
                            "Remove a book from your device to free space — you can download again anytime."
                        ]
                    )
               
                    GuideCard(
                        icon: "clock.badge.checkmark",
                        title: "Tips for better reading",
                        description: "Small habits can make your reading time more focused and enjoyable.",
                        bullets: [
                            "Use **Dark Mode** at night to reduce eye strain.",
                            "Set a goal like **25 minutes of focused reading** with short breaks.",
                            "Highlight only the most important ideas so your notes stay clean.",
                            "Use CellarS as a place to read deeply — not just scroll quickly."
                        ]
                    )
                
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Need more help?")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Text("If something doesn’t work as expected, you can check **Frequently asked questions** in Settings or contact our support team.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(14)
                    .padding(.horizontal)
                    
                    Spacer(minLength: 24)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Reader's Guide")
        .navigationBarTitleDisplayMode(.inline)
    }
}


struct GuideCard: View {
    let icon: String
    let title: String
    let description: String
    let bullets: [String]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundColor(.blue)
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            
            Text(description)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 6) {
                ForEach(bullets, id: \.self) { bullet in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundColor(.blue)
                            .padding(.top, 1)
                        
                        Text(.init(bullet))   
                            .font(.footnote)
                            .foregroundColor(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }
}

#Preview {
    NavigationStack {
        ReaderGuideView()
    }
}
