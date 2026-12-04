//
//  AuthContainerView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI
//import SwiftUICore

struct AuthContainerView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var showSignUp = false
    
    var body: some View {
        NavigationStack {
            VStack {
                if showSignUp {
                    SignUpView(showSignUp: $showSignUp)
                } else {
                    LoginView(showSignUp: $showSignUp)
                }
            }
            .navigationTitle(showSignUp ? "Create account" : "Log In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if showSignUp {
                        Button {
                            withAnimation { showSignUp = false }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                    .accessibilityLabel("Back to login")
                            }
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    AuthContainerView()
}
