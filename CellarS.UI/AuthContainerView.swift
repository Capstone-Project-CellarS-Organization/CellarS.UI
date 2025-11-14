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
                // 已登录：进入主 Tab
                NavigationTabView()
                    .environmentObject(auth)

            } else {
                // 未登录：显示登录页 + 注册弹窗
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
