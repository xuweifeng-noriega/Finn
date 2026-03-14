//
//  PROJECT_OVERVIEW.swift
//  Finn
//
//  项目总览 - 精明狐狸 Finn 记账 App
//

/*

# 🦊 Finn 记账 App - 项目总览

---

## 📱 App 简介

**Finn** 是一款高级暗黑风格的记账 App，主角是一只精明的狐狸。  
像一个穿着黑色西装的狐狸坐在你对面帮你算账。

**设计理念**：不可爱，不幼稚，克制、锋利、有质感。

---

## 🎨 核心设计特点

### 视觉风格
- **纯黑背景** `#0D0D0D`（不是灰黑）
- **Finn 橙** `#FB923C`（克制使用，只点缀关键元素）
- **暖白文字** `#F5F0E8`（不刺眼）
- **层次分明**（多层黑色卡片）
- **若隐若现的细线边框**

### 交互特点
- **聊天式记账**（自然对话，不是表单）
- **Finn 的 5 种表情**（通过眼睛和眉毛传达）
- **3 个橙色小点加载动画**（不用 spinner）
- **横向条形图**（不用饼图）

---

## 📁 项目结构

```
Finn/
├── 🎨 设计系统
│   └── FinnTheme.swift          # 颜色、字体、间距、修饰器
│
├── 🦊 组件库
│   ├── FinnAvatar.swift         # 狐狸头像（5种表情）
│   ├── LoadingView.swift        # 加载动画（3个橙色小点）
│   └── EmptyStateView.swift     # 空状态视图
│
├── 📱 页面
│   ├── ContentView.swift        # 聊天式记账主界面
│   ├── AnalyticsView.swift      # 分析页（条形图 + 洞察）
│   └── MainTabView.swift        # 主标签页（聊天 + 分析）
│
└── 📖 文档
    ├── USAGE_GUIDE.swift        # 使用指南
    ├── README_States.swift      # 状态说明
    ├── ANALYTICS_DESIGN.swift   # 分析页设计
    └── PROJECT_OVERVIEW.swift   # 项目总览（本文件）
```

---

## 🎭 Finn 的 5 种表情

| 表情 | 场景 | 特征 |
|------|------|------|
| **normal** | 默认状态 | 眼睛半眯，嘴角平 |
| **judging** | 超支警告 | 一边眉毛挑高，眼睛眯成线 |
| **calculating** | 记录支出/思考中 | 双眼略微眯起，专注 |
| **impressed** | 记录收入/达成目标 | 眼睛稍微睁大，嘴角微扬 |
| **shocked** | 大额异常 | 眼睛圆睁（罕见的失态） |

---

## 💬 主要功能页面

### 1. 聊天式记账页（ContentView）

```
┌─────────────────────────────────────┐
│ 🦊 Finn        🔥7   ¥263.50       │ ← 顶部栏
├─────────────────────────────────────┤
│                                     │
│ 🦊 ┃ 早上好！昨天你花了 ¥263.50...  │
│                                     │
│              ┌──────────────┐       │
│              │ 午餐 25      │       │ ← 用户气泡
│              └──────────────┘       │
│                                     │
│ 🦊 ┃ 已记录。午餐 25 元，分类为餐饮。│
│    ┃ [-¥25.00] [🍜 餐饮] [日常]    │ ← Finn 气泡
│    ┃ 💡 本周餐饮已花费 ¥180...      │
│                                     │
├─────────────────────────────────────┤
│ [花了什么？直接说...........] [→]  │ ← 输入框
└─────────────────────────────────────┘
```

**特点**：
- 自然对话式交互
- Finn 带表情头像
- 标签系统（金额、分类、情绪）
- Insight 框（💡 + 智能建议）
- 空状态：Finn 头像 + 快捷按钮

### 2. 分析页（AnalyticsView）

```
┌─────────────────────────────────────┐
│ 分析        [本周][本月][本年]      │ ← 顶部栏
├─────────────────────────────────────┤
│ ┌───────────────────────────────┐   │
│ │ 本月总支出                     │   │
│ │ ¥3,240.50                     │   │ ← 总览卡片
│ │ 上月 ¥2,850.00 ↑13.7%         │   │
│ └───────────────────────────────┘   │
│                                     │
│ 分类支出                            │
│ ┌───────────────────────────────┐   │
│ │ 🍜 餐饮        ¥1,280.50       │   │
│ │ ████████████░░░░ 39.5%        │   │ ← 条形图
│ └───────────────────────────────┘   │
│ ┌───────────────────────────────┐   │
│ │ 🏠 住房        ¥950.00         │   │
│ │ ████████░░░░░░░░ 29.3%        │   │
│ └───────────────────────────────┘   │
│                                     │
│ ┃ 🦊 Finn 说                      │
│ ┃ › 餐饮支出比上月增加 15%...      │ ← Finn 洞察
│ ┃ › 你已连续 7 天记账...          │
│ └───────────────────────────────┘   │
└─────────────────────────────────────┘
```

**特点**：
- 大号橙色金额（28px）
- 横向条形图（不用饼图）
- Finn 的文字洞察（2-3 条）
- 左侧橙色竖线强调

---

## 🎨 颜色系统

### 背景层级（由深到浅）

```
#0D0D0D  finnBlack        最底层纯黑背景
#141414  finnCard         卡片层、Finn 气泡
#1A1A1A                   输入框背景
#1E1E1E  finnHighlight    用户气泡、条形背景
#2A2A2A  finnBorder       边框、分割线
#333333                   输入框边框
```

### 主色和文字

```
#FB923C  finnOrange       主色（克制使用）
#F5F0E8  finnTextPrimary  暖白主文字
#888888  finnTextSecondary 副文字
#666666                   卡片副标题
#444444  finnTextWeak     弱文字
#3A3A3A                   输入框 placeholder
```

### 分类颜色

```
#FB923C  餐饮（橙）
#4DABF7  住房（蓝）
#845EF7  娱乐（紫）
#51CF66  交通（绿）
#FF6B9D  购物（粉）
#868E96  其他（灰）
```

---

## 📐 设计规范

### 圆角

```swift
16px  卡片、气泡
14px  按钮、输入框
12px  小卡片
10px  标签（pill）
6px   条形图
```

### 间距

```swift
20px  左右边距、卡片内边距
24px  卡片间距（宽松）
16px  元素间距（舒适）
12px  紧凑间距
8px   标签间距
```

### 字体

```swift
28px  分析页主金额
20px  标题
18px  金额标签
15px  正文
14px  气泡文字
12px  副标题、标签
11px  百分比
```

---

## 🚀 核心组件

### 1. FinnAvatar

```swift
FinnAvatar(size: 40, expression: .normal)
```

5种表情，Canvas 绘制，性能优秀

### 2. FinnLoadingView

```swift
FinnLoadingView()  // 3个橙色小点呼吸动画
```

### 3. MessageBubbleView

```swift
MessageBubbleView(message: message)
```

用户气泡（右）+ Finn 气泡（左）

### 4. AnalyticsView

```swift
AnalyticsView()  // 总览 + 条形图 + 洞察
```

---

## 🎯 设计原则

### ✅ 应该做的

1. **克制使用橙色** - 只用在关键元素
2. **保持呼吸感** - 宽松的间距
3. **数字要醒目** - 等宽字体
4. **表情要克制** - Finn 不会大笑
5. **条形图代替饼图** - 更精明

### ❌ 不应该做的

1. 不要用纯白背景（#FFFFFF）
2. 不要用渐变紫色
3. 不要用彩色大块背景
4. 不要用 spinner 或进度条
5. 不要让圆角太圆（像儿童 App）
6. 不要用饼图（不够精明）

---

## 🔄 状态流转

### 首次打开 → 记账流程

```
1. EmptyStateView
   ↓ (点击快捷按钮)
2. 输入框聚焦，文字填入
   ↓ (发送)
3. 用户气泡出现
   ↓
4. FinnLoadingView（1.2秒）
   ↓
5. Finn 气泡出现（带标签和 Insight）
   ↓
6. 顶部栏更新（连续天数、今日金额）
```

### 标签页切换

```
聊天页 ⇄ 分析页
(easeInOut 0.2s 动画)
```

---

## 📊 数据架构

### Message（消息）

```swift
struct Message {
    let content: String           // 内容
    let isFromUser: Bool          // 是否用户消息
    let tags: [MessageTag]        // 标签（金额、分类、情绪）
    let insight: String?          // Finn 的洞察
    let finnExpression: FinnExpression?  // Finn 表情
}
```

### CategoryExpense（分类支出）

```swift
struct CategoryExpense {
    let icon: String              // Emoji 图标
    let name: String              // 分类名
    let amount: Double            // 金额
    let percentage: Double        // 百分比
    let color: Color              // 类别颜色
}
```

---

## 🧪 测试和预览

```swift
// 聊天页预览
#Preview("空状态") { EmptyStatePreview() }
#Preview("加载中") { LoadingStatePreview() }
#Preview("对话中") { ChatStatePreview() }

// 分析页预览
#Preview("完整分析页") { AnalyticsFullDataPreview() }
#Preview("条形图") { CategoryBarPreview() }
#Preview("Finn 洞察") { FinnInsightsPreview() }

// Finn 头像预览
#Preview("All Expressions") { /* 见 FinnAvatar.swift */ }

