import Foundation
import Combine

@MainActor
final class ProfilePictureStore: ObservableObject {
    @Published private(set) var imageData: Data?
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    @Published private(set) var errorMessage: String?

    private let session: URLSession
    private let baseURL: URL
    private var token: String?
    private var generation = UUID()
    private var revision = 0

    init(session: URLSession = .shared, baseURL: URL = APIConfiguration.baseURL) {
        self.session = session
        self.baseURL = baseURL
    }

    func configure(token: String?) {
        guard self.token != token else { return }
        self.token = token
        generation = UUID()
        revision += 1
        imageData = nil
        errorMessage = nil
        isLoading = false
        isSaving = false
    }

    func reportSelectionError(_ message: String) { errorMessage = message }

    func load() async {
        guard let token, !isSaving else { return }
        let current = generation
        revision += 1
        let operation = revision
        isLoading = true
        defer { if generation == current && revision == operation { isLoading = false } }
        do {
            let (data, response) = try await session.data(for: request(method: "GET", token: token))
            guard generation == current, revision == operation else { return }
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            if http.statusCode == 404 {
                imageData = nil
                errorMessage = nil
                return
            }
            try validate(http, data: data)
            imageData = data
            errorMessage = nil
        } catch {
            guard generation == current, revision == operation, !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }

    func upload(jpeg: Data) async {
        guard let token, !isSaving else { return }
        guard !jpeg.isEmpty, jpeg.count <= 5 * 1024 * 1024 else {
            errorMessage = "Choose an image smaller than 5 MB."
            return
        }
        let current = generation
        revision += 1
        let operation = revision
        isSaving = true
        isLoading = false
        errorMessage = nil
        defer { if generation == current && revision == operation { isSaving = false } }
        do {
            let boundary = "CellarS-\(UUID().uuidString)"
            var payload = Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"profile.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8)
            payload.append(jpeg)
            payload.append(Data("\r\n--\(boundary)--\r\n".utf8))
            var upload = request(method: "PUT", token: token)
            upload.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            upload.httpBody = payload
            let (data, response) = try await session.data(for: upload)
            guard generation == current, revision == operation else { return }
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            try validate(http, data: data)
            imageData = jpeg
        } catch {
            guard generation == current, revision == operation, !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }

    func remove() async {
        guard let token, !isSaving else { return }
        let current = generation
        revision += 1
        let operation = revision
        isSaving = true
        isLoading = false
        errorMessage = nil
        defer { if generation == current && revision == operation { isSaving = false } }
        do {
            let (data, response) = try await session.data(for: request(method: "DELETE", token: token))
            guard generation == current, revision == operation else { return }
            guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
            try validate(http, data: data)
            imageData = nil
        } catch {
            guard generation == current, revision == operation, !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }

    private func request(method: String, token: String) -> URLRequest {
        var request = URLRequest(url: baseURL.appendingPathComponent("me/profile-picture"))
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 45
        return request
    }

    private func validate(_ response: HTTPURLResponse, data: Data) throws {
        guard (200...299).contains(response.statusCode) else {
            struct Failure: Decodable { let error: String }
            let message = (try? JSONDecoder().decode(Failure.self, from: data))?.error
            throw AuthError.server(message ?? "Your profile picture could not be updated or loaded (HTTP \(response.statusCode)). Please try again.")
        }
    }
}
