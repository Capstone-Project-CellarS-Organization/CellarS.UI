//
//  ClassInformation.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-30.
//


import SwiftUI

struct ClassInformation: Identifiable{
        var id = UUID()
        var name: String
        var code: String
        var students: Int
        var assignedBooks: [Book]
    }