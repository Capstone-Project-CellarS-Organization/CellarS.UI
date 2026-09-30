//
//  PublisherHomeView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-11-23.
//

import SwiftUI

struct PublisherUploadView: View {
    @EnvironmentObject private var auth: AuthStore
    
    @State private var title: String = ""
    @State private var author: String = ""
    @State private var genre: String = ""
    @State private var description: String = ""
    @State private var coverImageUrl: String = ""
    @State private var isbn: String = ""
    
    @State private var publishedDate = Date()
    
    @State private var isSubmitting = false
    @State private var successMessage: String?
    @State private var errorMessage: String?
    
    private let booksBaseURL = APIConfiguration.baseURL.appendingPathComponent("books")
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Book Info") {
                    TextField("Title", text: $title)
                    TextField("Author", text: $author)
                    TextField("Genre", text: $genre)
                    TextField("Cover image URL (optional)", text: $coverImageUrl)
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                    TextField("ISBN", text: $isbn)
                    DatePicker("Published At", selection: $publishedDate, displayedComponents: .date)
                }
                
                if let successMessage {
                    Text(successMessage)
                        .foregroundStyle(.green)
                }
                
                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
                
                Section {
                    Button {
                        Task {
                            await uploadBook()
                        }
                    } label: {
                        if isSubmitting {
                            ProgressView()
                        } else {
                            Text("Upload Book")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(!canSubmit || isSubmitting)
                }
            }
            .navigationTitle("Upload Book")
        }
    }
    
    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        !author.trimmingCharacters(in: .whitespaces).isEmpty &&
        !genre.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    @MainActor
    private func uploadBook() async {
        guard let token = auth.token else {
            errorMessage = "You are not logged in."
            return
        }
        
        isSubmitting = true
        successMessage = nil
        errorMessage = nil
        
        do {
            var request = URLRequest(url: booksBaseURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            
            let formatter = ISO8601DateFormatter()
            let isoDate = formatter.string(from: publishedDate)
            
            let body = CreateBookRequest(
                title: title,
                author: author,
                genre: genre,
                description: description.isEmpty ? nil : description,
                coverImageURL: coverImageUrl.isEmpty ? nil : coverImageUrl,
                isbn: isbn.isEmpty ? nil : isbn,
                publishedAt: isoDate
            )
            request.httpBody = try JSONEncoder().encode(body)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw AuthError.invalidResponse
            }
            
            if !(200...299).contains(http.statusCode) {
                let msg = String(data: data, encoding: .utf8) ?? "Upload failed."
                throw AuthError.server(msg)
            }
            
            _ = try? JSONDecoder().decode(Book.self, from: data)
            
            successMessage = "Book uploaded for approval."
            errorMessage = nil
            
            title = ""
            author = ""
            genre = ""
            coverImageUrl = ""
            description = ""
            isbn = ""
            publishedDate = Date()
        } catch {
            errorMessage = error.localizedDescription
            successMessage = nil
        }
        
        isSubmitting = false
    }
}

#Preview {
    PublisherUploadView()
}
