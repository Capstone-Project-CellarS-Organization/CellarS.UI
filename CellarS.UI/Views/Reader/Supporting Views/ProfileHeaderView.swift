//
//  ProfileHeaderView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import SwiftUI

struct ProfileHeaderView: View {
    var body: some View {
        HStack(spacing: 40) {
            VStack(spacing: 5) {
                Image("ProfilePic")
                    .resizable()
                    .scaledToFit()
                    .clipShape(Circle())
                    .frame(width: 150, height: 150)
                
                Text("User Name")
                    .font(.title)
                
                Text("User Email")
                    .font(.subheadline)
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

