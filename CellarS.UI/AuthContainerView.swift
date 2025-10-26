//
//  AuthContainerView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI
//import SwiftUICore

struct AuthContainerView: View {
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
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if showSignUp {
                        Button {
                            withAnimation { showSignUp = false }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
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
