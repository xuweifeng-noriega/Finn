# 方案二：后端 + 管理端 — 实施计划

目标：在服务器集中存储用户注册信息，并记录使用频率等数据，供你通过管理端查看。

---

## 一、整体架构

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   Finn iOS App  │────▶│   Finn 后端      │────▶│   数据库         │
│   注册/登录/记账  │     │   用户 API       │     │   users         │
│   上报使用数据   │     │   使用统计 API    │     │   user_stats    │
└─────────────────┘     └────────┬────────┘     └─────────────────┘
                                  │
                                  ▼
                         ┌─────────────────┐
                         │   管理端         │
                         │   查看用户列表    │
                         │   查看使用频率    │
                         └─────────────────┘
```

---

## 二、分阶段实施（建议顺序）

### 阶段 1：后端用户与认证（先做）

**目标**：用户注册/登录走后端，数据存数据库，你有一份「用户名单」。

| 步骤 | 内容 |
|------|------|
| 1.1 | **选数据库**：开发/小规模用 **SQLite**（`better-sqlite3`）即可；要上云可后续换成 **PostgreSQL**。 |
| 1.2 | **建用户表**：`users`（id, email, password_hash, created_at）。密码必须哈希存储（如 bcrypt），不要明文。 |
| 1.3 | **后端 API**：`POST /auth/register`、`POST /auth/login`。登录成功返回 token（如 JWT）或 session，供后续请求鉴权。 |
| 1.4 | **iOS 改造**：注册/登录时请求后端 API，成功后再写入本地（或仅用 token，看你要不要离线）。 |

**交付**：能在数据库里看到所有注册过的邮箱和注册时间。

**iOS 已就绪**：Finn 已实现调用后端注册/登录（`AuthService.swift` + `AppData` 异步 register/login）。后端需提供：
- `POST /auth/register` Body: `{ "email": "用户邮箱", "password": "密码" }`，成功返回 `{ "token": "JWT", "user": { "id": 1, "email": "..." } }`
- `POST /auth/login` 同上。App 将 token 存本地，登出时清除。修改后端地址：在 `AuthService.swift` 中修改 `backendBaseURL`（默认 `http://localhost:3000`）。

---

### 阶段 2：使用数据上报与存储

**目标**：记录「谁、什么时候、用了多少」，便于算使用频率。

| 步骤 | 内容 |
|------|------|
| 2.1 | **建使用表**（二选一或组合）： |
|      | **方案 A（推荐）**：`user_stats` 表，按用户、按日聚合。字段示例：`user_id, date, message_count, transaction_count, last_active_at`。App 每次发消息/记账后调用一次「上报」接口，后端对该用户当天计数 +1、更新 last_active_at。 |
|      | **方案 B**：`usage_events` 表，每条一条记录（user_id, event_type: 'message'|'transaction', created_at）。灵活但数据量大，查询时再聚合。 |
| 2.2 | **后端 API**：`POST /usage` 或 `POST /users/me/activity`，Body：`{ "event": "message" }` 或 `{ "event": "transaction" }`。需带登录 token，后端根据 token 识别 user_id。 |
| 2.3 | **iOS 改造**：在「发送消息」「记一笔账」成功后，顺带调一次上报接口（可节流：例如同一用户每分钟最多报 1 次）。 |

**交付**：数据库里有每个用户按天的消息数、记账数、最后活跃时间。

---

### 阶段 3：管理端 API（供你查看）

**目标**：你能通过 HTTP 接口查用户列表和每个用户的使用情况。

| 步骤 | 内容 |
|------|------|
| 3.1 | **鉴权**：管理端接口必须受保护。简单做法：请求头带固定 `Authorization: Bearer <ADMIN_SECRET>`，后端校验通过才返回数据。ADMIN_SECRET 放在 `.env`，不提交到仓库。 |
| 3.2 | **接口建议**： |
|      | `GET /admin/users` — 分页列出用户：email、注册时间、最近活跃、总消息数、总记账数（可从 user_stats 聚合）。 |
|      | `GET /admin/users/:id` — 单个用户详情：注册信息 + 按日/按周的使用统计。 |
| 3.3 | **实现**：在后端新增 `routes/admin.js` 或直接在 `index.js` 里挂 `app.get('/admin/users', adminAuth, ...)`，在 handler 里查数据库返回 JSON。 |

