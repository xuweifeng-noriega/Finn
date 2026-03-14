//
//  MinimaxService.swift
//  Finn
//
//  MiniMax API 集成 - 智能解析记账文本
//

import Foundation

// MARK: - MiniMax Service

class MinimaxService {
    private let apiKey: String
    private let groupId: String
    private let baseURL = "https://api.minimax.chat/v1"
    
    init(apiKey: String, groupId: String) {
        self.apiKey = apiKey
        self.groupId = groupId
    }
    
    // MARK: - 智能解析记账文本
    
    /// 解析用户输入的记账文本，提取金额、分类、描述
    func parseTransaction(_ text: String) async throws -> ParsedTransaction {
        let prompt = """
        你是 Finn，一只精明的狐狸记账助手。
        请解析以下记账文本，提取关键信息：
        
        用户输入："\(text)"
        
        请严格按照以下 JSON 格式返回（不要有任何其他文字）：
        {
          "amount": 数字,
          "category": "分类名称",
          "description": "简短描述",
          "type": "expense 或 income"
        }
        
        分类只能是：餐饮、交通、住房、娱乐、购物、医疗、教育、工资、其他。
        当用户输入类似「咖啡 20」「地铁 8」这类「消费名称 + 数字」时，应将最后的数字识别为金额（如 20 或 8），而不是描述。
        """
        
        let messages = [
            MinimaxMessage(role: "system", content: "你是精明的狐狸记账助手 Finn，专门帮用户记账。你只返回 JSON 格式的数据，不说其他话。"),
            MinimaxMessage(role: "user", content: prompt)
        ]
        
        let request = MinimaxChatRequest(
            model: "abab6.5-chat",
            messages: messages,
            temperature: 0.1,  // 低温度，确保输出稳定
            maxTokens: 200
        )
        
        let response = try await sendChatRequest(request)
        
        // 解析返回的 JSON
        guard let content = response.choices.first?.message.content else {
            throw MinimaxError.emptyResponse
        }
        
        // 提取 JSON（可能包含其他文字）
        let jsonString = extractJSON(from: content)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw MinimaxError.invalidJSON
        }
        
        let parsed = try JSONDecoder().decode(ParsedTransaction.self, from: jsonData)
        return parsed
    }
    
    // MARK: - 生成智能洞察
    
    /// 根据交易历史生成 Finn 的洞察建议
    func generateInsight(
        transaction: ParsedTransaction,
        weeklyTotal: Double,
        monthlyTotal: Double,
        budget: Double?
    ) async throws -> String {
        let budgetText = budget.map { "预算 ¥\($0)" } ?? "未设置预算"
        
        let prompt = """
        用户刚记了一笔账：
        - 金额：¥\(transaction.amount)
        - 分类：\(transaction.category)
        - 描述：\(transaction.description)
        
        统计数据：
        - 本周 \(transaction.category) 支出：¥\(weeklyTotal)
        - 本月总支出：¥\(monthlyTotal)
        - \(budgetText)
        
        请作为精明的狐狸 Finn，给出一句简短的洞察或建议（不超过 30 字）。
        要求：
        1. 克制、专业，不啰嗦
        2. 如果接近预算，给予警告
        3. 如果表现良好，给予鼓励
        4. 不要用 emoji
        """
        
        let messages = [
            MinimaxMessage(role: "system", content: "你是精明的狐狸 Finn，用简短专业的话给出理财建议。"),
            MinimaxMessage(role: "user", content: prompt)
        ]
        
        let request = MinimaxChatRequest(
            model: "abab6.5-chat",
            messages: messages,
            temperature: 0.7,
            maxTokens: 100
        )
        
        let response = try await sendChatRequest(request)
        
        return response.choices.first?.message.content ?? "继续保持记账习惯"
    }
    
    // MARK: - 网络请求
    
    private func sendChatRequest(_ request: MinimaxChatRequest) async throws -> MinimaxChatResponse {
        var urlRequest = URLRequest(url: URL(string: "\(baseURL)/text/chatcompletion_v2")!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue(groupId, forHTTPHeaderField: "GroupId")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        urlRequest.httpBody = try encoder.encode(request)
        
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw MinimaxError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw MinimaxError.apiError(statusCode: httpResponse.statusCode, message: errorMessage)
        }
        
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        
        let chatResponse = try decoder.decode(MinimaxChatResponse.self, from: data)
        return chatResponse
    }
    
    // MARK: - 辅助函数
    
    /// 从文本中提取 JSON（去除多余的文字）
    private func extractJSON(from text: String) -> String {
        // 尝试提取 { ... } 之间的内容
        if let startIndex = text.firstIndex(of: "{"),
           let endIndex = text.lastIndex(of: "}") {
            return String(text[startIndex...endIndex])
        }
        return text
    }
}

