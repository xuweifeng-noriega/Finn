//
//  MINIMAX_TEST_GUIDE.swift
//  Finn
//
//  MiniMax API 快速测试指南（无需后端）
//

/*

# 🧪 在模拟器中快速测试 MiniMax API

---

## 方法 1：直接在 iOS 中调用（推荐用于测试）

无需后端，直接在 App 中调用 MiniMax。

---

## 🚀 快速开始（3步）

### 步骤 1：准备 API 凭证

你需要有：
- ✅ MiniMax API Key
- ✅ MiniMax Group ID

---

### 步骤 2：在 ContentView 中添加测试代码

打开 `ContentView.swift`，在文件顶部添加：

```swift
// 临时测试用（记得删除，不要提交到 Git）
private let MINIMAX_API_KEY = "你的_API_KEY"
private let MINIMAX_GROUP_ID = "你的_GROUP_ID"
```

---

### 步骤 3：创建简单的测试函数

在 `ContentView` 中添加：

```swift
// 测试 MiniMax API
private func testMinimaxAPI(_ text: String) async {
    do {
        let url = URL(string: "https://api.minimax.chat/v1/text/chatcompletion_v2")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(MINIMAX_API_KEY)", forHTTPHeaderField: "Authorization")
        request.setValue(MINIMAX_GROUP_ID, forHTTPHeaderField: "GroupId")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "model": "abab6.5-chat",
            "messages": [
                [
                    "role": "system",
                    "content": "你是精明的狐狸记账助手 Finn，专门帮用户记账。你只返回 JSON 格式的数据，不说其他话。"
                ],
                [
                    "role": "user",
                    "content": """
                    解析以下记账文本，提取关键信息：
                    
                    用户输入："\(text)"
                    
                    请严格按照以下 JSON 格式返回（不要有任何其他文字）：
                    {
                      "amount": 数字,
                      "category": "分类名称",
                      "description": "简短描述",
                      "type": "expense 或 income"
                    }
                    
                    分类只能是：餐饮、交通、住房、娱乐、购物、医疗、教育、工资、其他
                    """
                ]
            ],
            "temperature": 0.1,
            "max_tokens": 200
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        print("📤 发送请求: \(text)")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = response as? HTTPURLResponse {
            print("📊 状态码: \(httpResponse.statusCode)")
        }
        
        if let responseString = String(data: data, encoding: .utf8) {
            print("📥 返回结果: \(responseString)")
        }
        
        // 解析返回的 JSON
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = json["choices"] as? [[String: Any]],
           let firstChoice = choices.first,
           let message = firstChoice["message"] as? [String: Any],
           let content = message["content"] as? String {
            
            print("✅ MiniMax 回复: \(content)")
            
            // 提取 JSON
            if let jsonStart = content.firstIndex(of: "{"),
               let jsonEnd = content.lastIndex(of: "}") {
                let jsonString = String(content[jsonStart...jsonEnd])
                print("📋 解析结果: \(jsonString)")
            }
        }
        
    } catch {
        print("❌ 错误: \(error)")
    }
}
```

---

### 步骤 4：测试

在 `ContentView` 的某个按钮或 `onAppear` 中调用：

```swift
.onAppear {
    // 测试 MiniMax API
    Task {
        await testMinimaxAPI("午餐 25")
        await testMinimaxAPI("打车花了 38")
        await testMinimaxAPI("发工资 8500")
    }
}
```

---

## 📋 完整测试代码

把这个添加到 `ContentView.swift`：

```swift
// MARK: - MiniMax 测试（临时）

private let MINIMAX_API_KEY = "你的_API_KEY"  // ⚠️ 替换这里
private let MINIMAX_GROUP_ID = "你的_GROUP_ID"  // ⚠️ 替换这里

private func testMinimaxAPI(_ text: String) async {
    do {
        let url = URL(string: "https://api.minimax.chat/v1/text/chatcompletion_v2")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(MINIMAX_API_KEY)", forHTTPHeaderField: "Authorization")
        request.setValue(MINIMAX_GROUP_ID, forHTTPHeaderField: "GroupId")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "model": "abab6.5-chat",
            "messages": [
                [
                    "role": "system",
                    "content": "你是精明的狐狸记账助手 Finn。你只返回 JSON 格式的数据。"
                ],
                [
                    "role": "user",
                    "content": """
                    解析以下记账文本："\(text)"
                    
                    返回 JSON 格式：
                    {
                      "amount": 数字,
                      "category": "分类",
                      "description": "描述",
                      "type": "expense"
                    }
                    
                    分类：餐饮、交通、住房、娱乐、购物、医疗、教育、工资、其他
                    """
                ]
            ],
            "temperature": 0.1,
            "max_tokens": 200
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        print("\n📤 测试: \(text)")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = response as? HTTPURLResponse {
            print("状态码: \(httpResponse.statusCode)")
            
            if httpResponse.statusCode == 200 {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let choices = json["choices"] as? [[String: Any]],
                   let firstChoice = choices.first,
                   let message = firstChoice["message"] as? [String: Any],
                   let content = message["content"] as? String {
                    
                    print("✅ 返回: \(content)")
                }
            } else {
                if let errorString = String(data: data, encoding: .utf8) {
                    print("❌ 错误: \(errorString)")
                }
            }
        }
        
    } catch {
        print("❌ 异常: \(error)")
    }
}
```

然后在 `body` 的 `ZStack` 中添加：

```swift
.onAppear {
    Task {
        // 测试 1
        await testMinimaxAPI("午餐 25")
        
        // 等待 1 秒
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        // 测试 2
        await testMinimaxAPI("打车 38")
    }
}
```

---

## 🎯 运行测试

### 1. 替换 API 凭证

在代码中替换：
```swift
private let MINIMAX_API_KEY = "eyJhbGc..."  // 你的真实 API Key
private let MINIMAX_GROUP_ID = "1234567890"  // 你的真实 Group ID
```

### 2. 运行模拟器

按 **⌘ + R** 运行 App

### 3. 查看控制台输出

在 Xcode 底部的控制台（Console）中查看输出：

```
📤 测试: 午餐 25
状态码: 200
✅ 返回: {"amount": 25.0, "category": "餐饮", "description": "午餐", "type": "expense"}

📤 测试: 打车 38
状态码: 200
✅ 返回: {"amount": 38.0, "category": "交通", "description": "打车", "type": "expense"}
```

---

## ✅ 预期结果

### 成功的输出
```
📤 测试: 午餐 25
状态码: 200
✅ 返回: {
  "amount": 25.0,
  "category": "餐饮",
  "description": "午餐",
  "type": "expense"
}
```

### 失败的输出（需要检查）

#### 情况 1：API Key 错误
```
状态码: 401
❌ 错误: Unauthorized
```
→ 检查 API Key 是否正确

#### 情况 2：Group ID 错误
```
状态码: 403
❌ 错误: Invalid GroupId
```
→ 检查 Group ID 是否正确

#### 情况 3：网络错误
```
❌ 异常: The Internet connection appears to be offline
```
→ 检查模拟器网络连接

---

## 🔧 调试技巧

### 查看完整请求

添加这行来查看发送的内容：

```swift
if let bodyString = String(data: request.httpBody!, encoding: .utf8) {
    print("📦 请求体: \(bodyString)")
}
```

### 查看完整响应

```swift
if let responseString = String(data: data, encoding: .utf8) {
    print("📥 完整响应: \(responseString)")
}
```

### 检查 API 余额

如果一直失败，可能是账户余额不足。访问 MiniMax 控制台检查。

---

## ⚠️ 注意事项

### 1. API Key 安全

测试完成后：
- ❌ 不要提交包含 API Key 的代码到 Git
- ✅ 删除测试代码
- ✅ 使用后端代理（生产环境）

### 2. 请求限制

MiniMax 可能有请求频率限制，测试时：
- 不要频繁调用
- 添加延迟：`try? await Task.sleep(nanoseconds: 1_000_000_000)`

---

## 📊 测试检查清单

- [ ] 获取 MiniMax API Key
- [ ] 获取 MiniMax Group ID
- [ ] 替换代码中的 API 凭证
- [ ] 运行模拟器（⌘ + R）
- [ ] 查看控制台输出
- [ ] 测试成功返回 JSON
- [ ] 测试不同类型的输入
- [ ] 删除测试代码

---

## 🎉 测试成功后

如果看到类似这样的输出，说明 MiniMax API 工作正常：

```
✅ 返回: {"amount": 25.0, "category": "餐饮", ...}
```

接下来你可以：

1. **集成到 ContentView** - 替换 `sendMessage()` 中的模拟代码
2. **使用 MinimaxService** - 用我们创建的服务类
3. **添加错误处理** - 处理网络错误、API 错误等
4. **部署后端**（可选）- 用于保护 API Key

---

*/
