//
//  PasswordField.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation
import SwiftUI

struct PasswordField: View {
    var label: String
    @Binding var text: String
    @Binding var showPassword: Bool
    
    init(_ label: String, text: Binding<String>, showPassword: Binding<Bool>) {
        self.label = label
        self._text = text
        self._showPassword = showPassword
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.subheadline).foregroundStyle(.secondary)
            HStack {
                Group {
                    if showPassword {
                        TextField("", text: $text)
                    } else {
                        SecureField("", text: $text)
                    }
                }
                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel(showPassword ? "Hide password" : "Show password")
            }
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
        }
    }
}
