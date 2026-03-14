# Finn 后端（Anthropic Claude）

用 Anthropic Claude 解析用户输入的记账内容，返回结构化数据给 App。

## 1. 安装依赖

```bash
cd finn-app/backend
npm install
```

## 2. 配置 API Key

复制环境变量示例并填入你的 Key：

```bash
cp .env.example .env
```

编辑 `.env`，设置：

```
ANTHROPIC_API_KEY=sk-ant-你的密钥
```

API Key 在 [Anthropic Console](https://console.anthropic.com/) 创建，不要提交到 Git。

## 3. 启动服务

```bash
npm start
```

开发时可用 `npm run dev`（修改代码自动重启）。

服务默认跑在 **http://localhost:3000**。

## 4. 接口说明

- **POST /ask**
- **请求体**: `{ "text": "用户输入，例如：买了杯咖啡" }`
- **响应**: JSON，字段与 App 端 `AskFinnResult` 一致（amount, currency, category, emotion, feedback, mood, insight）

## 5. 在 App 里连到本机后端

在 **finn-app** 根目录（不是 backend）建 `.env`：

```
EXPO_PUBLIC_FINN_API_URL=http://localhost:3000
```

用模拟器时 `localhost` 即可；真机测试需把 `localhost` 改成电脑的局域网 IP（如 `http://192.168.1.100:3000`），并确保手机和电脑在同一 WiFi。

改完 `.env` 后重启 Expo：`npx expo start`。

## 6. 可选：换模型

在 backend 的 `.env` 里可设置：

```
CLAUDE_MODEL=claude-3-5-sonnet-20241022
```

可改为其他 [Anthropic 模型 ID](https://docs.anthropic.com/en/docs/about-claude/models)。
