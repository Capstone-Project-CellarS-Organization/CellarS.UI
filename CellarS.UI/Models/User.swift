//
//  User.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation

enum UserRole: String, CaseIterable, Identifiable {
    case reader = "Reader"
    case publisher = "Publisher"
    case student = "Student"
    var id: String { rawValue }
}

struct User: Identifiable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    var email: String
    var password: String
    var role: UserRole
}