**交付**：用 Postman / curl 带 ADMIN_SECRET 调接口，能拿到用户列表和每个用户的使用频率（如每日消息数、记账数）。

---

### 阶段 4：管理后台页面（可选）

**目标**：在浏览器里点开一个简单页面就能看用户与使用频率。

| 步骤 | 内容 |
|------|------|
| 4.1 | **方式一**：用现成模板（如 React + Ant Design / Vue + Element）写一个单页，调用上面的 `/admin/users` 和 `/admin/users/:id`，表格展示用户列表，点击某行看详情（使用频率折线或表格）。 |
| 4.2 | **方式二**：后端直接提供简陋的 HTML 页面（服务端渲染），列出用户表格；不追求美观时可先这样。 |
| 4.3 | **鉴权**：页面首次打开时要求输入「管理密码」或带 ADMIN_SECRET 的 token，后续请求都带上，避免裸奔。 |

**交付**：打开一个 URL 就能看到「注册用户列表 + 使用频率」的汇总视图。

---

## 三、技术选型建议（可直接照做）

- **数据库**：先用 **SQLite** + **better-sqlite3**（Node 里同步、无额外服务），表结构用 SQL 文件管理（如 `migrations/002_users_and_stats.sql`）。
- **密码**：**bcrypt** 哈希存储，注册时 `bcrypt.hash(password, 10)`，登录时 `bcrypt.compare(password, user.password_hash)`。
- **登录态**：**JWT**（如 `jsonwebtoken`），登录成功后签发 `{ userId, email }`，过期时间 7 天；客户端之后请求在 Header 带 `Authorization: Bearer <token>`。
- **管理端鉴权**：环境变量 `ADMIN_API_KEY`，请求头 `X-Admin-Key: <ADMIN_API_KEY>` 或 `Authorization: Bearer <ADMIN_API_KEY>`，校验通过才允许访问 `/admin/*`。

---

## 四、建议的「第一步」清单（本周可完成）

1. **后端**  
   - 安装依赖：`better-sqlite3`、`bcrypt`、`jsonwebtoken`。  
   - 新建 `migrations/002_users_and_stats.sql`，写清 `users`、`user_stats` 表结构。  
   - 在 `index.js` 里初始化 SQLite、跑 migration。  
   - 实现 `POST /auth/register`、`POST /auth/login`（读写 `users` 表）。  
   - 实现 `POST /usage`（需 JWT 鉴权，写/更新 `user_stats`）。  

2. **iOS**  
   - 在 App 里加「后端 baseURL」配置（如 `https://your-server.com` 或本地 `http://localhost:3000`）。  
   - 注册/登录改为调后端 API；成功后保存 token，登出时清掉。  

3. **管理端**  
   - 实现 `GET /admin/users`（校验 ADMIN_API_KEY，返回用户列表 + 基础统计）。  
   - 用 Postman 或 curl 测一遍，确认能拿到注册信息和使用数据。  

完成以上后，你就已经能「查看用户注册信息和使用频率」；再根据需要加管理后台页面或更多统计维度。

---

## 五、表结构示例（可直接落库）

```sql
-- 用户表
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  created_at TEXT DEFAULT (datetime('now'))
);

-- 使用统计（按用户按日）
CREATE TABLE IF NOT EXISTS user_stats (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id),
  date TEXT NOT NULL,  -- 'YYYY-MM-DD'
  message_count INTEGER DEFAULT 0,
  transaction_count INTEGER DEFAULT 0,
  last_active_at TEXT, -- ISO 8601
  UNIQUE(user_id, date)
);
```

---

## 六、后续可扩展

- 按周/月聚合的统计视图（在管理 API 或管理页里算）。
- 导出 CSV（用户列表 + 使用频率）供你分析。
- 多端同步：记账/消息存后端，iOS 从后端拉取，实现换机可用。

如果你愿意，我可以从「阶段 1」开始，按你当前仓库结构写出具体的后端代码（注册/登录 API + SQLite 初始化 + migration）和 iOS 调用示例（URLSession 调 `/auth/register`、`/auth/login`）。
