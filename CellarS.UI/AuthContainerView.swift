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
        Group{
            if !auth.isAuthenticated{
                LoginView()
            }else if let user = auth.currentUser{
                switch user.role {
                case .reader:
                    ReaderRootView(user: user)
                case .publisher:
                    PublisherRootView(user: user)
                case .student:
                    StudentRootView(user: user)
                case .admin:
                    AdminRootView(user: user)
                case .educator:
                    EducatorRootView(user: user)
                }
            }else{
                LoginView()
            }
        }
    }
}

#Preview {
    AuthContainerView()
}
