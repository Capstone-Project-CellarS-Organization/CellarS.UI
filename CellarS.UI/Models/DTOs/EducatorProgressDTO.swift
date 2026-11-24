//
//  EducatorProgressDTO.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-11-24.
//


import Foundation

// MARK: - Student Progress

struct EducatorStudentProgressDTO: Decodable, Identifiable {
    let studentId: Int
    let name: String
    let email: String
    let books: [EducatorBookProgressDTO]

    var id: Int { studentId }
}

// MARK: - Book Reading Progress

struct EducatorBookProgressDTO: Decodable, Identifiable {
    let bookId: Int
    let title: String
    let isRequired: Bool
    let progressPct: Double
    let currentLocation: String?
    let lastOpenedAt: String?
    let status: String

    var id: Int { bookId }
}

// MARK: - Educator Analytics

struct EducatorAnalyticsDTO: Decodable {
    let classId: Int
    let className: String
    let totalStudents: Int
    let totalAssignedBooks: Int
    let totalReadingTasks: Int
    let averageProgress: Double
    let completionRate: Double
    let completed: Int
    let inProgress: Int
    let notStarted: Int
    let studentPerformance: [EducatorStudentPerformanceDTO]
}

// MARK: - Individual Student Performance

struct EducatorStudentPerformanceDTO: Decodable, Identifiable {
    let studentId: Int
    let name: String
    let averageProgress: Double
    let completedBooks: Int
    let totalAssignedBooks: Int

    var id: Int { studentId }
}

