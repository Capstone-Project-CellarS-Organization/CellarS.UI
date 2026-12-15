//
//  EducatorAnalyticsView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-11-23.
//


import SwiftUI
import Charts

struct EducatorAnalyticsView: View {

    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }


    @EnvironmentObject private var auth: AuthStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var classes: [EducatorClassDTO] = []
    @State private var selectedClassID: Int?
    @State private var analytics: EducatorAnalyticsDTO?

    @State private var isLoadingClasses = false
    @State private var isLoadingAnalytics = false
    @State private var hasLoadedClasses = false
    @State private var errorMessage: String?
    @State private var lastSynced: Date?
    @State private var activeRequest: UUID?
    @State private var classRequest: UUID?
    @State private var refreshVersion = 0

    private struct PollKey: Equatable {
        let classID: Int?
        let active: Bool
        let version: Int
    }

    private var pollKey: PollKey {
        PollKey(classID: selectedClassID,
                active: scenePhase == .active,
                version: refreshVersion)
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    // MARK: - Main View

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                if !classes.isEmpty {
                    classSelector
                    syncStatus
                }

                Group {
                    if !hasLoadedClasses && errorMessage == nil {

                        ProgressView("Loading classes...")

                    } else if let errorMessage, analytics?.classId != selectedClassID || analytics == nil {

                        errorView(errorMessage)

                    } else if classes.isEmpty {

                        ContentUnavailableView(
                            "No classes yet",
                            systemImage: "person.3",
                            description: Text(
                                "Create a class to view its reading analytics."
                            )
                        )

                    } else if let analytics,
                              analytics.classId == selectedClassID {

                        dashboard(analytics)

                    } else {

                        ProgressView("Loading analytics...")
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
            .navigationTitle("Analytics")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            await refreshDashboard()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Refresh analytics")
                    .disabled(
                        isLoadingClasses || isLoadingAnalytics
                    )
                }
            }
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                await loadClasses()
            }
            .task(id: pollKey) {
                let key = pollKey
                guard key.active, let classID = key.classID else { return }
                await pollAnalytics(classID: classID, key: key)
            }

        }
    }

    // MARK: - Class Selector

    private var classSelector: some View {
        VStack(alignment: .leading, spacing: 8) {

            Text("Select Class")
                .font(.caption)
                .foregroundStyle(.secondary)

            Picker(
                "Select Class",
                selection: Binding(get: { selectedClassID }, set: { selectClass($0) })
            ) {
                ForEach(classes) { item in
                    Text(item.title)
                        .tag(Optional(item.classId))
                }
            }
            .pickerStyle(.menu)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(16)
        .background(themeBackground)
    }

    private var syncStatus: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let lastSynced {
                Label("Synced: \(lastSynced.formatted(date: .omitted, time: .standard))",
                      systemImage: "arrow.clockwise")
                    .foregroundStyle(.secondary)
            }
            if let errorMessage, analytics?.classId == selectedClassID {
                Label("Refresh failed. Showing last synced data. \(errorMessage)",
                      systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
        }
        .font(.caption)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    // MARK: - Dashboard

    private func dashboard(
        _ data: EducatorAnalyticsDTO
    ) -> some View {

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // Class overview

                VStack(alignment: .leading, spacing: 12) {

                    sectionTitle("Class Overview")

                    LazyVGrid(
                        columns: columns,
                        spacing: 12
                    ) {

                        metricCard(
                            title: "Total Students",
                            value: "\(data.totalStudents)",
                            icon: "person.2.fill",
                            color: .blue
                        )

                        metricCard(
                            title: "Assigned Books",
                            value: "\(data.totalAssignedBooks)",
                            icon: "book.fill",
                            color: .purple
                        )

                        metricCard(
                            title: "Average Progress",
                            value: percentage(data.averageProgress),
                            icon: "chart.line.uptrend.xyaxis",
                            color: .orange
                        )

                        metricCard(
                            title: "Completion Rate",
                            value: percentage(data.completionRate),
                            icon: "checkmark.circle.fill",
                            color: .green
                        )
                    }
                }

                // Reading status

                VStack(alignment: .leading, spacing: 12) {

                    sectionTitle("Reading Status")

                    readingStatusCard(data)
                }

                // Student performance

                VStack(alignment: .leading, spacing: 12) {

                    sectionTitle("Student Performance")

                    studentPerformanceCard(data)
                }
            }
            .padding(16)
        }
        .refreshable {
            await refreshDashboard()
        }
    }

    // MARK: - Section Title

    private func sectionTitle(
        _ title: String
    ) -> some View {

        Text(title)
            .font(.title3)
            .fontWeight(.bold)
            .foregroundStyle(.primary)
    }

    // MARK: - Metric Card

    private func metricCard(
        title: String,
        value: String,
        icon: String,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 42, height: 42)
                .background(color.opacity(0.12))
                .clipShape(
                    RoundedRectangle(cornerRadius: 12)
                )

            Text(value)
                .font(.system(
                    size: 28,
                    weight: .bold,
                    design: .rounded
                ))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )
        }
        .frame(
            maxWidth: .infinity,
            minHeight: 125,
            alignment: .leading
        )
        .padding(16)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Reading Status Model

    private struct ReadingStatusItem: Identifiable {

        let title: String
        let count: Int
        let color: Color

        var id: String { title }
    }

    private func readingStatuses(
        _ data: EducatorAnalyticsDTO
    ) -> [ReadingStatusItem] {

        [
            ReadingStatusItem(
                title: "Completed",
                count: data.completed,
                color: .green
            ),
            ReadingStatusItem(
                title: "In Progress",
                count: data.inProgress,
                color: .blue
            ),
            ReadingStatusItem(
                title: "Not Started",
                count: data.notStarted,
                color: .gray
            )
        ]
    }

    // MARK: - Reading Status Card

    private func readingStatusCard(
        _ data: EducatorAnalyticsDTO
    ) -> some View {

        let statuses = readingStatuses(data)

        return VStack(spacing: 20) {

            if data.totalReadingTasks > 0 {

                ZStack {

                    Chart(
                        statuses.filter { $0.count > 0 }
                    ) { item in

                        SectorMark(
                            angle: .value(
                                "Reading Tasks",
                                item.count
                            ),
                            innerRadius: .ratio(0.72),
                            angularInset: 2
                        )
                        .foregroundStyle(item.color)
                        .cornerRadius(4)
                    }
                    .chartLegend(.hidden)
                    .frame(height: 210)

                    VStack(spacing: 4) {

                        Text("\(data.totalReadingTasks)")
                            .font(.system(
                                size: 36,
                                weight: .bold,
                                design: .rounded
                            ))
                            .foregroundStyle(.primary)

                        Text("Reading Tasks")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .allowsHitTesting(false)
                }

            } else {

                VStack(spacing: 12) {

                    Image(systemName: "chart.pie")
                        .font(.system(size: 42))
                        .foregroundStyle(.secondary)

                    Text("No reading tasks yet")
                        .font(.headline)

                    Text(
                        "Add students and assign books to generate reading statistics."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }
                .frame(
                    maxWidth: .infinity,
                    minHeight: 180
                )
            }

            Divider()

            ForEach(statuses) { item in

                HStack(spacing: 10) {

                    Circle()
                        .fill(item.color)
                        .frame(width: 10, height: 10)

                    Text(item.title)
                        .font(.subheadline)
                        .foregroundStyle(.primary)

                    Spacer()

                    Text("\(item.count)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .monospacedDigit()

                    Text(
                        statusPercentage(
                            count: item.count,
                            total: data.totalReadingTasks
                        )
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 60, alignment: .trailing)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Student Performance Card

    private func studentPerformanceCard(
        _ data: EducatorAnalyticsDTO
    ) -> some View {

        VStack(alignment: .leading, spacing: 16) {

            if data.studentPerformance.isEmpty {

                VStack(spacing: 10) {

                    Image(systemName: "person.2.slash")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)

                    Text("No students yet")
                        .font(.headline)

                    Text(
                        "Student performance will appear here after students join the class."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }
                .frame(
                    maxWidth: .infinity,
                    minHeight: 140
                )

            } else {

                ForEach(data.studentPerformance) { student in

                    studentPerformanceRow(student)

                    if student.id !=
                        data.studentPerformance.last?.id {

                        Divider()
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Student Performance Row

    private func studentPerformanceRow(
        _ student: EducatorStudentPerformanceDTO
    ) -> some View {

        VStack(alignment: .leading, spacing: 10) {

            HStack(spacing: 12) {

                Image(systemName: "person.crop.circle.fill")
                    .font(.title)
                    .foregroundStyle(.blue)

                VStack(alignment: .leading, spacing: 4) {

                    Text(student.name)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(
                        "\(student.completedBooks) of \(student.totalAssignedBooks) books completed"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Text(
                    percentage(student.averageProgress)
                )
                .font(.headline)
                .foregroundStyle(.primary)
                .monospacedDigit()
            }

            ProgressView(
                value: min(
                    max(student.averageProgress, 0),
                    100
                ),
                total: 100
            )
            .tint(
                student.averageProgress >= 100
                    ? Color.green
                    : Color.blue
            )
        }
        .padding(.vertical, 6)
    }

    // MARK: - Error View

    private func errorView(
        _ message: String
    ) -> some View {

        ContentUnavailableView {

            Label(
                "Unable to load analytics",
                systemImage: "exclamationmark.triangle"
            )

        } description: {

            Text(message)

        } actions: {

            Button("Retry") {
                Task {
                    await refreshDashboard()
                }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Percentage Formatting

    private func percentage(
        _ value: Double
    ) -> String {

        String(format: "%.1f%%", value)
    }

    private func statusPercentage(
        count: Int,
        total: Int
    ) -> String {

        guard total > 0 else {
            return "0.0%"
        }

        return percentage(
            Double(count) / Double(total) * 100
        )
    }

    // MARK: - Data Refresh

    @MainActor
    private func selectClass(_ id: Int?) {
        guard selectedClassID != id else { return }
        activeRequest = nil
        isLoadingAnalytics = false
        analytics = nil
        lastSynced = nil
        errorMessage = nil
        selectedClassID = id
    }

    @MainActor
    private func loadClasses() async {
        guard !Task.isCancelled else { return }
        let requestID = UUID()
        classRequest = requestID
        isLoadingClasses = true
        defer {
            if classRequest == requestID {
                classRequest = nil
                isLoadingClasses = false
            }
        }

        guard let token = auth.token else {
            errorMessage = "Please sign in again."
            hasLoadedClasses = true
            return
        }

        do {
            let result: [EducatorClassDTO] = try await ClassAPI.request(
                "classes/educator", token: token
            )
            guard !Task.isCancelled, classRequest == requestID else { return }
            classes = result
            hasLoadedClasses = true
            errorMessage = nil
            if !classes.contains(where: { $0.classId == selectedClassID }) {
                selectClass(classes.first?.classId)
            }
        } catch {
            guard !Task.isCancelled, classRequest == requestID else { return }
            hasLoadedClasses = true
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func pollAnalytics(classID: Int, key: PollKey) async {
        while !Task.isCancelled && pollKey == key {
            await loadAnalytics(classID: classID, key: key)
            do {
                try await Task.sleep(for: .seconds(10))
            } catch {
                return
            }
        }
    }

    @MainActor
    private func loadAnalytics(classID: Int, key: PollKey) async {
        guard !Task.isCancelled, key.active, pollKey == key else { return }
        // A new polling session supersedes any cancelled request.
        let requestID = UUID()
        activeRequest = requestID
        isLoadingAnalytics = true
        defer {
            if activeRequest == requestID {
                activeRequest = nil
                isLoadingAnalytics = false
            }
        }

        guard let token = auth.token else {
            errorMessage = "Please sign in again."
            return
        }

        do {
            let result: EducatorAnalyticsDTO = try await ClassAPI.request(
                "classes/\(classID)/analytics", token: token
            )
            guard !Task.isCancelled, pollKey == key,
                  activeRequest == requestID else { return }
            guard result.classId == classID else {
                errorMessage = "Unexpected class returned by server."
                return
            }
            analytics = result
            lastSynced = Date()
            errorMessage = nil
        } catch {
            guard !Task.isCancelled, pollKey == key,
                  activeRequest == requestID else { return }
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func refreshDashboard() async {
        guard scenePhase == .active, !isLoadingClasses else { return }
        await loadClasses()
        guard !Task.isCancelled, scenePhase == .active,
              selectedClassID != nil else { return }
        // Restart the lifecycle-managed task instead of starting a second loop.
        refreshVersion += 1
    }
}
