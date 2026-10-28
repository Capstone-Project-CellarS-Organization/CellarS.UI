//
//  LoginView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct LoginView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthStore

    @Binding var showSignUp: Bool

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @State private var error: String?

    var body: some View {
        ZStack {
            (colorScheme == .dark ? Color.black : Color(hex: 0xF3F1EE))
                .ignoresSafeArea(edges: .all)

            VStack(spacing: 18) {

                VStack(spacing: 8) {
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 200, height: 200)
                        .foregroundStyle(.orange)
                }

                Text("Log In")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.blue)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Email:")
                        .font(.subheadline.bold())

                    TextField("", text: $email)
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                        .padding(10)
                        .background(colorScheme == .dark ? Color(white: 0.16) : Color.gray.opacity(0.2))
                        .cornerRadius(4)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                }
                .padding(.horizontal)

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
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                        .padding(10)
                        .background(colorScheme == .dark ? Color(white: 0.16) : Color.gray.opacity(0.2))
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

                Button("Forgot your password?") {}
                    .font(.footnote)
                    .foregroundStyle(.gray)
                    .padding(.top, 2)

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
            .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
        }
    }
}

#Preview {
    @Previewable @State var showSignUp: Bool = false
    LoginView(showSignUp: $showSignUp)
}
