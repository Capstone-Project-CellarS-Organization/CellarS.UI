//
//  EducatorStudentProgressView.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-11-24.
//



import SwiftUI

struct EducatorStudentProgressView: View {

    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }

    
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    let classID: Int
    let classTitle: String

    @State private var students: [EducatorStudentProgressDTO] = []
    @State private var isLoading = false
    @State private var hasLoaded = false
    @State private var errorMessage: String?
    @State private var lastSyncedAt: Date?

    // MARK: - Main View

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                
                classHeader
                
                Group {
                    if !hasLoaded && errorMessage == nil {
                        
                        ProgressView("Loading student progress...")
                        
                    } else if let errorMessage, !hasLoaded {
                        
                        ContentUnavailableView {
                            Label(
                                "Unable to load progress",
                                systemImage: "exclamationmark.triangle"
                            )
                        } description: {
                            Text(errorMessage)
                        } actions: {
                            Button("Retry") {
                                Task {
                                    await loadProgress()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(isLoading)
                        }
                        
                    } else if students.isEmpty {
                        
                        ContentUnavailableView(
                            "No students yet",
                            systemImage: "person.2.slash",
                            description: Text(
                                "Add students to this class to view their reading progress."
                            )
                        )
                        
                    } else {
                        
                        studentList
                        
                    }
                }
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity
                )
            }
            .background(themeBackground.ignoresSafeArea())
            .toolbarBackground(themeBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("Student Progress")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Task {
                            await loadProgress()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Refresh progress")
                    .disabled(isLoading)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                await pollProgress()
            }
        }
    }

    // MARK: - Class Header

    private var classHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            
            Text(classTitle)
                .font(.headline)
                .foregroundStyle(.primary)

            if hasLoaded {
                Text("\(students.count) students")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if errorMessage != nil {
                Text("Class information unavailable")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Loading class information...")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let lastSyncedAt {
                Label("Synced: \(lastSyncedAt.formatted(date: .omitted, time: .standard))", systemImage: "arrow.triangle.2.circlepath")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if hasLoaded, let errorMessage {
                Label("Refresh failed: \(errorMessage)", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(themeBackground)
    }

    // MARK: - Student List

    private var studentList: some View {
        List {
            ForEach(students) { student in
                
                Section {
                    
                    if student.books.isEmpty {
                        
                        Label(
                            "No assigned books",
                            systemImage: "book.closed"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                        
                    } else {
                        
                        ForEach(student.books) { book in
                            bookProgressRow(book)
                        }
                    }
                    
                } header: {
                    
                    VStack(alignment: .leading, spacing: 4) {
                        
                        Text(student.name)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(student.email)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .textCase(nil)
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .refreshable {
            await loadProgress()
        }
    }

    // MARK: - Book Progress Row

    private func bookProgressRow(
        _ book: EducatorBookProgressDTO
    ) -> some View {
        
        VStack(alignment: .leading, spacing: 12) {

            // Book title and reading status
            
            HStack(alignment: .top, spacing: 8) {
                
                Text(book.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )

                Spacer(minLength: 8)

                Text(book.status)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(
                        statusColor(book.status)
                    )
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        statusColor(book.status)
                            .opacity(0.12)
                    )
                    .clipShape(Capsule())
            }

            // Required or optional book
            
            Text(book.isRequired ? "Required" : "Optional")
                .font(.caption)
                .foregroundStyle(.secondary)

            // Reading progress bar
            
            HStack(spacing: 12) {
                
                ProgressView(
                    value: min(max(book.progressPct, 0), 100),
                    total: 100
                )
                .tint(statusColor(book.status))

                Text(
                    "\(book.progressPct, specifier: "%.1f")%"
                )
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
                .monospacedDigit()
            }

            // Current reading location
            
            if let location = book.currentLocation,
               !location.isEmpty {
                
                Label(
                    "Location: \(formattedLocation(location))",
                    systemImage: "bookmark"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            // Last reading activity
            
            if let lastOpened = book.lastOpenedAt {
                
                Label(
                    "Last updated: \(formattedDate(lastOpened))",
                    systemImage: "clock"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                
            } else {
                
                Label(
                    "No reading activity recorded",
                    systemImage: "clock"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 10)
    }

    // MARK: - Status Color

    private func statusColor(_ status: String) -> Color {
        
        switch status.lowercased() {
            
        case "completed":
            return .green
            
        case "in progress":
            return .blue
            
        default:
            return .secondary
        }
    }

    // MARK: - Reading Location Formatting

    private func formattedLocation(_ value: String) -> String {
        
        if value.lowercased() == "completed" {
            return "Completed"
        }
        
        if value.lowercased().hasPrefix("page:") {
            
            let pageNumber = String(value.dropFirst(5))
                .trimmingCharacters(in: .whitespaces)
            
            return "Page \(pageNumber)"
        }
        
        return value
    }

    // MARK: - Date Formatting

    private func formattedDate(_ value: String) -> String {
        
        var normalizedValue = value

        // Backend stores reading progress timestamps in UTC.
        
        let hasTimeZone =
            value.hasSuffix("Z") ||
            value.dropFirst(10).contains("+") ||
            value.dropFirst(10).contains("-")

        if !hasTimeZone {
            normalizedValue += "Z"
        }

        let formatter = ISO8601DateFormatter()

        formatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        var date = formatter.date(from: normalizedValue)

        if date == nil {
            
            formatter.formatOptions = [
                .withInternetDateTime
            ]
            
            date = formatter.date(from: normalizedValue)
        }

        guard let date else {
            return value
        }

        return date.formatted(
            date: .abbreviated,
            time: .shortened
        )
    }

    // MARK: - Automatic Refresh

    @MainActor
    private func pollProgress() async {
        while !Task.isCancelled && scenePhase == .active {
            await loadProgress()
            do {
                try await Task.sleep(for: .seconds(10))
            } catch {
                return
            }
        }
    }

    // MARK: - Backend API

    @MainActor
    private func loadProgress() async {
        
        guard !isLoading, !Task.isCancelled else {
            return
        }

        isLoading = true

        defer {
            isLoading = false
        }

        guard let token = auth.token else {
            errorMessage = "Please sign in again."
            return
        }

        do {
            
            let updatedStudents: [EducatorStudentProgressDTO] =
                try await ClassAPI.request(
                    "classes/\(classID)/progress",
                    token: token
                )
            
            guard !Task.isCancelled else { return }
            students = updatedStudents
            hasLoaded = true
            lastSyncedAt = Date()
            errorMessage = nil
            
        } catch {
            
            guard !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }
}
