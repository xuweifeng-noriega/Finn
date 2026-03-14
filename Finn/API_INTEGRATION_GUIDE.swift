//
//  API_INTEGRATION_GUIDE.swift
//  Finn
//
//  API 集成指南 - 从模拟数据到真实 API
//

/*

# 🔌 Finn API 集成指南

---

## 📊 当前状态

### ✅ 已实现（模拟数据）

当前 Finn 使用**模拟数据**进行界面展示：

```swift
// ContentView.swift - 模拟 Finn 回复
DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
    let finnReply = Message(
        content: "已记录。午餐 25 元，分类为餐饮。",
        tags: [...],
        insight: "本周餐饮已花费 ¥180，接近预算上限"
    )
    messages.append(finnReply)
}

// AnalyticsView.swift - 模拟分类数据
@State private var categoryData: [CategoryExpense] = CategoryExpense.sampleData
```

### ❌ 未实现

- ❌ 真实 API 调用
- ❌ 数据持久化（SwiftData / CoreData）
- ❌ 用户认证
- ❌ 云同步
- ❌ 智能解析（NLP）

---

## 🏗️ 推荐架构

### 分层设计

```
┌─────────────────────────────────┐
│   UI Layer (Views)              │ ← 当前已完成
│   - ContentView                 │
│   - AnalyticsView               │
│   - SettingsView                │
└─────────────────────────────────┘
           ↓ ↑
┌─────────────────────────────────┐
│   ViewModel Layer               │ ← 需要添加
│   - TransactionViewModel        │
│   - AnalyticsViewModel          │
│   - SettingsViewModel           │
└─────────────────────────────────┘
           ↓ ↑
┌─────────────────────────────────┐
│   Service Layer                 │ ← 需要添加
│   - TransactionService          │
│   - AnalyticsService            │
│   - AIService (智能解析)        │
└─────────────────────────────────┘
           ↓ ↑
┌─────────────────────────────────┐
│   Data Layer                    │ ← 需要添加
│   - SwiftData Models            │
│   - Network Layer               │
│   - Local Storage               │
└─────────────────────────────────┘
```

---

## 📝 实现步骤

### 步骤 1：定义数据模型（SwiftData）

创建 `Models/Transaction.swift`：

```swift
import SwiftData
import Foundation

@Model
final class Transaction {
    var id: UUID
    var amount: Double
    var category: String
    var categoryIcon: String
    var description: String
    var type: TransactionType  // income / expense
    var timestamp: Date
    var mood: String?
    
    init(amount: Double, category: String, description: String, type: TransactionType) {
        self.id = UUID()
        self.amount = amount
        self.category = category
        self.categoryIcon = Self.iconForCategory(category)
        self.description = description
        self.type = type
        self.timestamp = Date()
    }
    
    static func iconForCategory(_ category: String) -> String {
        switch category {
        case "餐饮": return "🍜"
        case "交通": return "🚇"
        case "住房": return "🏠"
        case "娱乐": return "🎮"
        case "工资": return "💰"
        default: return "📦"
        }
    }
}

enum TransactionType: Codable {
    case income
    case expense
}
```

### 步骤 2：创建 ViewModel

创建 `ViewModels/TransactionViewModel.swift`：

```swift
import SwiftUI
import SwiftData

@Observable
class TransactionViewModel {
    private let modelContext: ModelContext
    private let aiService: AIService
    
    var messages: [Message] = []
    var isLoading = false
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.aiService = AIService()
        loadRecentMessages()
    }
    
    // 发送消息
    func sendMessage(_ text: String) async {
        // 1. 添加用户消息
        let userMessage = Message(
            id: UUID(),
            content: text,
            isFromUser: true,
            timestamp: Date(),
            tags: [],
            insight: nil,
            finnExpression: nil
        )
        messages.append(userMessage)
        
        isLoading = true
        
        do {
            // 2. 智能解析（调用 AI API）
            let parsed = try await aiService.parseTransaction(text)
            
            // 3. 保存到数据库
            let transaction = Transaction(
                amount: parsed.amount,
                category: parsed.category,
                description: parsed.description,
                type: .expense
            )
            modelContext.insert(transaction)
            try modelContext.save()
            
            // 4. 生成 Finn 回复
            let finnReply = await generateFinnReply(for: transaction)
            messages.append(finnReply)
            
        } catch {
            // 错误处理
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
        
        isLoading = false
    }
    
    // 生成 Finn 回复
    private func generateFinnReply(for transaction: Transaction) async -> Message {
        let insight = await aiService.generateInsight(for: transaction)
        
        return Message(
            id: UUID(),
            content: "已记录。\(transaction.description) \(transaction.amount) 元，分类为\(transaction.category)。",
            isFromUser: false,
            timestamp: Date(),
            tags: [
                MessageTag(type: .amount, text: String(format: "-¥%.2f", transaction.amount)),
                MessageTag(type: .category, text: "\(transaction.categoryIcon) \(transaction.category)", color: .orange),
                MessageTag(type: .mood, text: transaction.mood ?? "日常")
            ],
            insight: insight,
            finnExpression: .calculating
        )
    }
    
    // 加载最近消息
    private func loadRecentMessages() {
        // 从数据库加载历史对话
        let descriptor = FetchDescriptor<Transaction>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        
        do {
            let transactions = try modelContext.fetch(descriptor)
            // 转换为消息格式
            // ...
        } catch {
            print("Failed to load messages: \(error)")
        }
    }
}
```

### 步骤 3：创建 AI Service

创建 `Services/AIService.swift`：

```swift
import Foundation

struct AIService {
    private let apiKey: String
    private let baseURL = "https://api.openai.com/v1"  // 或自建 API
    
    init() {
        // 从环境变量或 Keychain 读取
        self.apiKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"] ?? ""
    }
    
    // 智能解析交易
    func parseTransaction(_ text: String) async throws -> ParsedTransaction {
        let prompt = """
        解析以下记账文本，提取金额、分类和描述：
        "\(text)"
        
        返回 JSON 格式：
        {
            "amount": 25.0,
            "category": "餐饮",
            "description": "午餐"
        }
        """
        
        // 调用 OpenAI API 或自建 NLP API
        let request = AIRequest(prompt: prompt, maxTokens: 100)
        let response = try await sendRequest(request)
        
        // 解析返回的 JSON
        let parsed = try JSONDecoder().decode(ParsedTransaction.self, from: response)
        return parsed
    }
    
    // 生成洞察
    func generateInsight(for transaction: Transaction) async -> String? {
        // 查询历史数据，生成智能建议
        // 例如："本周餐饮已花费 ¥180，接近预算上限"
        
        // 这里可以：
        // 1. 查询本周同类支出
        // 2. 对比预算
        // 3. 调用 AI 生成建议
        
        return "本周餐饮已花费 ¥180，接近预算上限"
    }
    
    private func sendRequest(_ request: AIRequest) async throws -> Data {
        var urlRequest = URLRequest(url: URL(string: "\(baseURL)/chat/completions")!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(request)
        
        let (data, _) = try await URLSession.shared.data(for: urlRequest)
        return data
    }
}

struct ParsedTransaction: Codable {
    let amount: Double
    let category: String
    let description: String
}

struct AIRequest: Codable {
    let prompt: String
    let maxTokens: Int
}
```

### 步骤 4：更新 ContentView

修改 `ContentView.swift` 使用 ViewModel：

```swift
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: TransactionViewModel?
    @State private var inputText = ""
    
    var body: some View {
        ZStack {
            Color.finnBlack.ignoresSafeArea()
            
            VStack(spacing: 0) {
                topBar
                
                if let vm = viewModel {
                    if vm.messages.isEmpty {
                        EmptyStateView { action in
                            inputText = action
                        }
                    } else {
                        ScrollView {
                            VStack(spacing: 16) {
                                ForEach(vm.messages) { message in
                                    MessageBubbleView(message: message)
                                }
                                
                                if vm.isLoading {
                                    loadingBubble
                                }
                            }
                            .padding(.horizontal, .finnPaddingHorizontal)
                        }
                    }
                }
                
                inputBar
            }
        }
        .onAppear {
            viewModel = TransactionViewModel(modelContext: modelContext)
        }
    }
    
    private func sendMessage() {
        guard !inputText.isEmpty else { return }
        let text = inputText
        inputText = ""
        
        Task {
            await viewModel?.sendMessage(text)
        }
    }
}
```

### 步骤 5：配置 SwiftData

修改 `FinnApp.swift`：

```swift
import SwiftUI
import SwiftData

@main
struct FinnApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(for: [
            Transaction.self,
            Category.self,
            Budget.self
        ])
    }
}
```

---

## 🌐 API 选项

### 选项 1：自建后端 API

#### 技术栈
- **后端**：Node.js + Express / Python + FastAPI
- **数据库**：PostgreSQL / MongoDB
- **部署**：AWS / Railway / Vercel

#### API 端点设计

```
POST   /api/transactions          创建交易
GET    /api/transactions          获取交易列表
GET    /api/analytics/summary     获取统计数据
POST   /api/ai/parse              智能解析文本
POST   /api/ai/insight            生成洞察
```

#### 示例实现（Node.js）

```javascript
// server.js
const express = require('express');
const app = express();

app.post('/api/ai/parse', async (req, res) => {
  const { text } = req.body;
  
  // 调用 OpenAI API 解析
  const parsed = await parseTransaction(text);
  
  res.json(parsed);
});

async function parseTransaction(text) {
  // 使用 OpenAI API 或自建 NLP 模型
  const response = await openai.createCompletion({
    model: "gpt-4",
    prompt: `解析记账文本: ${text}`,
    max_tokens: 100
  });
  
  return JSON.parse(response.choices[0].text);
}
```

### 选项 2：使用第三方服务

#### OpenAI API（推荐）
- 智能解析文本
- 生成洞察建议
- 自然语言理解

```swift
// 直接从 iOS 调用
let openAI = OpenAIService(apiKey: "your-key")
let parsed = try await openAI.parseTransaction("午餐 25")
```

#### Apple Intelligence（iOS 18+）
- 本地 LLM，无需联网
- 隐私优先
- 免费

```swift
import FoundationModels

let model = FoundationModel.shared
let parsed = try await model.generate(
    prompt: "解析: 午餐 25",
    schema: TransactionSchema.self
)
```

### 选项 3：纯本地（无 API）

#### 使用 SwiftData + 规则引擎

```swift
struct LocalParser {
    func parse(_ text: String) -> ParsedTransaction? {
        // 简单的规则匹配
        let amount = extractAmount(text)  // 正则提取数字
        let category = classifyCategory(text)  // 关键词分类
        
        return ParsedTransaction(
            amount: amount,
            category: category,
            description: text
        )
    }
    
    private func extractAmount(_ text: String) -> Double {
        // 正则：\d+(\.\d{1,2})?
        let pattern = #"\d+(\.\d{1,2})?"#
        // ...
        return 0.0
    }
    
    private func classifyCategory(_ text: String) -> String {
        let keywords = [
            "餐饮": ["午餐", "晚餐", "早餐", "咖啡", "外卖"],
            "交通": ["打车", "地铁", "公交", "油费"],
            "住房": ["房租", "水电", "物业"],
            // ...
        ]
        
        for (category, words) in keywords {
            if words.contains(where: { text.contains($0) }) {
                return category
            }
        }
        
        return "其他"
    }
}
```

---

## 🔐 安全性

### API Key 管理

#### 方法 1：环境变量
```swift
let apiKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"]
```

#### 方法 2：Keychain
```swift
import Security

struct KeychainService {
    func saveAPIKey(_ key: String) {
        let data = key.data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "OpenAIKey",
            kSecValueData as String: data
        ]
        SecItemAdd(query as CFDictionary, nil)
    }
    
    func loadAPIKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: "OpenAIKey",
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

#### 方法 3：后端代理（推荐）
```
iOS App → 你的后端 → OpenAI API
         (隐藏 API Key)
```

---

## 📊 数据同步

### iCloud 同步（推荐）

```swift
@main
struct FinnApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(for: [Transaction.self], 
                       isUndoEnabled: true,
                       cloudKitContainer: "iCloud.com.yourcompany.Finn")
    }
}
```

SwiftData 自动处理 iCloud 同步！

---

## 🚀 快速开始（推荐方案）

### 阶段 1：本地存储（最简单）
1. 添加 SwiftData Models
2. 使用本地规则解析
3. 数据保存在设备

### 阶段 2：智能解析
1. 集成 Apple Intelligence（iOS 18+）
2. 或调用 OpenAI API
3. 提升解析准确度

### 阶段 3：云同步
1. 启用 iCloud
2. 跨设备同步
3. 备份与恢复

### 阶段 4：高级功能
1. 预算管理
2. 趋势预测
3. 智能建议

---

## 📝 总结

### 当前状态
✅ UI 层完成  
✅ 设计系统完成  
✅ 动画系统完成  
❌ 数据层未实现  
❌ API 未集成

### 推荐实现顺序
1. **SwiftData Models**（1-2天）
2. **本地规则解析**（1天）
3. **ViewModel 重构**（2-3天）
4. **AI 集成**（可选，1-2天）
5. **iCloud 同步**（可选，1天）

### 最小可行产品（MVP）
```swift
SwiftData + 本地规则解析 = 可用的记账 App
```

无需后端，无需 API，数据本地存储即可！

---

*/
