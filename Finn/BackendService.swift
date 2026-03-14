//
//  BackendService.swift
//  Finn
//
//  后端服务 - 统一调用你的 API（隐藏 MiniMax API Key）
//

import Foundation

// MARK: - Backend Service

class BackendService {
    // ⚠️ 替换为你的后端 URL
    private let baseURL = "https://your-finn-api.vercel.app"
    
    // 单例
    static let shared = BackendService()
    
    private init() {}
    
    // MARK: - 解析记账文本
    
    /// 调用后端 API 解析记账文本
    func parseTransaction(_ text: String) async throws -> ParsedTransaction {
        let userId = Self.getUserId()
        
        let url = URL(string: "\(baseURL)/api/parse")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30
        
        let body: [String: Any] = [
            "text": text,
            "userId": userId
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            // 尝试解析错误信息
            if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw BackendError.apiError(message: errorResponse.error)
            }
            throw BackendError.apiError(message: "请求失败 (\(httpResponse.statusCode))")
        }
        
        let parsed = try JSONDecoder().decode(ParsedTransaction.self, from: data)
        return parsed
    }
    
    // MARK: - 生成洞察
    
    /// 调用后端 API 生成智能洞察
    func generateInsight(
        transaction: ParsedTransaction,
        weeklyTotal: Double,
        monthlyTotal: Double,
        budget: Double?
    ) async throws -> String {
        let userId = Self.getUserId()
        
        let url = URL(string: "\(baseURL)/api/insight")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30
        
        let body: [String: Any] = [
            "transaction": [
                "amount": transaction.amount,
                "category": transaction.category,
                "description": transaction.description,
                "type": transaction.type.rawValue
            ],
            "weeklyTotal": weeklyTotal,
            "monthlyTotal": monthlyTotal,
            "budget": budget as Any,
            "userId": userId
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw BackendError.apiError(message: errorResponse.error)
            }
            throw BackendError.apiError(message: "生成洞察失败")
        }
        
        let result = try JSONDecoder().decode(InsightResponse.self, from: data)
        return result.insight
    }
    
    // MARK: - 健康检查
    
    /// 检查后端服务是否可用
    func healthCheck() async -> Bool {
        do {
            let url = URL(string: "\(baseURL)/health")!
            let (data, response) = try await URLSession.shared.data(from: url)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                return false
            }
            
            if let health = try? JSONDecoder().decode(HealthResponse.self, from: data) {
                return health.status == "ok"
            }
            
            return false
        } catch {
            return false
        }
    }
    
    // MARK: - 用户标识
    
    /// 获取或生成用户唯一标识（用于后端限流和统计）
    static func getUserId() -> String {
        let key = "FinnUserId"
        
        if let savedId = UserDefaults.standard.string(forKey: key) {
            return savedId
        }
        
        // 生成新的 UUID
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: key)
        return newId
    }
}

// MARK: - 数据模型

struct ErrorResponse: Codable {
    let error: String
}

struct InsightResponse: Codable {
    let insight: String
}

struct HealthResponse: Codable {
    let status: String
}

// MARK: - 错误类型

enum BackendError: LocalizedError {
    case invalidResponse
    case apiError(message: String)
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "服务器响应无效"
        case .apiError(let message):
            return message
        case .networkError:
            return "网络连接失败，请检查网络"
        }
    }
}

// MARK: - 使用示例

/*

## 🚀 如何使用

### 1. 配置后端 URL

在 `BackendService.swift` 第 14 行修改：

```swift
private let baseURL = "https://your-finn-api.vercel.app"
```

替换为你部署的后端地址。

---

### 2. 在 ContentView 中使用

```swift
private func sendMessage() {
    guard !inputText.isEmpty else { return }
    
    let userInput = inputText
    
    // 添加用户消息
    withAnimation(.easeOut(duration: 0.2)) {
        let userMessage = Message(
            id: UUID(),
            content: userInput,
            isFromUser: true,
            timestamp: Date(),
            tags: [],
            insight: nil,
            finnExpression: nil
        )
        messages.append(userMessage)
    }
    
    inputText = ""
    isLoading = true
    
    // ✅ 调用后端服务（不是直接调用 MiniMax）
    Task {
        do {
            // 1. 解析文本
            let parsed = try await BackendService.shared.parseTransaction(userInput)
            
            // 2. 生成洞察
            let insight = try await BackendService.shared.generateInsight(
                transaction: parsed,
                weeklyTotal: 180.0,
                monthlyTotal: 3240.0,
                budget: nil
            )
            
            // 3. 添加 Finn 回复
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.2)) {
                    isLoading = false
                    
                    let finnReply = Message(
                        id: UUID(),
                        content: "已记录。\(parsed.description) \(parsed.amount) 元，分类为\(parsed.category)。",
                        isFromUser: false,
                        timestamp: Date(),
                        tags: [
                            MessageTag(
                                type: .amount,
                                text: String(format: parsed.type == .income ? "+¥%.2f" : "-¥%.2f", parsed.amount)
                            ),
                            MessageTag(
                                type: .category,
                                text: getCategoryIcon(parsed.category) + " " + parsed.category,
                                color: .orange
                            ),
                            MessageTag(type: .mood, text: "日常")
                        ],
                        insight: insight,
                        finnExpression: .calculating
                    )
                    messages.append(finnReply)
                    
                    if parsed.type == .expense {
                        todayAmount += parsed.amount
                    }
                }
            }
            
        } catch let error as BackendError {
            // 后端错误
            await MainActor.run {
                isLoading = false
                
                let errorMessage = Message(
                    id: UUID(),
                    content: "抱歉，\(error.localizedDescription)",
                    isFromUser: false,
                    timestamp: Date(),
                    tags: [],
                    insight: nil,
                    finnExpression: .judging
                )
                messages.append(errorMessage)
            }
            
        } catch {
            // 其他错误
            await MainActor.run {
                isLoading = false
                
                let errorMessage = Message(
                    id: UUID(),
                    content: "抱歉，我没理解。能再说一遍吗？",
                    isFromUser: false,
                    timestamp: Date(),
                    tags: [],
                    insight: nil,
                    finnExpression: .judging
                )
                messages.append(errorMessage)
            }
        }
    }
}

private func getCategoryIcon(_ category: String) -> String {
    switch category {
    case "餐饮": return "🍜"
    case "交通": return "🚇"
    case "住房": return "🏠"
    case "娱乐": return "🎮"
    case "购物": return "🛒"
    case "医疗": return "💊"
    case "教育": return "📚"
    case "工资": return "💰"
    default: return "📦"
    }
}
```

---

### 3. 测试连接

在 App 启动时检查后端是否可用：

```swift
// 在 ContentView.onAppear 或 FinnApp.init 中
Task {
    let isHealthy = await BackendService.shared.healthCheck()
    if !isHealthy {
        print("⚠️ 后端服务不可用")
    } else {
        print("✅ 后端服务正常")
    }
}
```

---

### 4. 错误处理

```swift
do {
    let parsed = try await BackendService.shared.parseTransaction("午餐 25")
    print("✅ 解析成功: \(parsed)")
} catch BackendError.apiError(let message) {
    print("❌ API 错误: \(message)")
} catch BackendError.networkError {
    print("❌ 网络错误")
} catch {
    print("❌ 未知错误: \(error)")
}
```

---

*/
