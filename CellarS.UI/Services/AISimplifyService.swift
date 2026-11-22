//
//  AISimplifyService.swift.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-10-05.
//

import Foundation

final class AISimplifyService {

    static let shared = AISimplifyService()

    private init() {}

    private struct SimplifyRequest: Encodable {
        let text: String
    }

    private struct SimplifyResponse: Decodable {
        let simplifiedText: String
    }
    
    func simplify(text: String) async throws -> String {

        guard let url = URL(
            string: "https://epinions-interstate-ceramic-vary.trycloudflare.com/api/ai/simplify"
        ) else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        let body = SimplifyRequest(text: text)
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown error"
            print("AI Simplify server error:", errorText)
            throw URLError(.badServerResponse)
        }

        let result = try JSONDecoder().decode(
            SimplifyResponse.self,
            from: data
        )

        return result.simplifiedText
    }
    
    private struct ExplainResponse: Decodable {
        let explanation: String
    }

    func explain(text: String) async throws -> String {
        let baseURL = "https://epinions-interstate-ceramic-vary.trycloudflare.com"

        guard let url = URL(string: "\(baseURL)/api/ai/explain") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(SimplifyRequest(text: text))

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        return try JSONDecoder()
            .decode(ExplainResponse.self, from: data)
            .explanation
    }


    
}
