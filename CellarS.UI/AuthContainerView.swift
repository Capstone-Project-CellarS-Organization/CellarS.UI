//
//  AuthContainerView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct AuthContainerView: View {

    @EnvironmentObject var auth: AuthStore
    @State private var showSignUp = false

    var body: some View {
        ZStack {
            if auth.isAuthenticated {
                // Logged in: Go to main tab
                NavigationTabView()
                    .environmentObject(auth)

            } else {
                // Not logged in: Display login page + registration pop-up.
                LoginView(showSignUp: $showSignUp)
                    .environmentObject(auth)
                    .sheet(isPresented: $showSignUp) {
                        SignUpView(showSignUp: $showSignUp)
                            .environmentObject(auth)
                    }
            }
        }
    }
}

#Preview {
    AuthContainerView()
        .environmentObject(AuthStore())
}
