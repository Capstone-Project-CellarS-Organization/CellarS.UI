//
//  StudentClassView.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-23.
//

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
    @Environment(\.colorScheme) private var colorScheme

    private var themeBackground: Color {
        colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5)
    }

    @State private var classes: [StudentClassDTO] = []
    @State private var code = ""
    @State private var isLoading = false
    @State private var isJoining = false
    @State private var errorMessage: String?
    @State private var showingJoin = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header

                Group {
                    if isLoading && classes.isEmpty {
                        Spacer()
                        ProgressView("Loading classes…")
                        Spacer()
                    } else if classes.isEmpty {
                        Spacer()
                        ContentUnavailableView(
                            "No classes yet",
                            systemImage: "person.3",
                            description: Text("Join a class with the code from your educator.")
                        )
                        Spacer()
                    } else {
                        List(classes) { item in
                            Section {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Educator: \(item.educatorName)")
                                    Text("Class code: \(item.classCode)")
                                    if let term = item.term, !term.isEmpty {
                                        Text("Term: \(term)")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)

                                if item.assignedBooks.isEmpty {
                                    Text("No books assigned yet.")
                                        .foregroundStyle(.secondary)
                                } else {
                                    ForEach(item.assignedBooks) { book in
                                        NavigationLink {
                                            BookDetailView(book: book, isAssigned: true)
                                        } label: {
                                            BookListItem(book: book)
                                        }
                                    }
                                }
                            } header: {
                                Text(item.title)
                            }
                        }
                        .listStyle(.insetGrouped)
                        .scrollContentBackground(.hidden)
                        .refreshable { await load() }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(themeBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .task { await load() }
            .sheet(isPresented: $showingJoin) {
                joinSheet
            }
            .alert("Classes", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text("My Classes")
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)

            Spacer()

            Button {
                showingJoin = true
            } label: {
                Label("Join", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(themeBackground)
    }

    private var joinSheet: some View {
        NavigationStack {
            Form {
                TextField("Class code", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()

                Button {
                    Task { await joinClass() }
                } label: {
                    if isJoining {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Join class")
                            .frame(maxWidth: .infinity)
                    }
                }
                .disabled(isJoining || code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .scrollContentBackground(.hidden)
            .background(themeBackground.ignoresSafeArea())
            .toolbarBackground(themeBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationTitle("Join a class")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showingJoin = false }
                        .disabled(isJoining)
                }
            }
        }
        .presentationDetents([.medium])
    }

    @MainActor
    private func load() async {
        guard let token = auth.token else {
            errorMessage = "Please sign in again."
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            classes = try await ClassAPI.request("classes/student", token: token)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func joinClass() async {
        guard let token = auth.token else {
            errorMessage = "Please sign in again."
            return
        }

        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCode.isEmpty, !isJoining else { return }

        isJoining = true
        defer { isJoining = false }

        do {
            try await ClassAPI.send(
                "classes/join",
                method: "POST",
                token: token,
                body: ["classCode": trimmedCode]
            )
            code = ""
            showingJoin = false
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
