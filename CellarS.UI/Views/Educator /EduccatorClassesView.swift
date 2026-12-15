import SwiftUI

struct EducatorClassDTO: Decodable, Identifiable {
    let classId: Int
    let title: String
    let classCode: String
    let term: String?
    let studentCount: Int
    let assignedBooks: [Book]
    var id: Int { classId }
}

private enum ClassSheet: Identifiable {
    case create
    case assignBooks(EducatorClassDTO)
    case addStudent(EducatorClassDTO)
    case viewStudents(EducatorClassDTO)
    case studentProgress(EducatorClassDTO)

    var id: String {
        switch self {
        case .create: return "create"
        case .assignBooks(let item): return "assign-\(item.classId)"
        case .addStudent(let item): return "add-\(item.classId)"
        case .viewStudents(let item): return "students-\(item.classId)"
        case .studentProgress(let item): return "progress-\(item.classId)"
        }
    }
}

struct EduccatorClassesView: View {

    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }

    @EnvironmentObject private var auth: AuthStore
    @State private var classes: [EducatorClassDTO] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var activeSheet: ClassSheet?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading && classes.isEmpty {
                    ProgressView("Loading classes…")
                } else if classes.isEmpty {
                    ContentUnavailableView("No classes yet", systemImage: "person.3", description: Text("Create a class to share its code with students."))
                } else {
                    List(classes) { item in
                        Section {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(item.title).font(.headline)
                                    Text("Code: \(item.classCode) · \(item.studentCount) students")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Assign books") { activeSheet = .assignBooks(item) }
                                    .buttonStyle(.bordered)
                            }
                            if item.assignedBooks.isEmpty {
                                Text("No assigned books yet.").font(.caption).foregroundStyle(.secondary)
                            } else {
                                ForEach(item.assignedBooks) { book in
                                    Text("\(book.title) · \(book.author)").font(.subheadline)
                                }
                            }
                            HStack {
                                Button("Add student by email") { activeSheet = .addStudent(item) }
                                    .font(.subheadline)
                                Spacer()
                                Button { activeSheet = .viewStudents(item) } label: {
                                    Label("View Students", systemImage: "person.2")
                                        .font(.subheadline)
                                }
                            }
                            .buttonStyle(.borderless)
                            Button {
                                activeSheet = .studentProgress(item)
                            } label: {
                                Label(
                                    "Student Progress",
                                    systemImage: "chart.bar.xaxis"
                                )
                                .font(.subheadline)
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .refreshable { await load() }
                }
            }
            .background(themeBackground.ignoresSafeArea())
            .toolbarBackground(themeBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("My Classes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { activeSheet = .create } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Create class")
                }
            }
            .task { await load() }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .create:
                    CreateClassSheet { title, term in
                        await createClass(title: title, term: term)
                    }
                case .assignBooks(let item):
                    AssignBooksSheet(classID: item.classId, onAssigned: { await load() })
                        .environmentObject(auth)
                case .addStudent(let item):
                    AddStudentSheet(classID: item.classId, onAdded: { await load() })
                        .environmentObject(auth)
                case .viewStudents(let item):
                    ClassStudentListView(classID: item.classId, classTitle: item.title)
                        .environmentObject(auth)
                case .studentProgress(let item):
                    EducatorStudentProgressView(classID: item.classId, classTitle: item.title)
                    .environmentObject(auth)
                }
            }
            .alert("Classes", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
    }

    @MainActor private func load() async {
        guard let token = auth.token else { return }
        isLoading = true
        defer { isLoading = false }
        do { classes = try await ClassAPI.request("classes/educator", token: token) }
        catch { errorMessage = error.localizedDescription }
    }

    @MainActor private func createClass(title: String, term: String) async {
        guard let token = auth.token else { errorMessage = "Sign in again."; return }
        do {
            try await ClassAPI.send("classes", method: "POST", token: token, body: ["title": title, "term": term])
            await load()
        } catch { errorMessage = error.localizedDescription }
    }
}

private struct ClassStudentDTO: Decodable, Identifiable {
    let studentId: Int
    let name: String
    let email: String
    var id: Int { studentId }
}

