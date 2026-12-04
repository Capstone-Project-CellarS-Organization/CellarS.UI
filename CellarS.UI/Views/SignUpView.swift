//
//  SignUpView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct SignUpView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthStore
    @Binding var showSignUp: Bool

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var agreed = false
    @State private var error: String?
    @State private var role: UserRole = .reader

    private var themeBackground: Color { colorScheme == .dark ? .black : Color(hex: 0xB7F9F5) }
    private var brandColor: Color { colorScheme == .dark ? Color(hex: 0xB7F9F5) : Color(hex: 0x164B60) }
    private var fieldBackground: Color { colorScheme == .dark ? Color(white: 0.16) : .white }

    var body: some View {
        ZStack {
            themeBackground
                .ignoresSafeArea(edges: .all)

            ScrollView {
            VStack(spacing: 16) {

                VStack(spacing: 8) {
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                }

                VStack(spacing: 6) {
                    Text("Create your account")
                        .font(.title2.bold())
                    Text("Start your next reading chapter.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(brandColor)
                .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Full name")
                        .font(.subheadline.bold())

                    TextField("Enter your name", text: $name)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 50)
                        .background(fieldBackground)
                        .cornerRadius(12)
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Email address")
                        .font(.subheadline.bold())

                    TextField("Enter your email", text: $email)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 50)
                        .background(fieldBackground)
                        .cornerRadius(12)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .autocorrectionDisabled()
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Password")
                        .font(.subheadline.bold())

                    HStack {
                        Group {
                            if showPassword {
                                TextField("Enter your password", text: $password)
                            } else {
                                SecureField("Enter your password", text: $password)
                            }
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 50)
                        .background(fieldBackground)
                        .cornerRadius(12)

                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                .frame(width: 44, height: 44)
                                .accessibilityLabel(showPassword ? "Hide password" : "Show password")
                                .foregroundStyle(brandColor)
                        }
                    }
                }
                .padding(.horizontal)

                VStack(alignment: .leading) {
                    Text("Account type")
                        .font(.subheadline.bold())

                    Picker("", selection: $role) {
                        ForEach([UserRole.reader, .student, .publisher]) { role in
                            Text(role.rawValue).tag(role)
                        }
                    }
                    .pickerStyle(.menu)
                }
                .padding(.horizontal)

                Toggle(isOn: $agreed) {
                    Text("I have read and agree to the Terms & Conditions and Privacy Policy")
                        .font(.footnote)
                }
                .tint(.blue)
                .padding(.horizontal)
                .toggleStyle(.switch)

                if let error {
                    InlineError(error)
                }

                if auth.verificationEmail != nil {
                    VerificationNotice()

                    Button("Return to sign in") {
                        showSignUp = false
                    }
                }

                Button {
                    Task {
                        guard agreed else {
                            error = "You must agree to the terms."
                            return
                        }

                        do {
                            try await auth.register(
                                name: name,
                                email: email,
                                password: password,
                                role: role,
                                agreed: agreed
                            )

                            error = nil
                            password = ""
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                } label: {
                    Text(auth.isBusy ? "Please wait…" : "Sign up")
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 50)
                        .background(brandColor)
                        .foregroundStyle(colorScheme == .dark ? Color.black : Color.white)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
                .padding(.top, 10)
                .disabled(auth.isBusy)

                Button("Already have an account? Log in") {
                    withAnimation { showSignUp = false }
                }
                .foregroundStyle(brandColor)
                .frame(minHeight: 44)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 24)
            .frame(maxWidth: 500)
            .frame(maxWidth: .infinity)
            .foregroundStyle(Color.primary)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }
}

#Preview {
    @Previewable @State var showSignUp: Bool = true
    SignUpView(showSignUp: $showSignUp)
}
