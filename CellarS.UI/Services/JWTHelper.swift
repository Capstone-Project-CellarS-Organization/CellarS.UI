//
//  JWTHelper.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-14.
//

import Foundation

enum JWTHelper {

    // MARK: - Decode JWT payload

    /// Parse the entire JWT string out of the payload part and convert it into [String: Any]
    static func decodePayload(_ jwt: String) -> [String: Any]? {
        let segments = jwt.split(separator: ".")
        // JWT has three header.payload.signature
        guard segments.count > 1 else { return nil }

        let payloadSegment = String(segments[1])

        // base64url -> base64
        var base64 = payloadSegment
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        while base64.count % 4 != 0 {
            base64.append("=")
        }

        guard let data = Data(base64Encoded: base64) else { return nil }

        do {
            let object = try JSONSerialization.jsonObject(with: data, options: [])
            return object as? [String: Any]
        } catch {
            print("Failed to decode JWT payload: \(error)")
            return nil
        }
    }

    // MARK: - Build User from idToken

    /// Create an user ( including role ) by idToken from Cognito
    static func userFromIdToken(_ idToken: String) -> User? {
        guard let payload = decodePayload(idToken) else { return nil }

        let id    = payload["sub"] as? String ?? ""
        let email = payload["email"] as? String ?? ""
        let name  = payload["name"] as? String ?? ""

        // 自定义属性 custom:role
        let roleString = (payload["custom:role"] as? String) ?? "reader"
        let role = UserRole(rawValue: roleString) ?? .reader

        return User(
            id: id,
            name: name,
            email: email,
            role: role
        )
    }
}
