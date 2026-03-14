# 部署后端可以做什么？如何部署？

---

## 一、部署后端可以做什么？

把 **finn-app/backend**（Node + Express）部署到公网后，你可以做到：

| 能力 | 说明 |
|------|------|
| **集中用户与登录** | 用户用 iOS App 注册/登录时，请求发到你的服务器；账号和密码哈希存在你的数据库里，不再只存在用户手机里。 |
| **查看注册信息** | 在管理端（或直接查数据库）看到：哪些邮箱注册了、注册时间。 |
| **查看使用频率** | 阶段 2 做完后：每个用户发了多少条消息、记了多少笔账、最后活跃时间等，都可以在管理端或数据库里查。 |
| **后续扩展** | 多设备同步、数据备份、行为分析、推送等，都依赖「有一个始终在线的后端」。 |

**不部署**时：后端只在你自己电脑上跑（localhost），只有连同一 Wi‑Fi 的模拟器/真机能访问；别人或你在外面用 4G 时，App 连不上，注册/登录会报错。

**部署后**：后端有一个公网 URL（如 `https://finn-api.xxx.com`），你在 iOS 里把 `AuthService.backendBaseURL` 改成这个地址，任何网络下的设备都能注册/登录。

---

## 二、如何部署后端？

当前后端是 **Node.js + Express**，入口是 `index.js`，可直接用 `node index.js` 或 `npm start` 跑。下面几种方式任选一种即可。

---

### 方式 1：Railway（推荐，简单）

[Railway](https://railway.app) 适合 Node 应用，自带环境变量、免费额度，部署后给一个 `https://xxx.up.railway.app` 的地址。

1. 注册 [railway.app](https://railway.app)，用 GitHub 登录。
2. 在 Railway 里 **New Project** → **Deploy from GitHub repo**，选中你的 Finn 仓库（或先把 `finn-app/backend` 单独建一个 repo 再连）。
3. **根目录** 要指到放后端的目录：
   - 若仓库根就是 backend：Root Directory 留空。
   - 若 backend 在 `finn-app/backend`：Root Directory 填 `finn-app/backend`。
4. **环境变量**：在 Railway 项目里加 Variables，例如：
   - `ANTHROPIC_API_KEY`（你已有的）
   - `PORT` 一般不用设，Railway 会自动注入。
5. **启动命令**：Build 用 `npm install`，Start 用 `npm start`（通常自动识别）。
6. 部署完成后，在 Settings → Networking 里生成一个 **Public URL**，即你的后端地址。把 iOS 里 `AuthService.backendBaseURL` 改成这个 URL（如 `https://finn-backend-production.up.railway.app`）。

---

### 方式 2：Render

[Render](https://render.com) 免费档可跑一个 Web Service，适合小流量。

1. 注册 Render，**New → Web Service**，连 GitHub 仓库。
2. 若后端在子目录，在 **Root Directory** 填 `finn-app/backend`。
3. **Build Command**：`npm install`
4. **Start Command**：`npm start`
5. **Environment**：添加 `ANTHROPIC_API_KEY` 等。
6. 部署后得到 `https://xxx.onrender.com`，同样在 iOS 里改 `backendBaseURL`。

注意：免费实例一段时间无请求会休眠，首次请求可能较慢。

---

### 方式 3：Vercel（需改成 Serverless）

Vercel 默认是「按请求执行」的 serverless，而你现在的 Express 是「常驻进程」。要部署到 Vercel 有两种做法：

- **A）改成 serverless**：把 Express 路由拆成 Vercel 的 serverless functions（每个 API 一个接口），或用一个适配器把 `app` 包成 `export default app` 的 handler。适合接口不多、无本地文件/数据库的情况。
- **B）不推荐在 Vercel 上跑带 SQLite 的常驻 Node**：SQLite 依赖本地文件，serverless 每次冷启动没有持久化文件，除非改用 Vercel 的持久化或外部数据库。

若你之后阶段 1 用了 SQLite，更建议用 **Railway / Render**；若坚持 Vercel，需要上 PostgreSQL 等外部库，并改成 serverless 形态。

---

### 方式 4：自己的服务器（VPS）

有云主机（阿里云、腾讯云、AWS EC2 等）时：

1. 装 Node（如 `nvm install 18`），把 `finn-app/backend` 拷上去（或 `git clone`）。
2. 在服务器上执行：
   ```bash
   cd finn-app/backend
   npm install
   ```
3. 配置环境变量（如 `export ANTHROPIC_API_KEY=...` 或用 `.env`，不要提交到 git）。
4. 用 **pm2** 保活：`npm i -g pm2`，然后 `pm2 start index.js --name finn-api`，`pm2 save`。
5. 用 Nginx 做反向代理，把域名（如 `https://api.yourdomain.com`）指到本机 `http://localhost:3000`，并配置 HTTPS（如 Let’s Encrypt）。

这样你完全掌控服务器和数据库，适合正式上线或要接自己的 PostgreSQL/MySQL。

---

## 三、部署后要做的事

1. **拿到公网 URL**（如 `https://finn-api.xxx.com`）。
2. **在 iOS 里改后端地址**：打开 `Finn/AuthService.swift`，把 `backendBaseURL` 改成该 URL。
3. **确认环境变量**：生产环境里 `ANTHROPIC_API_KEY` 等已正确配置；若阶段 1 做了数据库，要配置数据库连接（或 SQLite 路径）。
4. **测试**：用 App 试一次注册、登录，确认能成功后再给用户用。

---

## 四、简要对比

| 方式 | 难度 | 适用 | 备注 |
|------|------|------|------|
| **Railway** | 低 | 快速上线、小规模 | 推荐，免费额度够用 |
| **Render** | 低 | 同上 | 免费实例会休眠 |
| **Vercel** | 中 | 仅 API、无本地 DB | 需改 serverless，不适合 SQLite 常驻 |
| **VPS** | 中高 | 正式环境、完全可控 | 需自己管 Node、进程、HTTPS |

先实现阶段 1 的注册/登录 API 和数据库，再按上面任选一种方式部署即可；部署完成后，iOS 端把 `backendBaseURL` 指过去就能用。
