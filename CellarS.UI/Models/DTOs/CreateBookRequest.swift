//
//  CreateBookRequest.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-29.
//

import Foundation

struct CreateBookRequest: Codable {
    let title: String
    let author: String
    let genre: String
    let description: String?
    let coverImageURL: String?
    let isbn: String?
    let publishedAt: String?
    let rightsType: String
    let licenseName: String?
    let rightsEvidenceUrl: String
    let rightsHolderName: String
    let rightsConfirmed: Bool
}
