//
//  SignUpView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct SignUpView: View {

    @EnvironmentObject var auth: AuthStore
    
    @Binding var showSignUp: Bool

    @State private var name: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var selectedRole: UserRole = .reader
    @State private var acceptedTerms: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                //No LOGO & Title

                Text("Your name:")
                TextField("Kevin#44910", text: $name)
                    .textFieldStyle(.roundedBorder)

                Text("Your email:")
                TextField("Kevin@gmail.com", text: $email)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .textFieldStyle(.roundedBorder)

                Text("Password:")
                SecureField("********", text: $password)
                    .textFieldStyle(.roundedBorder)

                //choose Identity
                Text("Identity:")
                    .padding(.top, 8)

                VStack(alignment: .leading, spacing: 8) {
                    roleRow(.reader)
                    roleRow(.student)
                    roleRow(.educator)
                    roleRow(.publisher)
                }

                Toggle(isOn: $acceptedTerms) {
                    Text("I have read and agree to the Terms & Conditions and Privacy Policy")
                }
                .padding(.top, 8)

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.footnote)
                }

                Button {
                    Task {
                        await handleSignUp()
                    }
                } label: {
                    Text("Sign Up")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(acceptedTerms ? Color.blue : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .disabled(!acceptedTerms)

                // Already have an account? Log In...
                Spacer()
            }
            .padding()
        }
    }

    // “radio button”
    @ViewBuilder
    private func roleRow(_ role: UserRole) -> some View {
        HStack {
            Image(systemName: selectedRole == role ? "largecircle.fill.circle" : "circle")
            Text(role.displayName)
        }
        .onTapGesture {
            selectedRole = role
        }
    }

    private func handleSignUp() async {
        guard acceptedTerms else {
            errorMessage = "Please accept Terms & Conditions first."
            return
        }

        do {
            try await auth.signUp(
                name: name,
                email: email,
                password: password,
                role: selectedRole
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
