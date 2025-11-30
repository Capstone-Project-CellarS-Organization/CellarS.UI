//
//  PublisherProfileView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-23.
//

import SwiftUI

struct PublisherProfileView: View {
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
    PublisherProfileView()
}
