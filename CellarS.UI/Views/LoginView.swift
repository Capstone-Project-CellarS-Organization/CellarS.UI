//
//  LoginView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthStore

    @Binding var showSignUp: Bool
    
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @State private var error: String?
    
    var body: some View {
        ZStack {
            // Background colour
            Color(hex: 0xF3F1EE)
                .ignoresSafeArea(edges: .all)
            
            ScrollView {
            VStack(spacing: 18) {
                
                // Logo
                VStack(spacing: 8) {
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 200, height: 200)
                        .foregroundStyle(.orange)
                }
                
                // Title
                Text("Log In")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.blue)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                
                // Email
                VStack(alignment: .leading, spacing: 6) {
                    Text("Email:")
                        .font(.subheadline.bold())
                    TextField("", text: $email)
                        .padding(10)
                        .background(.gray.opacity(0.2))
                        .cornerRadius(4)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                }
                .padding(.horizontal)
                
                // Password
                VStack(alignment: .leading, spacing: 6) {
                    Text("Password:")
                        .font(.subheadline.bold())
                    HStack {
                        Group {
                            if showPassword {
                                TextField("", text: $password)
                            } else {
                                SecureField("", text: $password)
                            }
                        }
                        .padding(10)
                        .background(.gray.opacity(0.2))
                        .cornerRadius(4)
                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                .foregroundStyle(.gray)
                        }
                    }
                }
                .padding(.horizontal)
                
                // Forgot password
                Button("Forgot your password?") {}
                    .font(.footnote)
                    .foregroundStyle(.gray)
                    .padding(.top, 2)
                
                // Sign up link
                HStack(spacing: 4) {
                    Text("Don't have an account?")
                    Button("Click here") {
                        withAnimation {
                            showSignUp = true
                        }
                    }
                }
                
                if let error {
                    InlineError(error)
                }

                if auth.verificationEmail != nil {
                    VerificationNotice()
                }
                
                // Log in button
                Button {
                    Task {
                        do {
                            try await auth.login(email: email, password: password)
                            password = ""
                            error = nil
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                } label: {
                    Text(auth.isBusy ? "Please wait…" : "Log In")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
                .padding(.top, 10)
                .disabled(auth.isBusy)
                
                Spacer()
                Spacer()
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }
}