// 主应用预览
#Preview("主标签页") { MainTabView() }
```

---

## 🚀 快速开始

### 1. 运行项目

```swift
@main
struct FinnApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()  // 主入口
        }
    }
}
```

### 2. 自定义颜色

```swift
// 在 FinnTheme.swift 中修改
static let finnOrange = Color(hex: "FB923C")
```

### 3. 添加新分类

```swift
CategoryExpense(
    icon: "🛒",
    name: "购物",
    amount: 580.00,
    percentage: 17.9,
    color: Color(hex: "FF6B9D")
)
```

---

## 🎓 学习资源

| 文件 | 内容 |
|------|------|
| `USAGE_GUIDE.swift` | 组件使用指南 |
| `README_States.swift` | 状态说明 |
| `ANALYTICS_DESIGN.swift` | 分析页设计详解 |
| `PROJECT_OVERVIEW.swift` | 本文件（总览） |

---

## 🎉 已实现的功能

✅ **设计系统**
- 完整的颜色、字体、间距系统
- 自定义修饰器（.finnCard、.finnTag 等）

✅ **Finn 头像**
- 5 种表情（Canvas 绘制）
- 多种尺寸支持

✅ **聊天式记账**
- 对话气泡（用户 + Finn）
- 标签系统（金额、分类、情绪）
- Insight 框（智能建议）
- 加载动画（3 个橙色小点）
- 空状态（快捷按钮）

✅ **分析页**
- 本月总览卡片
- 分类条形图
- Finn 文字洞察
- 时间段切换（周/月/年）

✅ **主框架**
- 底部标签页（聊天 + 分析）
- 键盘响应
- 状态管理

---

## 🚧 待扩展功能

### 智能解析

```swift
"午餐 25" → 自动识别：金额 25，分类 餐饮
"工资 8500" → 自动识别：金额 8500，分类 工资
```

### 语音输入

```swift
Button {
    startSpeechRecognition()
} label: {
    Image(systemName: "mic.fill")
}
```

### 预算功能

```
餐饮预算 ¥1,500
已花费   ¥1,280.50 (85.4%)
剩余     ¥219.50

████████████████░░ 85.4%
```

### 趋势图表

```
支出趋势（折线图）
¥
│     ╱╲
│    ╱  ╲    ╱
│   ╱    ╲  ╱
│  ╱      ╲╱
└─────────────→
```

### 数据导出

- CSV 导出
- Excel 导出
- PDF 报表

---

## 💡 Finn 的设计哲学

> "记账不应该是填表格，而是和一个精明的朋友对话。"

- **克制**：不滥用颜色，橙色只点缀关键元素
- **精明**：用条形图而非饼图，数据清晰易懂
- **有质感**：层次分明的黑色，暖白不刺眼的文字
- **自然**：对话式交互，而非冷冰冰的表单

---

## 🦊 关于 Finn

Finn 是一只精明的狐狸，他不会大笑，最多嘴角微扬。  
他穿着隐形的黑色西装，坐在你对面，帮你精打细算。  
他的眼睛会说话，通过眉毛和眼神传达情绪。  
他是你的记账伙伴，也是你的理财顾问。

---

**版本**：1.0  
**平台**：iOS 17+  
**语言**：Swift + SwiftUI  
**风格**：高级暗黑 + Noir 质感

---

*/
