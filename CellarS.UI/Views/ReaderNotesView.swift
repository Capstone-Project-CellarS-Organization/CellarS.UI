//
//  ReaderNotesView.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-11-17.
//


import SwiftUI

struct ReaderNotesView: View {
    @ObservedObject var store: ReaderNotesStore
    @Environment(\.dismiss) private var dismiss
    @State private var editingNote: ReaderNote?
    @State private var showingNewNote = false
    @State private var pendingDeletionIDs: [UUID] = []
    @State private var showingDeleteConfirmation = false

    var onGoToPage: ((Int) -> Void)? = nil
    var body: some View {
        NavigationStack {
            Group {
                if store.notes.isEmpty {
                    ContentUnavailableView {
                        Label("No Notes Yet", systemImage: "note.text")
                    } description: {
                        Text("Create a note or save selected text while reading.")
                    } actions: {
                        Button("Create Note") {
                            showingNewNote = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        ForEach(store.notes) { note in
                            noteRow(note)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    editingNote = note
                                }
                        }
                        .onDelete { offsets in
                            pendingDeletionIDs = offsets.map { store.notes[$0].id }
                            showingDeleteConfirmation = !pendingDeletionIDs.isEmpty
                        }
                    }
                }
            }
            .navigationTitle("My Notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNewNote = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create Note")
                }
            }
            .confirmationDialog(
                "Delete Note?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Note", role: .destructive) {
                    for id in pendingDeletionIDs {
                        store.deleteNote(id: id)
                    }
                    pendingDeletionIDs = []
                }
                Button("Cancel", role: .cancel) {
                    pendingDeletionIDs = []
                }
            } message: {
                Text("Are you sure you want to delete this note? This action cannot be undone.")
            }
            .sheet(isPresented: $showingNewNote) {
                ReaderNoteEditorView(store: store)
            }
            .sheet(item: $editingNote) { note in
                ReaderNoteEditorView(
                    store: store,
                    existingNote: note
                )
            }
        }
    }

    private func noteRow(_ note: ReaderNote) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let selectedText = note.selectedText,
               !selectedText.isEmpty {
                Text(selectedText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        Color.yellow.opacity(0.18),
                        in: RoundedRectangle(cornerRadius: 8)
                    )
                    .lineLimit(4)
            }

            if !note.content.isEmpty {
                Text(note.content)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(3)
            }

            HStack {
                if let pageIndex = note.pageIndex {
                    Button {
                        onGoToPage?(pageIndex)
                        dismiss()
                    } label: {
                        Label(
                            "Go to Page \(pageIndex + 1)",
                            systemImage: "arrow.uturn.backward.circle"
                        )
                        .foregroundStyle(.blue)
                    }
                    .buttonStyle(.borderless)
                }

                Spacer()

                Text(note.updatedAt, style: .date)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Note Editor

struct ReaderNoteEditorView: View {
    @ObservedObject var store: ReaderNotesStore

    var existingNote: ReaderNote? = nil
    var initialSelectedText: String? = nil
    var initialPageIndex: Int? = nil

    @Environment(\.dismiss) private var dismiss

    @State private var content: String = ""
    @State private var showingDeleteConfirmation = false

    private var isEditing: Bool {
        existingNote != nil
    }

    private var selectedText: String? {
        existingNote?.selectedText ?? initialSelectedText
    }

    private var pageIndex: Int? {
        existingNote?.pageIndex ?? initialPageIndex
    }

    var body: some View {
        NavigationStack {
            Form {
                if let selectedText,
                   !selectedText.isEmpty {
                    Section("Selected Text") {
                        Text(selectedText)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }

                Section("Your Note") {
                    TextEditor(text: $content)
                        .frame(minHeight: 180)
                        .accessibilityLabel("Your Note")
                }

                if let pageIndex {
                    Section("Source") {
                        Label(
                            "Page \(pageIndex + 1)",
                            systemImage: "book"
                        )
                    }
                }

                if isEditing {
                    Section {
                        Button("Delete Note", role: .destructive) {
                            showingDeleteConfirmation = true
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Note" : "New Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveNote()
                    }
                    .disabled(
                        content.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty &&
                        (selectedText?.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty ?? true)
                    )
                }
            }
            .onAppear {
                content = existingNote?.content ?? ""
            }
            .confirmationDialog(
                "Delete Note?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Note", role: .destructive) {
                    guard let note = existingNote else { return }
                    store.deleteNote(id: note.id)
                    dismiss()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Are you sure you want to delete this note? This action cannot be undone.")
            }
        }
    }

    private func saveNote() {
        let trimmedContent = content.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if var note = existingNote {
            note.content = trimmedContent
            store.updateNote(note)
        } else {
            store.addNote(
                content: trimmedContent,
                selectedText: selectedText,
                pageIndex: pageIndex
            )
        }

        dismiss()
    }
}


