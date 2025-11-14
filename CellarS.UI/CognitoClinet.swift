//
//  CognitoClinet.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-19.
//

import Foundation

/// 占位版 CognitoClient
/// 负责跟 Cognito 通信（注册、刷新 token 等）
/// 目前只实现 signUp，内部先不真正调用网络，后面你可以再补。
final class CognitoClient {

    // 单例（方便在 AuthStore 里使用 .shared）
    static let shared = CognitoClient()

    private init() {}

    /// 注册新用户到 Cognito
    /// - Parameters:
    ///   - username: 通常用 email
    ///   - password: 密码
    ///   - userAttributes: 额外属性（email / name / custom:role 等）
    func signUp(
        username: String,
        password: String,
        userAttributes: [String: String]
    ) async throws {
        // 👉 这里暂时不实现真正的请求，等以后再接 AWS SDK 或 REST API
        // 现在只是假装成功什么都不做，这样 UI 逻辑可以先跑通。
        print("⚠️ [CognitoClient] signUp called with username=\(username), attributes=\(userAttributes)")
    }
}
