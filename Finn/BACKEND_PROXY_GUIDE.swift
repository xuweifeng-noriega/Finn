//
//  BACKEND_PROXY_GUIDE.swift
//  Finn
//
//  后端代理方案 - 让所有用户使用你的 MiniMax API
//

/*

# 🔐 后端代理方案 - 统一 API Key 管理

---

## 🎯 目标

让所有 Finn 用户使用**你的 MiniMax API**，无需用户自己配置。

---

## 架构设计

```
┌─────────────┐         ┌─────────────┐         ┌─────────────┐
│             │  HTTPS  │             │  HTTPS  │             │
│  Finn App   │ ─────→  │  你的后端    │ ─────→  │  MiniMax    │
│  (iOS)      │         │  (隐藏Key)  │         │    API      │
│             │ ←───── │             │ ←───── │             │
└─────────────┘         └─────────────┘         └─────────────┘
    所有用户              你的服务器            你的 API Key
```

### 优点
- ✅ 用户无需配置，开箱即用
- ✅ API Key 安全（不暴露给客户端）
- ✅ 可以统一控制和监控
- ✅ 可以添加限流、统计等功能

### 缺点
- ❌ 需要运行后端服务器
- ❌ 需要承担 API 费用
- ❌ 需要处理流量和成本

---

## 方案 1：轻量后端（推荐）

### 技术栈
- **平台**：Vercel / Railway / AWS Lambda（无服务器）
- **语言**：Node.js（最简单）
- **成本**：免费额度足够小型 App

### 实现步骤

#### 1. 创建后端 API（Node.js + Express）

```javascript
// server.js
const express = require('express');
const axios = require('axios');
const rateLimit = require('express-rate-limit');

const app = express();
app.use(express.json());

// 环境变量存储 API Key（不要硬编码）
const MINIMAX_API_KEY = process.env.MINIMAX_API_KEY;
const MINIMAX_GROUP_ID = process.env.MINIMAX_GROUP_ID;

// 限流：每个用户每分钟最多 10 次请求
const limiter = rateLimit({
    windowMs: 60 * 1000,
    max: 10,
    message: { error: '请求过于频繁，请稍后再试' }
});

// 解析记账文本
app.post('/api/parse', limiter, async (req, res) => {
    try {
        const { text, userId } = req.body;  // userId 用于统计和限流
        
        if (!text) {
            return res.status(400).json({ error: '缺少 text 参数' });
        }
        
        // 调用 MiniMax API
        const response = await axios.post(
            'https://api.minimax.chat/v1/text/chatcompletion_v2',
            {
                model: 'abab6.5-chat',
                messages: [
                    {
                        role: 'system',
                        content: '你是精明的狐狸记账助手 Finn，专门帮用户记账。你只返回 JSON 格式的数据。'
                    },
                    {
                        role: 'user',
                        content: `解析以下记账文本，提取关键信息：
                        
                        用户输入："${text}"
                        
                        请严格按照以下 JSON 格式返回：
                        {
                          "amount": 数字,
                          "category": "分类名称",
                          "description": "简短描述",
                          "type": "expense 或 income"
                        }
                        
                        分类只能是：餐饮、交通、住房、娱乐、购物、医疗、教育、工资、其他`
                    }
                ],
                temperature: 0.1,
                max_tokens: 200
            },
            {
                headers: {
                    'Authorization': `Bearer ${MINIMAX_API_KEY}`,
                    'GroupId': MINIMAX_GROUP_ID,
                    'Content-Type': 'application/json'
                }
            }
        );
        
        // 提取返回的 JSON
        const content = response.data.choices[0].message.content;
        const jsonMatch = content.match(/\{[\s\S]*\}/);
        const parsed = JSON.parse(jsonMatch[0]);
        
        // 记录日志（可选）
        console.log(`[${userId}] 解析: ${text} → ${JSON.stringify(parsed)}`);
        
        res.json(parsed);
        
    } catch (error) {
        console.error('解析失败:', error.message);
        res.status(500).json({ error: '解析失败，请重试' });
    }
});

// 生成洞察
app.post('/api/insight', limiter, async (req, res) => {
    try {
        const { transaction, weeklyTotal, monthlyTotal, budget } = req.body;
        
        const budgetText = budget ? `预算 ¥${budget}` : '未设置预算';
        
        const response = await axios.post(
            'https://api.minimax.chat/v1/text/chatcompletion_v2',
            {
                model: 'abab6.5-chat',
                messages: [
                    {
                        role: 'system',
                        content: '你是精明的狐狸 Finn，用简短专业的话给出理财建议。'
                    },
                    {
                        role: 'user',
                        content: `用户刚记了一笔账：
                        - 金额：¥${transaction.amount}
                        - 分类：${transaction.category}
                        - 描述：${transaction.description}
                        
                        统计数据：
                        - 本周 ${transaction.category} 支出：¥${weeklyTotal}
                        - 本月总支出：¥${monthlyTotal}
                        - ${budgetText}
                        
                        请给出一句简短的洞察或建议（不超过 30 字）。`
                    }
                ],
                temperature: 0.7,
                max_tokens: 100
            },
            {
                headers: {
                    'Authorization': `Bearer ${MINIMAX_API_KEY}`,
                    'GroupId': MINIMAX_GROUP_ID,
                    'Content-Type': 'application/json'
                }
            }
        );
        
        const insight = response.data.choices[0].message.content;
        res.json({ insight });
        
    } catch (error) {
        console.error('生成洞察失败:', error.message);
        res.status(500).json({ error: '生成洞察失败' });
    }
});

// 健康检查
app.get('/health', (req, res) => {
    res.json({ status: 'ok' });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
    console.log(`Finn API Server running on port ${PORT}`);
});
```

#### 2. 部署到 Vercel（免费）

```bash
# 1. 安装 Vercel CLI
npm install -g vercel

# 2. 登录
vercel login

# 3. 部署
vercel

# 4. 设置环境变量
vercel env add MINIMAX_API_KEY
vercel env add MINIMAX_GROUP_ID

# 5. 重新部署
vercel --prod
```

你会得到一个 URL：`https://finn-api.vercel.app`

#### 3. 更新 iOS App

创建 `BackendService.swift`：

```swift
import Foundation

class BackendService {
    // 你的后端 URL
    private let baseURL = "https://finn-api.vercel.app"
    
    // 单例
    static let shared = BackendService()
    
    private init() {}
    
    // 解析记账文本
    func parseTransaction(_ text: String, userId: String) async throws -> ParsedTransaction {
        let url = URL(string: "\(baseURL)/api/parse")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "text": text,
            "userId": userId  // 用户标识（可以用设备 ID）
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw BackendError.apiError(statusCode: httpResponse.statusCode)
        }
        
        let parsed = try JSONDecoder().decode(ParsedTransaction.self, from: data)
        return parsed
    }
    
    // 生成洞察
    func generateInsight(
        transaction: ParsedTransaction,
        weeklyTotal: Double,
        monthlyTotal: Double,
        budget: Double?,
        userId: String
    ) async throws -> String {
        let url = URL(string: "\(baseURL)/api/insight")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "transaction": [
                "amount": transaction.amount,
                "category": transaction.category,
                "description": transaction.description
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
            throw BackendError.apiError(statusCode: (response as? HTTPURLResponse)?.statusCode ?? 0)
        }
        
        let result = try JSONDecoder().decode(InsightResponse.self, from: data)
        return result.insight
    }
    
    // 获取用户 ID（设备唯一标识）
    static func getUserId() -> String {
        if let savedId = UserDefaults.standard.string(forKey: "FinnUserId") {
            return savedId
        }
        
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: "FinnUserId")
        return newId
    }
}

enum BackendError: LocalizedError {
    case invalidResponse
    case apiError(statusCode: Int)
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "服务器响应无效"
        case .apiError(let code):
            return "请求失败 (\(code))"
        }
    }
}

struct InsightResponse: Codable {
    let insight: String
}
```

#### 4. 在 ContentView 中使用

```swift
private func sendMessage() {
    guard !inputText.isEmpty else { return }
    
    let userInput = inputText
    let userId = BackendService.getUserId()
    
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
    
    // ✅ 调用你的后端（不是直接调用 MiniMax）
    Task {
        do {
            // 1. 解析文本
            let parsed = try await BackendService.shared.parseTransaction(
                userInput,
                userId: userId
            )
            
            // 2. 生成洞察
            let insight = try await BackendService.shared.generateInsight(
                transaction: parsed,
                weeklyTotal: 180.0,
                monthlyTotal: 3240.0,
                budget: nil,
                userId: userId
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
            
        } catch {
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
```

---

## 方案 2：Serverless（AWS Lambda）

### 优点
- 按使用量付费
- 自动扩展
- 更低的固定成本

### 实现（Python）

```python
# lambda_function.py
import json
import os
import requests

MINIMAX_API_KEY = os.environ['MINIMAX_API_KEY']
MINIMAX_GROUP_ID = os.environ['MINIMAX_GROUP_ID']

def lambda_handler(event, context):
    body = json.loads(event['body'])
    text = body.get('text')
    
    if not text:
        return {
            'statusCode': 400,
            'body': json.dumps({'error': '缺少 text 参数'})
        }
    
    # 调用 MiniMax
    response = requests.post(
        'https://api.minimax.chat/v1/text/chatcompletion_v2',
        headers={
            'Authorization': f'Bearer {MINIMAX_API_KEY}',
            'GroupId': MINIMAX_GROUP_ID,
            'Content-Type': 'application/json'
        },
        json={
            'model': 'abab6.5-chat',
            'messages': [
                {'role': 'system', 'content': 'Finn 系统提示...'},
                {'role': 'user', 'content': f'解析: {text}'}
            ],
            'temperature': 0.1,
            'max_tokens': 200
        }
    )
    
    content = response.json()['choices'][0]['message']['content']
    
    return {
        'statusCode': 200,
        'body': content
    }
```

---

## 💰 成本控制

### 1. 限流策略

```javascript
// 每个用户每天最多 100 次请求
const dailyLimiter = rateLimit({
    windowMs: 24 * 60 * 60 * 1000,
    max: 100,
    keyGenerator: (req) => req.body.userId
});
```

### 2. 缓存常见查询

```javascript
const cache = new Map();

app.post('/api/parse', async (req, res) => {
    const cacheKey = req.body.text.toLowerCase();
    
    // 检查缓存
    if (cache.has(cacheKey)) {
        return res.json(cache.get(cacheKey));
    }
    
    // 调用 API
    const result = await callMiniMax(req.body.text);
    
    // 缓存结果
    cache.set(cacheKey, result);
    
    res.json(result);
});
```

### 3. 监控和统计

```javascript
// 记录每次调用
const stats = {
    totalRequests: 0,
    totalTokens: 0,
    users: new Set()
};

app.post('/api/parse', async (req, res) => {
    stats.totalRequests++;
    stats.users.add(req.body.userId);
    
    // ... 处理请求 ...
    
    stats.totalTokens += tokensUsed;
});

// 查看统计
app.get('/admin/stats', (req, res) => {
    res.json({
        totalRequests: stats.totalRequests,
        totalUsers: stats.users.size,
        totalTokens: stats.totalTokens,
        estimatedCost: stats.totalTokens * 0.00001  // 假设每 Token ¥0.00001
    });
});
```

---

## 🔐 安全措施

### 1. API Key 保护
- ✅ 存储在环境变量（不要提交到 Git）
- ✅ 使用 Vercel/AWS Secret Manager

### 2. 请求验证
```javascript
// 简单的签名验证
const crypto = require('crypto');

function verifyRequest(req) {
    const signature = req.headers['x-finn-signature'];
    const timestamp = req.headers['x-finn-timestamp'];
    
    // 检查时间戳（防止重放攻击）
    if (Date.now() - timestamp > 60000) {
        return false;
    }
    
    // 验证签名
    const secret = process.env.APP_SECRET;
    const expectedSignature = crypto
        .createHmac('sha256', secret)
        .update(timestamp + JSON.stringify(req.body))
        .digest('hex');
    
    return signature === expectedSignature;
}
```

### 3. HTTPS 强制
```javascript
app.use((req, res, next) => {
    if (req.headers['x-forwarded-proto'] !== 'https') {
        return res.status(403).send('HTTPS required');
    }
    next();
});
```

---

## 📊 成本估算

### MiniMax API 费用
- 每次解析：约 200 Tokens
- 每次洞察：约 100 Tokens
- 合计：约 300 Tokens/次

### 假设场景
- 1000 个用户
- 每人每天记账 5 次
- 每月 = 1000 × 5 × 30 = 150,000 次
- Token = 150,000 × 300 = 45,000,000 Tokens

### 费用（假设每百万 Tokens ¥2）
- 45M Tokens × ¥2/M = **¥90/月**

### Vercel 费用
- 免费版：100GB 带宽/月（足够）
- Pro 版：¥20/月（如果需要）

**总成本**：约 ¥90-110/月（1000 用户）

---

## ✅ 推荐方案

### 初期（< 100 用户）
```
Vercel 免费版 + MiniMax API
成本：约 ¥10/月
```

### 中期（100-1000 用户）
```
Vercel Pro + MiniMax API + 缓存
成本：约 ¥50-100/月
```

### 后期（> 1000 用户）
```
AWS/自建服务器 + MiniMax API + 限流 + 缓存
成本：约 ¥200-500/月
```

---

## 🚀 快速开始

1. **创建后端**（见上面的 server.js）
2. **部署到 Vercel**（免费）
3. **更新 iOS App**（使用 BackendService）
4. **测试**（确保可用）
5. **发布**（所有用户无需配置）

---

*/
