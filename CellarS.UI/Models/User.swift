//
//  User.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation

enum UserRole: String, CaseIterable, Identifiable, Codable{
    case reader = "reader"
    case publisher = "publisher"
    case student = "student"
    case admin = "admin"
    case educator = "educator"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case  .reader: 
            return "Reader"
        case .publisher:
            return "Publisher"
        case .student:
            return "Student"
        case .admin:
            return "Admin"
        case .educator:
            return "Educator"
        }
    }
}

struct User: Identifiable, Equatable, Codable{
    var id: String = UUID().uuidString
    let name: String
    let email: String
    var password: String? = nil
    let role: UserRole
}
