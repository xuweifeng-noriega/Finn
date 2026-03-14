//
//  AuthService.swift
//  Finn
//
//  后端注册/登录 API 调用，与阶段 1 后端约定一致
//

import Foundation

/// 后端认证接口（与 finn-app/backend 阶段 1 约定一致）
/// 请求：POST /auth/register 或 /auth/login，Body: { "email": "", "password": "" }
/// 成功：200，Body: { "token": "JWT", "user": { "id": 1, "email": "..." } }
/// 失败：4xx，Body: { "error": "错误信息" }
enum AuthService {
    
    /// 后端 base URL，部署后改为你的服务器地址（如 https://your-finn-api.vercel.app）
    static var backendBaseURL: String = "http://localhost:3000"
    
    struct AuthResponse: Codable {
        let token: String
        let user: AuthUser?
        struct AuthUser: Codable {
            let id: Int?
            let email: String
        }
    }
    
    struct ErrorResponse: Codable {
        let error: String?
    }
    
    /// 注册：POST /auth/register
    static func register(email: String, password: String) async throws -> AuthResponse {
        let url = URL(string: "\(backendBaseURL)/auth/register")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["email": email, "password": password])
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }
        
        if http.statusCode == 200 {
            let decoder = JSONDecoder()
            return try decoder.decode(AuthResponse.self, from: data)
        }
        
        let message = (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.error
            ?? String(data: data, encoding: .utf8)
            ?? "注册失败"
        throw AuthError.serverError(statusCode: http.statusCode, message: message)
    }
    
    /// 登录：POST /auth/login
    static func login(email: String, password: String) async throws -> AuthResponse {
        let url = URL(string: "\(backendBaseURL)/auth/login")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["email": email, "password": password])
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }
        
        if http.statusCode == 200 {
            let decoder = JSONDecoder()
            return try decoder.decode(AuthResponse.self, from: data)
        }
        
        let message = (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.error
            ?? String(data: data, encoding: .utf8)
            ?? "登录失败"
        throw AuthError.serverError(statusCode: http.statusCode, message: message)
    }
}

enum AuthError: LocalizedError {
    case invalidResponse
    case serverError(statusCode: Int, message: String)
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "服务器响应异常"
        case .serverError(_, let message):
            return message
        }
    }
}
