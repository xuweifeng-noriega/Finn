# 连接真实 AI API 进行测试

## 原则

- **API Key 不要放在 App 里**，只放在后端。
- App 只请求你自己的后端，后端再调用 OpenAI / Anthropic 等。

## 1. 在 App 里配置后端地址

在项目根目录（`finn-app/`）创建 `.env`：

```bash
EXPO_PUBLIC_FINN_API_URL=https://你的后端域名
```

例如本地开发：

```bash
EXPO_PUBLIC_FINN_API_URL=http://localhost:3000
```

保存后**重启 Expo**（`npx expo start`），环境变量才会生效。

未设置或为空时，`lib/api.ts` 会自动使用 mock 数据。

---

## 2. 后端需要提供的接口

- **方法**: `POST`
- **路径**: 任意，但 App 里默认请求的是 `{FINN_API_BASE}/ask`，所以你的后端可以是：
  - `https://xxx.com/ask`，或
  - 把 `EXPO_PUBLIC_FINN_API_URL` 设为 `https://xxx.com/api`，则 App 会请求 `https://xxx.com/api/ask`
- **请求体**:
  ```json
  { "text": "用户输入的一句话，例如：买了杯咖啡" }
  ```
- **响应**: JSON，且字段与下面一致（和 `lib/types.ts` 里的一致）：

  ```ts
  {
    "amount": 38,           // 数字或 null（未明确说出金额时必须 null，禁止猜测）
    "currency": "CNY",
    "category": "咖啡饮料", // 餐饮|咖啡饮料|购物|交通|娱乐|订阅|健康|房租|其他 等
    "emotion": "还好",
    "feedback": "又一杯。……多少钱？",
    "mood": "normal",       // normal|judging|calculating|impressed|shocked
    "insight": null         // 可选一句洞察，如 "这笔占本月支出 15%"
  }
  ```

---

## 3. 后端实现思路（示例）

用 Node 写一个接口，例如：

1. 收到 `POST /ask`，body 里取 `text`。
2. 用 OpenAI 或 Anthropic 的 API，写一个 **system prompt**，要求模型根据用户这一句话：
   - 推断金额（没有就 null）、币种、分类、情绪、一句 Finn 风格回复、mood、以及可选的 insight。
3. 让模型返回 **JSON**（可用 structured output / JSON mode），然后解析成上面的结构，直接 `res.json(...)` 返回。

**示例 system prompt 片段**（需按你实际字段再细调）：

```
你是 Finn，一只精明的狐狸，帮用户记流水。用户会发一句话描述刚花的钱。
你必须只回复一个 JSON，不要其他文字，格式如下：
{"amount": 数字或null, "currency": "CNY", "category": "餐饮|咖啡饮料|购物|交通|娱乐|订阅|健康|房租|其他", "emotion": "一句话", "feedback": "一句 Finn 风格回复", "mood": "normal|judging|calculating|impressed|shocked", "insight": "可选一句洞察或null"}
用户未明确说出金额时 amount 必须 null，feedback 问「……多少钱？」禁止猜测。
```

把 API Key 放在后端环境变量里，不要传到前端。

---

## 4. 本地用真机测后端

- 手机和电脑要在同一 WiFi。
- 后端若跑在电脑上，不要写 `localhost`，要写电脑的局域网 IP，例如：
  ```bash
  EXPO_PUBLIC_FINN_API_URL=http://192.168.1.100:3000
  ```
- 若用 Vercel / 云函数部署，则直接填 `https://你的域名` 即可。

---

## 5. 小结

| 步骤 | 说明 |
|------|------|
| 1 | 后端实现 `POST /ask`，请求体 `{ text }`，响应为上面的 JSON |
| 2 | 在 `finn-app/.env` 里设置 `EXPO_PUBLIC_FINN_API_URL=你的后端地址` |
| 3 | 重启 Expo，在 App 里输入内容即可走真实 AI |

不配置或留空 `EXPO_PUBLIC_FINN_API_URL` 时，会继续使用 mock，方便无后端时开发 UI。
