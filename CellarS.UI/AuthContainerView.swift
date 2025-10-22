//
//  AuthContainerView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

struct AuthContainerView: View {
    @State private var showSignUp = false
    
    var body: some View {
        NavigationStack {
            VStack {
                if showSignUp {
                    
                } else {
                    LoginView(showSignUp: $showSignUp)
                }
            }
            .animation(.easeInOut, value: showSignUp)
        }
    }
}

#Preview {
    AuthContainerView()
}