private struct ClassStudentListView: View {

    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }

    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    @State private var students: [ClassStudentDTO] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    let classID: Int
    let classTitle: String

    var body: some View {
        NavigationStack {
            Group {
                if isLoading && students.isEmpty {
                    ProgressView("Loading students…")
                } else if students.isEmpty && errorMessage == nil {
                    ContentUnavailableView("No students yet", systemImage: "person.2.slash",
                                           description: Text("Add a student to see them here."))
                } else {
                    List(students) { student in
                        HStack(spacing: 12) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.blue)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(student.name).font(.headline)
                                Text(student.email)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .scrollContentBackground(.hidden)
                    .refreshable { await loadStudents() }
                }
            }
            .background(themeBackground.ignoresSafeArea())
            .toolbarBackground(themeBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("Class Students")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(classTitle).font(.subheadline).fontWeight(.semibold)
                    Text("\(students.count) students")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(themeBackground)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await loadStudents() }
            .alert("Unable to load students", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("Retry") { errorMessage = nil; Task { await loadStudents() } }
                Button("Cancel", role: .cancel) { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
    }

    @MainActor private func loadStudents() async {
        isLoading = true
        defer { isLoading = false }
        do {
            students = try await ClassAPI.request("classes/\(classID)/students", token: auth.token)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct CreateClassSheet: View {

    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var term = ""
    let onCreate: (String, String) async -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Class name", text: $title)
                TextField("Term (optional)", text: $term)
                Button("Create class") {
                    Task { await onCreate(title.trimmingCharacters(in: .whitespacesAndNewlines), term.trimmingCharacters(in: .whitespacesAndNewlines)); dismiss() }
                }
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .scrollContentBackground(.hidden)
            .background(themeBackground.ignoresSafeArea())
            .toolbarBackground(themeBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("New class")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

private struct AssignBooksSheet: View {

    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }

    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    @State private var books: [Book] = []
    @State private var searchText = ""

    private var filteredBooks: [Book] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return books }
        return books.filter {
            $0.title.localizedCaseInsensitiveContains(query) ||
            $0.author.localizedCaseInsensitiveContains(query)
        }
    }
    @State private var errorMessage: String?
    @State private var isLoading = true
    let classID: Int
    let onAssigned: () async -> Void

    var body: some View {
        NavigationStack {
            List(filteredBooks) { book in
                Button { Task { await assign(book) } } label: {
                    VStack(alignment: .leading) { Text(book.title).font(.headline); Text(book.author).font(.caption).foregroundStyle(.secondary) }
                }
            }
            .overlay {
                if isLoading {
                    ProgressView("Loading approved books…")
                } else if filteredBooks.isEmpty && errorMessage == nil {
                    ContentUnavailableView(
                        searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "No books available" : "No books found",
                        systemImage: "magnifyingglass",
                        description: Text("Try searching by title or author.")
                    )
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search by title or author", text: $searchText)
                        .foregroundStyle(.primary)
                        .autocorrectionDisabled()
                        .accessibilityLabel("Search books by title or author")
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(themeBackground)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden)
            .background(themeBackground.ignoresSafeArea())
            .toolbarBackground(themeBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("Assign Books")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            .task { await loadBooks() }
            .alert("Book assignment", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
    }

    private func loadBooks() async {
        defer { isLoading = false }
        do { books = try await ClassAPI.request("books", token: auth.token) }
        catch { errorMessage = error.localizedDescription }
    }

    private func assign(_ book: Book) async {
        guard let token = auth.token else { return }
        do {
            try await ClassAPI.send("classes/\(classID)/books/\(book.id)", method: "POST", token: token, body: ["isRequired": true])
            await onAssigned()
            dismiss()
        } catch { errorMessage = error.localizedDescription }
    }
}

private struct AddStudentSheet: View {

    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }

    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var errorMessage: String?
    let classID: Int
    let onAdded: () async -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Student email", text: $email).textInputAutocapitalization(.never).keyboardType(.emailAddress).autocorrectionDisabled()
                Button("Add student") { Task { await add() } }
                    .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .scrollContentBackground(.hidden)
            .background(themeBackground.ignoresSafeArea())
            .toolbarBackground(themeBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("Add student")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .alert("Add student", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
    }

    private func add() async {
        guard let token = auth.token else { return }
        do {
            try await ClassAPI.send("classes/\(classID)/students", method: "POST", token: token, body: ["email": email])
            await onAdded()
            dismiss()
        } catch { errorMessage = error.localizedDescription }
    }
}

enum ClassAPI {
    static func request<T: Decodable>(_ path: String, token: String?) async throws -> T {
        guard let token else { throw AuthError.server("Sign in to continue.") }
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent(path))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
        return try JSONDecoder().decode(T.self, from: data)
    }

    static func send(_ path: String, method: String, token: String, body: [String: Any]) async throws {
        var request = URLRequest(url: APIConfiguration.baseURL.appendingPathComponent(path))
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response, data: data)
    }

    private static func validate(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode(ClassAPIError.self, from: data).error) ?? "Request failed (\(http.statusCode))."
            throw AuthError.server(message)
        }
    }
}

private struct ClassAPIError: Decodable { let error: String }
