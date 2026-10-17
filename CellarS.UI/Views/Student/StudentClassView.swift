import SwiftUI

private struct StudentClassDTO: Decodable, Identifiable {
    let classId: Int
    let title: String
    let classCode: String
    let term: String?
    let educatorName: String
    let assignedBooks: [Book]
    var id: Int { classId }
}

struct StudentClassView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var classes: [StudentClassDTO] = []
    @State private var code = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingJoin = false

    var body: some View {
        NavigationStack {
            Group {
                if isLoading && classes.isEmpty {
                    ProgressView("Loading classes…")
                } else if classes.isEmpty {
                    ContentUnavailableView("No classes yet", systemImage: "person.3", description: Text("Join a class with the code from your educator."))
                } else {
                    List(classes) { item in
                        Section(item.title) {
                            Text("Educator: \(item.educatorName)").font(.caption).foregroundStyle(.secondary)
                            Text("Class code: \(item.classCode)").font(.caption).foregroundStyle(.secondary)
                            if item.assignedBooks.isEmpty {
                                Text("No books assigned yet.").foregroundStyle(.secondary)
                            }
                            ForEach(item.assignedBooks) { book in
                                NavigationLink {
                                    BookDetailView(book: book, isAssigned: true)
                                } label: {
                                    BookListItem(book: book)
                                }
                            }
                        }
                    }
                    .refreshable { await load() }
                }
            }
            .navigationTitle("My Classes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Join", systemImage: "plus") { showingJoin = true }
                }
            }
            .task { await load() }
            .sheet(isPresented: $showingJoin) {
                NavigationStack {
                    Form {
                        TextField("Class code", text: $code)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                        Button("Join class") { Task { await joinClass() } }
                            .disabled(code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .navigationTitle("Join a class")
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showingJoin = false } } }
                }
                .presentationDetents([.medium])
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
        do { classes = try await ClassAPI.request("classes/student", token: token) }
        catch { errorMessage = error.localizedDescription }
    }

    @MainActor private func joinClass() async {
        guard let token = auth.token else { errorMessage = "Sign in again."; return }
        do {
            try await ClassAPI.send("classes/join", method: "POST", token: token, body: ["classCode": code])
            code = ""
            showingJoin = false
            await load()
        } catch { errorMessage = error.localizedDescription }
    }
}
