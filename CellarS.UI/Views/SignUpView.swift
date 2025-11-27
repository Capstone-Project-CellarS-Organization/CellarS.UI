//
//  SignUpView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct SignUpView: View {
    //Injecting AuthStore into SignupView (Revised:)
    @EnvironmentObject private var auth: AuthStore
    @Binding var showSignUp: Bool
    
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var agreed = false
    @State private var error: String?
    @State private var role: UserRole = .reader
    
    var body: some View {
        ZStack {
            Color(hex: 0xF3F1EE)
                .ignoresSafeArea(edges: .all)
            
            VStack(spacing: 16) {
                
                // Logo
                VStack(spacing: 8) {
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 200, height: 200)
                        .foregroundStyle(.orange)
                }
                
                // Title
                Text("Create account")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.blue)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                
                // Name
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your name:")
                        .font(.subheadline.bold())
                    TextField("", text: $name)
                        .padding(10)
                        .background(.gray.opacity(0.2))
                        .cornerRadius(4)
                }
                .padding(.horizontal)
                
                // Email
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your email:")
                        .font(.subheadline.bold())
                    TextField("", text: $email)
                        .padding(10)
                        .background(.gray.opacity(0.2))
                        .cornerRadius(4)
                        .textInputAutocapitalization(.never)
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
                
                // Identity
                VStack(alignment: .leading) {
                    Text("Identity:")
                        .font(.subheadline.bold())
                    Picker("", selection: $role) {
                        ForEach(UserRole.allCases.filter { $0 != .admin }) { role in
                            Text(role.rawValue).tag(role)
                        }
                    }
                    .pickerStyle(.menu)
                }
                .padding(.horizontal)
                
                // Terms and conditions
                Toggle(isOn: $agreed) {
                    Text("I have read and agree to the Terms & Conditions and Privacy Policy")
                        .font(.footnote)
                }
                .tint(.blue)
                .padding(.horizontal)
                .toggleStyle(.button)
                
                // Error
                if let error {
                    InlineError(error)
                }
                
                // Sign up button
                Button {
                    Task {
                        guard agreed else {
                            error = "You must agree to the terms."
                            return
                        }
                        
                        do {
                            try await auth.register(name: name, email: email, password: password, role: role)
                            error = nil
                            showSignUp = false
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                } label: {
                     Text("Sign up")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
                .padding(.top, 10)
                
                Spacer()
                Spacer()
            }
            .padding(.horizontal)
        }
    }
}

#Preview {
    @Previewable @State var showSignUp: Bool = true
    SignUpView(showSignUp: $showSignUp)
}

