import SwiftUI

private struct EducatorClassDTO: Decodable, Identifiable {
    let classId: Int
    let title: String
    let classCode: String
    let term: String?
    let studentCount: Int
    let assignedBooks: [Book]
    var id: Int { classId }
}

struct EduccatorClassesView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var classes: [EducatorClassDTO] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingCreate = false
    @State private var selectedClass: EducatorClassDTO?
    @State private var addingStudentTo: EducatorClassDTO?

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
                                Button("Assign books") { selectedClass = item }
                                    .buttonStyle(.bordered)
                            }
                            if item.assignedBooks.isEmpty {
                                Text("No assigned books yet.").font(.caption).foregroundStyle(.secondary)
                            } else {
                                ForEach(item.assignedBooks) { book in
                                    Text("\(book.title) · \(book.author)").font(.subheadline)
                                }
                            }
                            Button("Add student by email") { addingStudentTo = item }
                                .font(.subheadline)
                        }
                    }
                    .refreshable { await load() }
                }
            }
            .navigationTitle("My Classes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingCreate = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Create class")
                }
            }
            .task { await load() }
            .sheet(isPresented: $showingCreate) {
                CreateClassSheet { title, term in await createClass(title: title, term: term) }
            }
            .sheet(item: $selectedClass) { item in
                AssignBooksSheet(classID: item.classId, onAssigned: { await load() })
                    .environmentObject(auth)
            }
            .sheet(item: $addingStudentTo) { item in
                AddStudentSheet(classID: item.classId, onAdded: { await load() })
                    .environmentObject(auth)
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

    @MainActor private func createClass(title: String, term: String) async -> String? {
        guard let token = auth.token else { return "Sign in again." }
        do {
            try await ClassAPI.send("classes", method: "POST", token: token, body: ["title": title, "term": term])
            await load()
            return nil
        } catch { return error.localizedDescription }
    }
}

private struct CreateClassSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var term = ""
    @State private var submissionError: String?
    let onCreate: (String, String) async -> String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Class name", text: $title)
                TextField("Term (optional)", text: $term)
                if let submissionError {
                    Text(submissionError)
                        .foregroundStyle(.red)
                }
                Button("Create class") {
                    Task {
                        submissionError = await onCreate(
                            title.trimmingCharacters(in: .whitespacesAndNewlines),
                            term.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                        if submissionError == nil { dismiss() }
                    }
                }
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .navigationTitle("New class")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

private struct AssignBooksSheet: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    @State private var books: [Book] = []
    @State private var errorMessage: String?
    @State private var isLoading = true
    let classID: Int
    let onAssigned: () async -> Void

    var body: some View {
        NavigationStack {
            List(books) { book in
                Button { Task { await assign(book) } } label: {
                    VStack(alignment: .leading) { Text(book.title).font(.headline); Text(book.author).font(.caption).foregroundStyle(.secondary) }
                }
            }
            .overlay { if isLoading { ProgressView("Loading approved books…") } }
            .navigationTitle("Assign a book")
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
