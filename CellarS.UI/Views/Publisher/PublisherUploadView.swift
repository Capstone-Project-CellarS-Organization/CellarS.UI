import SwiftUI
import UniformTypeIdentifiers

struct PublisherUploadView: View {
    @EnvironmentObject private var auth: AuthStore

    @State private var title = ""
    @State private var author = ""
    @State private var genre = ""
    @State private var description = ""
    @State private var coverImageUrl = ""
    @State private var isbn = ""
    @State private var publishedDate = Date()
    @State private var rightsType = "PublicDomain"
    @State private var rightsHolderName = ""
    @State private var licenseName = ""
    @State private var rightsEvidenceUrl = ""
    @State private var rightsConfirmed = false
    @State private var selectedPDF: URL?
    @State private var isPickingPDF = false
    @State private var pendingBookID: Int?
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

                Section("Sharing Rights") {
                    TextField("Rights holder name", text: $rightsHolderName)
                    Picker("Rights type", selection: $rightsType) {
                        Text("Public domain").tag("PublicDomain")
                        Text("Open license").tag("OpenLicense")
                    }
                    if rightsType == "OpenLicense" {
                        TextField("License name (e.g. CC BY 4.0)", text: $licenseName)
                    }
                    TextField("Source or license URL (https://…)", text: $rightsEvidenceUrl)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    Toggle("I have the right to share this book under these terms", isOn: $rightsConfirmed)
                    Text("An administrator will review the rights information before readers can borrow the book.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("PDF Book") {
                    Button {
                        isPickingPDF = true
                    } label: {
                        Label(selectedPDF?.lastPathComponent ?? "Choose PDF", systemImage: "doc.badge.plus")
                    }
                    if let selectedPDF {
                        Text(selectedPDF.lastPathComponent)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Text("PDF only, up to 50 MB. The book is available to readers after approval.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let successMessage {
                    Text(successMessage).foregroundStyle(.green)
                }
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }

                Section {
                    Button {
                        Task { await uploadBook() }
                    } label: {
                        if isSubmitting {
                            ProgressView()
                        } else {
                            Text(pendingBookID == nil ? "Submit for Approval" : "Retry PDF Upload")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(!canSubmit || isSubmitting)
                }
            }
            .navigationTitle("Upload Book")
            .fileImporter(isPresented: $isPickingPDF, allowedContentTypes: [.pdf], allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    selectedPDF = urls.first
                    errorMessage = nil
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private var canSubmit: Bool {
        if pendingBookID != nil { return selectedPDF != nil }
        return !title.trimmingCharacters(in: .whitespaces).isEmpty
            && !author.trimmingCharacters(in: .whitespaces).isEmpty
            && !genre.trimmingCharacters(in: .whitespaces).isEmpty
            && !rightsHolderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (rightsType != "OpenLicense" || !licenseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && URL(string: rightsEvidenceUrl)?.scheme == "https"
            && rightsConfirmed
            && selectedPDF != nil
    }

    @MainActor
    private func uploadBook() async {
        guard let token = auth.token else {
            errorMessage = "You are not logged in."
            return
        }
        guard let selectedPDF else {
            errorMessage = "Choose a PDF book first."
            return
        }

        isSubmitting = true
        successMessage = nil
        errorMessage = nil
        defer { isSubmitting = false }

        do {
            if pendingBookID == nil {
                var request = URLRequest(url: booksBaseURL)
                request.httpMethod = "POST"
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                let formatter = ISO8601DateFormatter()
                let body = CreateBookRequest(
                    title: title,
                    author: author,
                    genre: genre,
                    description: description.isEmpty ? nil : description,
                    coverImageURL: coverImageUrl.isEmpty ? nil : coverImageUrl,
                    isbn: isbn.isEmpty ? nil : isbn,
                    publishedAt: formatter.string(from: publishedDate),
                    rightsType: rightsType,
                    licenseName: rightsType == "OpenLicense" ? licenseName.trimmingCharacters(in: .whitespacesAndNewlines) : nil,
                    rightsEvidenceUrl: rightsEvidenceUrl.trimmingCharacters(in: .whitespacesAndNewlines),
                    rightsHolderName: rightsHolderName.trimmingCharacters(in: .whitespacesAndNewlines),
                    rightsConfirmed: rightsConfirmed
                )
                request.httpBody = try JSONEncoder().encode(body)
                let (data, response) = try await URLSession.shared.data(for: request)
                try validate(response, data: data)
                pendingBookID = try JSONDecoder().decode(Book.self, from: data).id
            }

            guard let bookID = pendingBookID else { throw AuthError.invalidResponse }
            try await uploadPDF(at: selectedPDF, bookID: bookID, token: token)
            successMessage = "PDF uploaded. The book is now waiting for approval."
            resetForm()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func uploadPDF(at url: URL, bookID: Int, token: String) async throws {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        guard let fileSize = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              fileSize > 0,
              fileSize <= 50 * 1024 * 1024 else {
            throw AuthError.server("Choose a non-empty PDF smaller than 50 MB.")
        }
        let fileData = try Data(contentsOf: url)
        guard fileData.count == fileSize, fileData.starts(with: Data("%PDF-".utf8)) else {
            throw AuthError.server("The selected file is not a valid PDF.")
        }
        guard !fileData.isEmpty, fileData.count <= 50 * 1024 * 1024 else {
            throw AuthError.server("Choose a non-empty PDF smaller than 50 MB.")
        }

        let boundary = "CellarS-\(UUID().uuidString)"
        var payload = Data()
        payload.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"book.pdf\"\r\nContent-Type: application/pdf\r\n\r\n".utf8))
        payload.append(fileData)
        payload.append(Data("\r\n--\(boundary)--\r\n".utf8))

        let url = booksBaseURL.appendingPathComponent(String(bookID)).appendingPathComponent("content")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        let (data, response) = try await URLSession.shared.upload(for: request, from: payload)
        try validate(response, data: data)
    }

    private func validate(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            if let serverError = try? JSONDecoder().decode(ServerError.self, from: data) {
                throw AuthError.server(serverError.error)
            }
            throw AuthError.server(String(data: data, encoding: .utf8) ?? "Upload failed (\(http.statusCode)).")
        }
    }

    private func resetForm() {
        title = ""
        author = ""
        genre = ""
        description = ""
        coverImageUrl = ""
        isbn = ""
        publishedDate = Date()
        rightsType = "PublicDomain"
        rightsHolderName = ""
        licenseName = ""
        rightsEvidenceUrl = ""
        rightsConfirmed = false
        selectedPDF = nil
        pendingBookID = nil
    }
}

private struct ServerError: Decodable {
    let error: String
}

