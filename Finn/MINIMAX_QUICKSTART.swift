//
//  MINIMAX_QUICKSTART.swift
//  Finn
//
//  MiniMax API 快速开始指南
//

/*

# 🚀 MiniMax API 快速开始

---

## 📋 准备工作

### 1. 获取 MiniMax API 凭证

访问 **https://api.minimax.chat** 注册账号并获取：

- ✅ **API Key** - 形如 `eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9...`
- ✅ **Group ID** - 形如 `1234567890`

---

## 🔧 配置步骤

### 方法 1：在 App 中配置（推荐）

1. 运行 Finn App（⌘ + R）
2. 点击底部 **"设置"** 标签
3. 点击 **"MiniMax API"**
4. 输入你的 API Key 和 Group ID
5. 点击 **"保存配置"**
6. 点击 **"测试连接"** 验证

### 方法 2：在代码中配置（开发阶段）

```swift
// 在 ContentView 的 init 中
init() {
    // 直接传入凭证
    self.minimax = MinimaxService(
        apiKey: "your-api-key-here",
        groupId: "your-group-id-here"
    )
}
```

### 方法 3：使用环境变量（CI/CD）

```swift
// Xcode Scheme → Edit Scheme → Run → Arguments → Environment Variables
MINIMAX_API_KEY = your-api-key
MINIMAX_GROUP_ID = your-group-id

// 代码中读取
let apiKey = ProcessInfo.processInfo.environment["MINIMAX_API_KEY"] ?? ""
let groupId = ProcessInfo.processInfo.environment["MINIMAX_GROUP_ID"] ?? ""
```

---

## ✅ 已创建的文件

### 1. MinimaxService.swift
**功能**：MiniMax API 调用逻辑

**核心方法**：
```swift
// 解析记账文本
func parseTransaction(_ text: String) async throws -> ParsedTransaction

// 生成洞察
func generateInsight(...) async throws -> String
```

### 2. APIConfiguration.swift
**功能**：API 凭证管理 + 配置 UI

**核心功能**：
- Keychain 安全存储
- 配置页 UI
- 连接测试

### 3. 更新的文件
- **SettingsView.swift** - 添加 "MiniMax API" 入口

---

## 🔌 集成到 ContentView

### 更新步骤：

#### 1. 在 ContentView 添加 MiniMax Service

```swift
struct ContentView: View {
    // ... 现有代码 ...
    
    // 添加 MiniMax Service
    private var minimax: MinimaxService {
        MinimaxService(
            apiKey: APIConfiguration.shared.minimaxAPIKey ?? "",
            groupId: APIConfiguration.shared.minimaxGroupID ?? ""
        )
    }
    
    // ... 其他代码 ...
}
```

#### 2. 修改 sendMessage() 函数

```swift
private func sendMessage() {
    guard !inputText.isEmpty else { return }
    
    let userInput = inputText
    
    // 添加用户消息（不变）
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
    
    // ✅ 调用 MiniMax API（新增）
    Task {
        do {
            // 1. 解析文本
            let parsed = try await minimax.parseTransaction(userInput)
            
            // 2. 生成洞察
            let insight = try await minimax.generateInsight(
                transaction: parsed,
                weeklyTotal: calculateWeeklyTotal(category: parsed.category),
                monthlyTotal: calculateMonthlyTotal(),
                budget: nil  // TODO: 从用户设置读取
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
                    
                    // 更新今日金额
                    if parsed.type == .expense {
                        todayAmount += parsed.amount
                    }
                }
            }
            
        } catch {
            // 错误处理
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

// 辅助函数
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

private func calculateWeeklyTotal(category: String) -> Double {
    // TODO: 从数据库查询本周该分类的总支出
    return 180.0
}

private func calculateMonthlyTotal() -> Double {
    // TODO: 从数据库查询本月总支出
    return 3240.0
}
```

---

## 🧪 测试

### 1. 基础测试

在 Xcode 中运行：

```swift
Task {
    let minimax = MinimaxService(
        apiKey: "your-api-key",
        groupId: "your-group-id"
    )
    
    // 测试 1：简单文本
    let result1 = try await minimax.parseTransaction("午餐 25")
    print("✅ 测试 1: \(result1)")
    // 期望输出: amount: 25.0, category: "餐饮"
    
    // 测试 2：复杂文本
    let result2 = try await minimax.parseTransaction("今天打车花了38块钱")
    print("✅ 测试 2: \(result2)")
    // 期望输出: amount: 38.0, category: "交通"
    
    // 测试 3：收入
    let result3 = try await minimax.parseTransaction("发工资 8500")
    print("✅ 测试 3: \(result3)")
    // 期望输出: amount: 8500.0, category: "工资", type: income
}
```

### 2. 在 App 中测试

1. 运行 App（⌘ + R）
2. 在记账页输入测试文本：
   - `午餐 25`
   - `打车 38`
   - `买咖啡 30`
   - `发工资 8500`
3. 查看 Finn 是否正确解析

### 3. 错误处理测试

```swift
// 测试无效凭证
let invalidMinimax = MinimaxService(apiKey: "invalid", groupId: "invalid")

do {
    let _ = try await invalidMinimax.parseTransaction("test")
} catch {
    print("✅ 错误处理正常: \(error)")
}
```

---

## 🎯 预期效果

### 输入 → 输出示例

| 用户输入 | 解析结果 |
|----------|----------|
| "午餐 25" | 金额: 25, 分类: 餐饮, 描述: 午餐 |
| "打车花了 38 块" | 金额: 38, 分类: 交通, 描述: 打车 |
| "买了一杯咖啡 30" | 金额: 30, 分类: 餐饮, 描述: 咖啡 |
| "房租 2000" | 金额: 2000, 分类: 住房, 描述: 房租 |
| "发工资 8500" | 金额: 8500, 分类: 工资, 类型: 收入 |

### Finn 的回复

```
用户: 午餐 25

Finn: 已记录。午餐 25 元，分类为餐饮。
      [-¥25.00] [🍜 餐饮] [日常]
      💡 本周餐饮已花费 ¥180，接近预算上限
```

---

## ⚠️ 常见问题

### Q1: API 调用失败怎么办？

**A:** 检查以下几点：
1. API Key 和 Group ID 是否正确
2. 网络连接是否正常
3. MiniMax 账户是否有余额
4. 查看错误信息：`print(error.localizedDescription)`

### Q2: 解析结果不准确？

**A:** 可以优化 Prompt：

```swift
// 在 MinimaxService.swift 的 parseTransaction 方法中
// 调整 prompt，添加更多示例
let prompt = """
你是 Finn，一只精明的狐狸记账助手。

示例 1:
输入: "午餐 25"
输出: {"amount": 25.0, "category": "餐饮", "description": "午餐", "type": "expense"}

示例 2:
输入: "打车花了38"
输出: {"amount": 38.0, "category": "交通", "description": "打车", "type": "expense"}

现在解析："\(text)"
"""
```

### Q3: 如何降低 API 费用？

**A:** 可以添加缓存：

```swift
class MinimaxCache {
    static let shared = MinimaxCache()
    private var cache: [String: ParsedTransaction] = [:]
    
    func get(_ text: String) -> ParsedTransaction? {
        return cache[text.lowercased()]
    }
    
    func set(_ text: String, result: ParsedTransaction) {
        cache[text.lowercased()] = result
        
        // 限制缓存大小
        if cache.count > 100 {
            cache.removeAll()
        }
    }
}

// 在 parseTransaction 中使用
if let cached = MinimaxCache.shared.get(text) {
    return cached
}

let result = try await /* API 调用 */
MinimaxCache.shared.set(text, result: result)
return result
```

---

## 📊 API 费用估算

MiniMax API 按 Token 计费：

- **解析一次**：约 100-200 Tokens
- **生成洞察**：约 50-100 Tokens
- **每次记账**：约 200-300 Tokens

**估算**：
- 每天记账 20 次 ≈ 6000 Tokens
- 每月 ≈ 180,000 Tokens
- 费用：约 ¥1-5（取决于套餐）

---

## 🚀 下一步

### 1. 添加数据持久化

使用 SwiftData 保存交易记录：

```swift
@Model
class Transaction {
    var amount: Double
    var category: String
    var timestamp: Date
    // ...
}
```

### 2. 添加统计功能

从数据库查询真实的周/月数据：

```swift
func calculateWeeklyTotal(category: String) -> Double {
    let descriptor = FetchDescriptor<Transaction>(
        predicate: #Predicate { transaction in
            transaction.category == category &&
            transaction.timestamp > Calendar.current.startOfWeek
        }
    )
    
    let transactions = try? modelContext.fetch(descriptor)
    return transactions?.reduce(0) { $0 + $1.amount } ?? 0
}
```

### 3. 添加预算管理

让用户设置每个分类的预算，Finn 自动提醒。

---

## ✅ 检查清单

- [ ] 获取 MiniMax API Key 和 Group ID
- [ ] 在 App 中配置 API
- [ ] 测试连接是否成功
- [ ] 更新 ContentView 的 sendMessage()
- [ ] 测试解析功能
- [ ] 测试洞察生成
- [ ] 添加错误处理
- [ ] 优化 Prompt（如果需要）
- [ ] 添加缓存（可选）

---

现在你可以：

1. **获取 MiniMax API 凭证** → https://api.minimax.chat
2. **在 Finn App 中配置** → 设置 → MiniMax API
3. **开始智能记账**！🎉

*/
