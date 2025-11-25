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

    @State private var selectedRole: UserRole = .reader
    @State private var acceptedTerms: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // Title Description
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Create your CellarS account")
                            .font(.title3.bold())
                        Text("Choose how you’ll use CellarS. Your identity helps us tailor the reading experience and features you see.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }

                    // Identity Section
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Identity")
                            .font(.headline)

                        roleCard(.reader,
                                 description: "Discover and enjoy books for personal reading.")
                        roleCard(.student,
                                 description: "Track your course readings and study materials.")
                        roleCard(.educator,
                                 description: "Manage class reading lists and share materials.")
                        roleCard(.publisher,
                                 description: "Upload and manage titles for your readers.")
                    }

                    // Terms
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(isOn: $acceptedTerms) {
                            Text("I have read and agree to the Terms & Conditions and Privacy Policy.")
                        }
                        .font(.footnote)
                        .tint(.blue)

                        Text("You can change your preferences later in Settings.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.footnote)
                    }

                    // Sign Up buttom
                    Button {
                        handleSignUpButtonTapped()
                    } label: {
                        Text("Sign Up")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(acceptedTerms ? Color.blue : Color.gray.opacity(0.4))
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                    .disabled(!acceptedTerms)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Sign Up")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Role card

    @ViewBuilder
    private func roleCard(_ role: UserRole, description: String) -> some View {
        let isSelected = (selectedRole == role)

        Button {
            selectedRole = role
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? .blue : .secondary)

                VStack(alignment: .leading, spacing: 4) {
                    Text(role.displayName)
                        .font(.subheadline.bold())
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.blue.opacity(0.08) : Color.gray.opacity(0.08))
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Action

    private func handleSignUpButtonTapped() {
        guard acceptedTerms else {
            errorMessage = "Please accept the Terms & Conditions first."
            return
        }

        // Store the role in AuthStore
        auth.pendingRole = selectedRole

        // Open the Cognito registration page
        auth.startSignUpHostedUI()

        // Close the current pop-up window
        showSignUp = false
    }
}

#Preview {
    @Previewable @State var show = true
    SignUpView(showSignUp: $show)
        .environmentObject(AuthStore())
}
