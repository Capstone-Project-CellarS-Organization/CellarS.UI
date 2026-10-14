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
            VStack(spacing: 8) {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.secondary)
                    .frame(width: 150, height: 150)
                    .accessibilityHidden(true)

                Text(auth.name ?? "User")
                    .readerFont(.title)
                    .multilineTextAlignment(.center)

                Text(auth.email ?? "")
                    .readerFont(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            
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

