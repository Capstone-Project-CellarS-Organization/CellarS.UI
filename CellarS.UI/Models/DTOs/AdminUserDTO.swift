//
//  AdminUserDTO.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-28.
//

import Foundation

struct AdminUserDTO: Codable, Identifiable {
    let userId: Int
    let email: String
    let name: String
    let role: String
    let isActive: Bool
    
    var id: Int {
        userId
    }
}
