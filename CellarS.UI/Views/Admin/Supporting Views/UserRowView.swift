//
//  UserRowView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-28.
//

import SwiftUI

struct UserRowView: View {
    let user: AdminUserDTO
    let onToggleStatus: () -> Void
    let onDeleteTapped: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(user.name)
                    .font(.headline)
                
                Spacer()
                
                Text(user.role)
                    .font(.caption)
                    .padding(4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(4)
            }
            
            Text(user.email)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            HStack {
                Text(user.isActive ? "Active" : "Inactive")
                    .font(.caption)
                    .foregroundStyle(user.isActive ? .green : .gray)
                
                Spacer()
                
                Button(user.isActive ? "Deactivate" : "Activate") {
                    onToggleStatus()
                }
                .font(.caption)
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}
