//
//  ReaderNote.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-11-17.
//


import Foundation

struct ReaderNote: Identifiable, Codable, Equatable {
    var id: UUID
    var bookID: String
    var content: String

    // Optional highlighted or selected PDF text
    var selectedText: String?

    // PDF page index starts at 0
    var pageIndex: Int?

    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        bookID: String,
        content: String = "",
        selectedText: String? = nil,
        pageIndex: Int? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.bookID = bookID
        self.content = content
        self.selectedText = selectedText
        self.pageIndex = pageIndex
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}


