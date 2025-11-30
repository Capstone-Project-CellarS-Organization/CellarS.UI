//
//  AdminProfileView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-30.
//

import SwiftUI

struct AdminProfileView: View {
    @EnvironmentObject private var auth: AuthStore
    
    var body: some View {
        LogoutButton {
            Task {
                await auth.logout()
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 16)
    }
}

#Preview {
    AdminProfileView()
}
