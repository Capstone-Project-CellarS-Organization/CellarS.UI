//
//  LoginView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct LoginView: View {
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @State private var rememberMe: Bool = false
    @State private var error: String?
    
    var body: some View {
        VStack(spacing: 16) {
            Group {
                LabeledField("Username or Email", text: $email, keyboard: .emailAddress)
                PasswordField("Password", text: $password, showPassword: $showPassword)
            }
            .textInputAutocapitalization(.never)
            
            Toggle(isOn: $rememberMe) {
                Text("Remember me on this device")
            }
            .font(.subheadline)
            .tint(.blue)
            .padding(.top, 4)
            
            Button(action: {}) {
                Text("Forgot your password?")
                    .font(.footnote)
            }
            
            if let error {
                InlineError(error)
            }
        }
        .padding(.horizontal)
    }
}

#Preview {
    LoginView()
}