// MARK: - 数据模型

/// 解析后的交易数据
struct ParsedTransaction: Codable {
    let amount: Double
    let category: String
    let description: String
    let type: TransactionType
    
    init(amount: Double, category: String, description: String, type: TransactionType) {
        self.amount = amount
        self.category = category
        self.description = description
        self.type = type
    }
    
    enum TransactionType: String, Codable {
        case expense
        case income
    }
}

/// MiniMax 聊天请求
struct MinimaxChatRequest: Codable {
    let model: String
    let messages: [MinimaxMessage]
    let temperature: Double
    let maxTokens: Int
}

/// MiniMax 消息
struct MinimaxMessage: Codable {
    let role: String  // system, user, assistant
    let content: String
}

/// MiniMax 聊天响应
struct MinimaxChatResponse: Codable {
    let choices: [MinimaxChoice]
    let usage: MinimaxUsage?
    
    struct MinimaxChoice: Codable {
        let message: MinimaxMessage
        let finishReason: String?
    }
    
    struct MinimaxUsage: Codable {
        let totalTokens: Int
    }
}

/// MiniMax 错误
enum MinimaxError: LocalizedError {
    case emptyResponse
    case invalidJSON
    case invalidResponse
    case apiError(statusCode: Int, message: String)
    
    var errorDescription: String? {
        switch self {
        case .emptyResponse:
            return "MiniMax 返回空响应"
        case .invalidJSON:
            return "无法解析 JSON"
        case .invalidResponse:
            return "无效的响应"
        case .apiError(let statusCode, let message):
            return "API 错误 (\(statusCode)): \(message)"
        }
    }
}

// MARK: - 使用示例

