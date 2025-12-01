//
//  SelectableTextView.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-12-01.
//

import SwiftUI
import UIKit

struct SelectableTextView: UIViewRepresentable {
    let text: String
    @Binding var selectedText: String
    
    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.isEditable = false
        textView.isSelectable = true
        textView.isScrollEnabled = true
        textView.showsVerticalScrollIndicator = true
        textView.backgroundColor = .clear
        textView.text = text
        textView.font = UIFont.systemFont(ofSize: 15)
        textView.textColor = .black
        textView.textContainerInset = UIEdgeInsets(top: 24, left: 20, bottom: 24, right: 20)
        textView.delegate = context.coordinator
        
        return textView
    }
    
    func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }
    
    final class  Coordinator: NSObject, UITextViewDelegate {
        var parent: SelectableTextView
        
        init(parent: SelectableTextView) {
            self.parent = parent
        }
        
        func textViewDidChangeSelection(_ textView: UITextView) {
            if let range = textView.selectedTextRange,
               let selected = textView.text(in: range) {
                parent.selectedText = selected
            } else {
                parent.selectedText = ""
            }
        
        }
    }
}


