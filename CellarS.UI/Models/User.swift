//
//  User.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation

enum UserRole: String, CaseIterable, Identifiable, Codable {
    case reader = "Reader"
    case publisher = "Publisher"
    case admin = "Admin"
    case student = "Student" //AA Revision so that the student views work
    case educator = "Educator" //AA Revision so Educator Views work
    
    var id: String { rawValue }
}

struct User: Identifiable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    var email: String
    var password: String
    var role: UserRole
}