/*

## 🚀 如何使用

### 1. 创建 Service

```swift
let minimax = MinimaxService(
    apiKey: "你的 API Key",
    groupId: "你的 Group ID"
)
```

### 2. 解析记账文本

```swift
Task {
    do {
        let parsed = try await minimax.parseTransaction("午餐 25 块")
        print(parsed.amount)      // 25.0
        print(parsed.category)    // "餐饮"
        print(parsed.description) // "午餐"
    } catch {
        print("解析失败: \(error)")
    }
}
```

### 3. 生成洞察

```swift
let insight = try await minimax.generateInsight(
    transaction: parsed,
    weeklyTotal: 180.0,
    monthlyTotal: 3240.0,
    budget: 1500.0
)
print(insight)  // "本周餐饮已花费 ¥180，接近预算上限"
```

---

## 🔐 API Key 配置

### 方法 1：从环境变量读取（开发阶段）

```swift
let apiKey = ProcessInfo.processInfo.environment["MINIMAX_API_KEY"] ?? ""
let groupId = ProcessInfo.processInfo.environment["MINIMAX_GROUP_ID"] ?? ""
```

### 方法 2：存储在 Keychain（生产环境）

```swift
struct KeychainService {
    static func saveMinimaxCredentials(apiKey: String, groupId: String) {
        // 保存 API Key
        save(key: "MinimaxAPIKey", value: apiKey)
        // 保存 Group ID
        save(key: "MinimaxGroupID", value: groupId)
    }
    
    static func loadMinimaxCredentials() -> (apiKey: String?, groupId: String?) {
        let apiKey = load(key: "MinimaxAPIKey")
        let groupId = load(key: "MinimaxGroupID")
        return (apiKey, groupId)
    }
    
    private static func save(key: String, value: String) {
        let data = value.data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        SecItemDelete(query as CFDictionary)  // 删除旧的
        SecItemAdd(query as CFDictionary, nil)
    }
    
    private static func load(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true
        ]
        
        var result: AnyObject?
        SecItemCopyMatching(query as CFDictionary, &result)
        
        if let data = result as? Data {
            return String(data: data, encoding: .utf8)
        }
        return nil
    }
}
```

### 方法 3：在设置页配置

```swift
// SettingsView.swift 中添加
struct APISettingsView: View {
    @State private var apiKey = ""
    @State private var groupId = ""
    
    var body: some View {
        VStack(spacing: 16) {
            Text("MiniMax API 配置")
                .font(.finnTitle)
            
            TextField("API Key", text: $apiKey)
                .textFieldStyle(.roundedBorder)
            
            TextField("Group ID", text: $groupId)
                .textFieldStyle(.roundedBorder)
            
            Button("保存") {
                KeychainService.saveMinimaxCredentials(
                    apiKey: apiKey,
                    groupId: groupId
                )
            }
            .finnPrimaryButton()
        }
        .padding()
    }
}
```

---

## 📝 集成到 ContentView

### 更新 ContentView.swift

```swift
struct ContentView: View {
    @State private var messages: [Message] = []
    @State private var inputText = ""
    @State private var isLoading = false
    
    // MiniMax Service
    private let minimax: MinimaxService
    
    init() {
        // 从 Keychain 加载凭证
        let credentials = KeychainService.loadMinimaxCredentials()
        self.minimax = MinimaxService(
            apiKey: credentials.apiKey ?? "",
            groupId: credentials.groupId ?? ""
        )
    }
    
    // ... UI 代码 ...
    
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
        
        // 调用 MiniMax API
        Task {
            do {
                // 1. 解析文本
                let parsed = try await minimax.parseTransaction(userInput)
                
                // 2. 生成洞察
                let insight = try await minimax.generateInsight(
                    transaction: parsed,
                    weeklyTotal: 180.0,  // 从数据库查询
                    monthlyTotal: 3240.0,
                    budget: 1500.0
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
                                    text: "\(Transaction.iconForCategory(parsed.category)) \(parsed.category)",
                                    color: .orange
                                ),
                                MessageTag(type: .mood, text: "日常")
                            ],
                            insight: insight,
                            finnExpression: .calculating
                        )
                        messages.append(finnReply)
                    }
                }
                
            } catch {
                // 错误处理
                await MainActor.run {
                    isLoading = false
                    
                    let errorMessage = Message(
                        id: UUID(),
                        content: "抱歉，我没理解。能再说一遍吗？\n（\(error.localizedDescription)）",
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
}
```

---

## 🧪 测试用例

```swift
// 测试解析功能
let testCases = [
    "午餐 25",
    "打车花了 38 块",
    "买了一杯咖啡 30",
    "发工资 8500",
    "房租 2000",
    "看电影 80"
]

for testCase in testCases {
    let parsed = try await minimax.parseTransaction(testCase)
    print("\(testCase) → \(parsed.amount) 元，\(parsed.category)")
}
```

---

## 💡 优化建议

### 1. 缓存常见解析结果
```swift
class MinimaxCache {
    private var cache: [String: ParsedTransaction] = [:]
    
    func get(_ text: String) -> ParsedTransaction? {
        return cache[text]
    }
    
    func set(_ text: String, result: ParsedTransaction) {
        cache[text] = result
    }
}
```

### 2. 添加重试机制
```swift
func parseTransactionWithRetry(_ text: String, maxRetries: Int = 3) async throws -> ParsedTransaction {
    var lastError: Error?
    
    for attempt in 1...maxRetries {
        do {
            return try await parseTransaction(text)
        } catch {
            lastError = error
            if attempt < maxRetries {
                try await Task.sleep(nanoseconds: UInt64(attempt) * 500_000_000)  // 0.5s, 1s, 1.5s
            }
        }
    }
    
    throw lastError ?? MinimaxError.emptyResponse
}
```

### 3. 添加超时控制
```swift
func parseTransaction(_ text: String) async throws -> ParsedTransaction {
    try await withTimeout(seconds: 10) {
        // 原有代码
    }
}
```

---

*/
