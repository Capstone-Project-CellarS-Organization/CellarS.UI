//
//  User+JWT.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-14.
//

import Foundation

extension User {
    static func from(idToken: String) -> User? {
        guard let payload = JWTHelper.decodePayload(idToken) else { return nil }

        // Cognito will have sub/cognito:username/email/name
        let userId = payload["sub"] as? String
            ?? payload["cognito:username"] as? String
            ?? UUID().uuidString

        let email = payload["email"] as? String ?? ""
        let name =
            (payload["name"] as? String) ??
            (payload["given_name"] as? String) ??
            email

        // reader cognito:groups to get the role
        let groups = (payload["cognito:groups"] as? [String]) ?? []

        let mainRole: UserRole = groups
            .compactMap { UserRole(rawValue: $0.lowercased()) }
            .first ?? .reader

        return User(
            id: userId,
            name: name,
            email: email,
            password: nil,
            role: mainRole
        )
    }
}
