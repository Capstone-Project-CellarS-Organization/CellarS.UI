//
//  LabeledField.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation
import SwiftUI

struct LabeledField: View {
    var label: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    
    init(_ label: String, text: Binding<String>, keyboard: UIKeyboardType = .default) {
        self.label = label
        self._text = text
        self.keyboard = keyboard
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            TextField("", text: $text)
                .keyboardType(keyboard)
                .padding(12)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
        }
    }
}
