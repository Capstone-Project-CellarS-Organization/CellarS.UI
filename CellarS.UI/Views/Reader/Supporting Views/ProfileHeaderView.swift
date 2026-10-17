//
//  ProfileHeaderView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct ProfileHeaderView: View {
    @EnvironmentObject private var auth: AuthStore
    
    var body: some View {
        HStack(spacing: 40) {
            UserProfileDetailsView()
            
            VStack {
                Image(systemName: "wallet.bifold")
                    .font(.system(size: 45))
                
                Text("$ 429.41")
                    .font(.title2)
            }
            .padding(.bottom)
        }
    }
}

