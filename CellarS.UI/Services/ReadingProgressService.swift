//
//  ReadingProgressService.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-11-24.
//

import Foundation

// One upload worker per authenticated user and book. New page events
// replace queued snapshots, but never cancel an in-flight PUT.
@MainActor
final class ReadingProgressService {
    static let shared = ReadingProgressService()

    private struct Payload: Encodable, Equatable {
        let progressPct: Double
        let currentLocation: String
    }

    private struct Key: Hashable {
        let userID: String
        let bookID: Int
    }

    private struct Pending {
        let payload: Payload
        let token: String
    }

    private var pending: [Key: Pending] = [:]
    private var workers: Set<Key> = []

    private init() {}
    
    private var profileSnapshots: [String: [Int: ProfileReadingProgress]] = [:]

    func profileSnapshot(
        bookID: Int,
        userID: String
    ) -> ProfileReadingProgress? {
        profileSnapshots[userID]?[bookID]
    }

    func enqueue(bookID: Int, userID: String, page: Int,
                 totalPages: Int, auth: AuthStore) {
        guard auth.isAuthenticated, auth.userID == userID,
              auth.role == .student || auth.role == .reader,
              let token = auth.token, bookID > 0,
              totalPages > 0, page > 0, page <= totalPages else { return }

        let key = Key(userID: userID, bookID: bookID)
        let pct = (Double(page) / Double(totalPages) * 10000).rounded() / 100
        
        let timestamp = ISO8601DateFormatter()
        timestamp.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        profileSnapshots[userID, default: [:]][bookID] = ProfileReadingProgress(
            bookId: bookID,
            progressPct: pct,
            currentLocation: "page:\(page)",
            lastOpenedAt: timestamp.string(from: Date())
        )
        
        let payload = Payload(progressPct: pct, currentLocation: "page:\(page)")
        pending[key] = Pending(payload: payload, token: token)
        guard workers.insert(key).inserted else { return }
        Task { await drain(key, auth: auth) }
    }

    private func drain(_ key: Key, auth: AuthStore) async {
        defer { workers.remove(key) }
        while pending[key] != nil {
            // Coalesce page events for two seconds, even during continuous scrolling.
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard let item = pending.removeValue(forKey: key) else { break }
            guard auth.isAuthenticated, auth.userID == key.userID,
                  auth.token == item.token else { continue }
            do {
                var request = URLRequest(url: APIConfiguration.baseURL
                    .appendingPathComponent("reading-progress")
                    .appendingPathComponent(String(key.bookID)))
                request.httpMethod = "PUT"
                request.timeoutInterval = 20
                request.setValue("Bearer \(item.token)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try JSONEncoder().encode(item.payload)
                let (_, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw AuthError.invalidResponse
                }
                guard (200...299).contains(http.statusCode) else {
                    throw AuthError.server("HTTP \(http.statusCode)")
                }
                print("DEBUG PROGRESS SYNC SUCCESS: book \(key.bookID), \(item.payload.currentLocation), \(item.payload.progressPct)%")
            } catch {
                print("DEBUG PROGRESS SYNC FAILED: \(error.localizedDescription)")
                // Local progress remains available. The next page event retries.
            }
        }
    }
}
