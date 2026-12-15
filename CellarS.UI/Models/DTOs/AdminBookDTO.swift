//
//  AdminBookDTO.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import Foundation

struct AdminBookDTO: Codable, Identifiable {
    let bookId: Int
    let title: String
    let author: String
    let publisherName: String
    let status: String
    let rightsType: String?
    let licenseName: String?
    let rightsEvidenceUrl: String?
    let rightsHolderName: String?
    let rightsConfirmedAt: String?
    
    var id: Int {
        bookId
    }
}
