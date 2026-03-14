//
//  USAGE_GUIDE.swift
//  Finn
//
//  使用指南 - 如何使用各个组件
//

/*

# 🦊 Finn 组件使用指南

---

## 📦 项目文件结构

```
Finn/
├── FinnTheme.swift          # 设计系统（颜色、字体、间距）
├── FinnAvatar.swift         # 狐狸头像（5种表情）
├── LoadingView.swift        # 加载动画（3个橙色小点）
├── EmptyStateView.swift     # 空状态视图
├── ContentView.swift        # 聊天式记账主界面
├── AnalyticsView.swift      # 分析页（条形图 + 洞察）
├── MainTabView.swift        # 主标签页（聊天 + 分析）
├── PreviewStates.swift      # 各状态预览
├── AnalyticsPreview.swift   # 分析页预览
├── README_States.swift      # 状态说明文档
├── ANALYTICS_DESIGN.swift   # 分析页设计文档
└── USAGE_GUIDE.swift        # 使用指南
```

---

## 🎨 使用 FinnTheme

### 颜色

```swift
// 背景层级
Color.finnBlack          // #0D0D0D 纯黑背景
Color.finnCard           // #141414 卡片层
Color.finnHighlight      // #1E1E1E 高亮层
Color.finnBorder         // #2A2A2A 边框

// 主色
Color.finnOrange         // #FB923C Finn 橙（克制使用）

// 文字
Color.finnTextPrimary    // #F5F0E8 暖白主文字
Color.finnTextSecondary  // #888888 副文字
Color.finnTextWeak       // #444444 弱文字

// 自定义颜色
Color(hex: "1A1A1A")     // 使用十六进制
```

### 字体

```swift
.finnAmount(32)          // 金额数字（等宽，有存在感）
.finnTitle               // 标题 20px
.finnTitleLarge          // 大标题 24px
.finnBody                // 正文 15px
.finnBodyMedium          // 正文（中等字重）
.finnCaption             // 标签 12px
.finnCaptionMedium       // 标签（中等字重）
```

### 圆角和间距

```swift
// 圆角
.finnCardRadius          // 16px 卡片
.finnButtonRadius        // 14px 按钮
.finnPillRadius          // 20px pill 标签

// 间距
.finnPaddingHorizontal   // 20px 左右边距
.finnSpacingTight        // 8px
.finnSpacingNormal       // 12px
.finnSpacingRelaxed      // 16px
.finnSpacingLoose        // 24px
```

### 修饰器

```swift
// Finn 卡片样式
Text("内容")
    .finnCard(padding: 20)

// Finn 主按钮（橙色）
Text("确定")
    .finnPrimaryButton()

// Finn 次要按钮（描边）
Text("取消")
    .finnSecondaryButton()

// Finn 标签（pill 形状）
Text("餐饮")
    .finnTag(isSelected: true)

// Finn 阴影（克制使用）
SomeView()
    .finnShadow()
```

---

## 🦊 使用 FinnAvatar

```swift
// 5种表情
FinnAvatar(size: 40, expression: .normal)      // 默认
FinnAvatar(size: 40, expression: .judging)     // 质疑
FinnAvatar(size: 40, expression: .calculating) // 专注
FinnAvatar(size: 40, expression: .impressed)   // 赞许
FinnAvatar(size: 40, expression: .shocked)     // 震惊

// 不同尺寸
FinnAvatar(size: 28, expression: .normal)   // 气泡中
FinnAvatar(size: 40, expression: .normal)   // 顶部栏
FinnAvatar(size: 80, expression: .normal)   // 空状态
```

---

## ⏳ 使用 FinnLoadingView

```swift
// 单独使用
FinnLoadingView()

// 在气泡中
HStack {
    FinnLoadingView()
}
.padding()
.background(Color.finnCard)
.cornerRadius(16)
```

特点：
- 3个橙色小点（8px）
- 自动播放呼吸动画
- 每个点延迟 0.2s

---

## 📊 使用 AnalyticsView

```swift
// 完整分析页
AnalyticsView()

// 在主标签页中使用
MainTabView()  // 包含聊天 + 分析两个标签
```

包含元素：
- **本月总览卡片**：大号橙色金额 + 对比数据
- **分类条形图**：横向条形，按金额排序
- **Finn 洞察**：2-3 条建议，带 › 符号

### 自定义分类数据

```swift
let categories: [CategoryExpense] = [
    CategoryExpense(
        icon: "🍜",
        name: "餐饮",
        amount: 1280.50,
        percentage: 39.5,
        color: Color.finnOrange
    ),
    CategoryExpense(
        icon: "🏠",
        name: "住房",
        amount: 950.00,
        percentage: 29.3,
        color: Color(hex: "4DABF7")
    )
]
```

### 分类颜色映射

| 分类 | 颜色 | 色值 |
|------|------|------|
| 餐饮 | 橙色 | `#FB923C` |
| 住房 | 蓝色 | `#4DABF7` |
| 娱乐 | 紫色 | `#845EF7` |
| 交通 | 绿色 | `#51CF66` |
| 购物 | 粉色 | `#FF6B9D` |
| 其他 | 灰色 | `#868E96` |

---

## 🗂️ 使用 MainTabView

```swift
// 主应用入口
@main
struct FinnApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()  // 聊天 + 分析标签页
        }
    }
}
```

标签特点：
- 选中时橙色图标 + 文字
- 未选中时灰色
- 切换动画：easeInOut 0.2s
- 顶部细线分割

---

## 📭 使用 EmptyStateView

```swift
EmptyStateView { selectedAction in
    // 用户点击快捷按钮
    inputText = selectedAction
    isInputFocused = true
}
```

包含元素：
- Finn 头像 80px
- 引导文字："告诉 Finn 你花了什么"
- 3个快捷按钮（可自定义）

---

## 💬 使用 MessageBubbleView

```swift
// 创建消息
let message = Message(
    id: UUID(),
    content: "已记录。午餐 25 元，分类为餐饮。",
    isFromUser: false,
    timestamp: Date(),
    tags: [
        MessageTag(type: .amount, text: "-¥25.00"),
        MessageTag(type: .category, text: "🍜 餐饮", color: .orange),
        MessageTag(type: .mood, text: "日常")
    ],
    insight: "本周餐饮已花费 ¥180，接近预算上限",
    finnExpression: .calculating
)

// 显示气泡
MessageBubbleView(message: message)
```

消息类型：
- `isFromUser: true` → 右侧用户气泡
- `isFromUser: false` → 左侧 Finn 气泡

标签类型：
- `.amount` → 金额标签（灰色背景）
- `.category` → 分类标签（彩色背景）
- `.mood` → 情绪标签（灰色背景）

---

## 🎭 表情选择策略

| 场景 | 表情 | 代码 |
|------|------|------|
| 默认状态 | normal | `.normal` |
| 记录支出 | calculating | `.calculating` |
| 记录收入 | impressed | `.impressed` |
| 超支警告 | judging | `.judging` |
| 大额异常 | shocked | `.shocked` |

---

## 🔄 状态流转

```
首次打开 
  ↓
EmptyStateView
  ↓ (用户点击快捷按钮或输入)
输入框获得焦点
  ↓ (用户发送消息)
用户气泡出现
  ↓
FinnLoadingView 显示
  ↓ (1.2秒后)
Finn 气泡出现（带标签和 Insight）
  ↓
顶部栏显示连续天数和今日金额
```

---

## 🎨 颜色分层系统

```
层级从深到浅：
#0D0D0D (finnBlack)         最底层背景
  ↓
#141414 (finnCard)          卡片层、输入区背景
  ↓
#1A1A1A                     输入框背景（比卡片更深）
  ↓
#1E1E1E (finnHighlight)     用户气泡、高亮元素
  ↓
#2A2A2A (finnBorder)        边框、分割线
  ↓
#333333                     输入框边框（更明显）
```

---

## ⚠️ 设计原则

### ✅ 应该做的

1. **克制使用橙色**
   - 只用在：发送按钮、金额、连续天数、竖线、小点
   - 不要大面积使用

2. **保持呼吸感**
   - 元素间距要宽松（16-24px）
   - 卡片内边距充足（16-20px）

3. **数字要醒目**
   - 金额用等宽字体
   - `.finnAmount()` 修饰器

4. **表情要克制**
   - Finn 不会大笑
   - 最多嘴角微扬
   - shocked 是罕见状态

### ❌ 不应该做的

1. 不要用纯白背景（#FFFFFF）
2. 不要用渐变紫色
3. 不要用彩色大块背景
4. 不要用 spinner 或进度条
5. 不要让圆角太圆（像儿童 App）

---

## 🧪 测试和预览

```swift
// 预览空状态
#Preview("空状态") {
    EmptyStatePreview()
}

// 预览加载状态
#Preview("加载中") {
    LoadingStatePreview()
}

// 预览所有表情
#Preview("All Expressions") {
    // 见 FinnAvatar.swift
}
```

---

## 🚀 扩展建议

### 智能解析输入

```swift
func parseInput(_ text: String) -> (amount: Double, category: String)? {
    // "午餐 25" → (25.0, "餐饮")
    // "工资 8500" → (8500.0, "工资")
}
```

### 语音输入

```swift
import Speech

Button {
    startSpeechRecognition()
} label: {
    Image(systemName: "mic.fill")
}
```

### 动画优化

```swift
// 气泡弹出动画
.transition(.asymmetric(
    insertion: .scale(scale: 0.8).combined(with: .opacity),
    removal: .opacity
))
.animation(.spring(response: 0.3, dampingFraction: 0.7), value: messages)

// Finn 表情切换动画
.animation(.easeInOut(duration: 0.2), value: expression)
```

---

## 📝 代码风格

```swift
// ✅ 好的命名
Color.finnOrange              // 清晰表示 Finn 的橙色
.finnCard(padding: 20)        // 一看就知道是 Finn 风格卡片
FinnAvatar(size: 40)          // 明确是 Finn 的头像

// ❌ 不好的命名
Color.primary                 // 太通用
.cardStyle()                  // 不知道是什么风格
Avatar()                      // 不知道是谁的头像
```

---

## 🎯 性能优化

1. **头像缓存**
   - FinnAvatar 使用 Canvas 绘制，性能优秀
   - 可以缓存不同尺寸的头像

2. **消息列表**
   - 使用 LazyVStack 代替 VStack
   - 超过 50 条消息时分页加载

3. **动画优化**
   - 加载动画使用 3 个独立 Circle
   - 避免复杂的 Path 动画

---

*/
