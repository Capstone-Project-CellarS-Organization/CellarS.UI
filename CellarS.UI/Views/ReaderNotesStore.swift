//
//  ReaderNotesStore.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-11-17.
//


import Foundation
import Combine

@MainActor
final class ReaderNotesStore: ObservableObject {

    @Published private(set) var notes: [ReaderNote] = []

    let bookID: String

    private var storageKey: String {
        "cellars.reader.\(bookID).notes"
    }

    init(bookID: String) {
        self.bookID = bookID
        loadNotes()
    }

    // MARK: - Load Notes

    func loadNotes() {
        guard let data = UserDefaults.standard.data(
            forKey: storageKey
        ) else {
            notes = []
            return
        }

        do {
            notes = try JSONDecoder().decode(
                [ReaderNote].self,
                from: data
            )
            sortNotes()
        } catch {
            print("Failed to load notes: \(error)")
        }
    }

    // MARK: - Add Note

    func addNote(
        content: String,
        selectedText: String? = nil,
        pageIndex: Int? = nil
    ) {
        let trimmedContent = content.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let trimmedSelection = selectedText?.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedContent.isEmpty ||
              !(trimmedSelection?.isEmpty ?? true) else {
            return
        }

        let note = ReaderNote(
            bookID: bookID,
            content: trimmedContent,
            selectedText: trimmedSelection,
            pageIndex: pageIndex
        )

        notes.append(note)
        sortNotes()
        saveNotes()
    }

    // MARK: - Update Note

    func updateNote(_ updatedNote: ReaderNote) {
        guard updatedNote.bookID == bookID,
              let index = notes.firstIndex(
                where: { $0.id == updatedNote.id }
              ) else {
            return
        }

        var note = updatedNote
        note.updatedAt = Date()

        notes[index] = note
        sortNotes()
        saveNotes()
    }

    // MARK: - Delete Note

    func deleteNote(id: UUID) {
        notes.removeAll { $0.id == id }
        saveNotes()
    }

    // MARK: - Save Notes

    private func saveNotes() {
        do {
            let data = try JSONEncoder().encode(notes)
            UserDefaults.standard.set(
                data,
                forKey: storageKey
            )
            print("Saved \(notes.count) note(s)")
        } catch {
            print("Failed to save notes: \(error)")
        }
    }

    // MARK: - Sort Notes

    private func sortNotes() {
        notes.sort {
            $0.updatedAt > $1.updatedAt
        }
    }
}


