//
//  StatusBadge.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import Foundation
import SwiftUI

struct StatusBadge: View {
    let status: String
    
    var body: some View {
        Text(status)
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor.opacity(0.15))
            .foregroundStyle(backgroundColor)
            .cornerRadius(999)
    }
    
    private var backgroundColor: Color {
        switch status.lowercased() {
        case "approved":
            return .green
        case "rejected":
            return .red
        case "pending":
            fallthrough
        default:
            return .orange
        }
    }
}
