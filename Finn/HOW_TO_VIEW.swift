//
//  HOW_TO_VIEW.swift
//  Finn
//
//  如何查看和预览各个页面
//

/*

# 📱 如何查看 Finn 的各个页面

---

## 方法 1：运行主 App（推荐）

### 步骤：
1. 在 Xcode 中选择模拟器（iPhone 15 Pro 或其他）
2. 按 **⌘ + R** 运行
3. 自动显示主标签页，底部有 3 个标签：
   - 💬 **记账** - 聊天式记账
   - 📊 **分析** - 条形图和洞察
   - ⚙️ **设置** - 极简列表

### 效果：
```
┌─────────────────────────────────┐
│                                 │
│      当前选中的页面内容          │
│                                 │
├─────────────────────────────────┤
│ 💬 记账  📊 分析  ⚙️ 设置       │ ← 底部标签栏
└─────────────────────────────────┘
```

---

## 方法 2：使用 Xcode Preview（快速预览）

### 查看主标签页
1. 打开 **FinnApp.swift** 或 **MainTabView.swift**
2. 点击右上角的 **Resume** 按钮（或按 ⌥ + ⌘ + P）
3. 在 Canvas 中查看实时预览

### 查看单个页面

#### 记账页（空状态）
```swift
#Preview("空状态") {
    ContentView()  // messages = []
}
```

#### 分析页
```swift
#Preview {
    AnalyticsView()
}
```

#### 设置页
```swift
#Preview {
    SettingsView()
}
```

#### Finn 头像（所有表情）
```swift
// 打开 FinnAvatar.swift
#Preview("All Expressions") {
    // 显示 5 种表情
}
```

---

## 方法 3：切换预览（在同一个文件）

### FinnApp.swift 中的预览

```swift
#Preview("主标签页") {
    MainTabView()        // ← 完整的 3 个标签
}

#Preview("只看记账页") {
    ContentView()        // ← 只看记账
}

#Preview("只看分析页") {
    AnalyticsView()      // ← 只看分析
}

#Preview("只看设置页") {
    SettingsView()       // ← 只看设置
}
```

### 如何切换预览：
1. 打开 **FinnApp.swift**
2. 点击 Canvas 右上角的预览选择器
3. 选择你想看的预览

---

## 方法 4：独立预览文件

### PreviewStates.swift（记账页各种状态）
```swift
#Preview("空状态") {
    EmptyStatePreview()     // Finn 头像 + 快捷按钮
}

#Preview("加载中") {
    LoadingStatePreview()   // 3 个橙色小点
}

#Preview("对话中") {
    ChatStatePreview()      // 完整对话
}
```

### AnalyticsPreview.swift（分析页各种状态）
```swift
#Preview("完整分析页") {
    AnalyticsFullDataPreview()
}

#Preview("条形图组件") {
    CategoryBarPreview()    // 只看条形图
}

#Preview("Finn 洞察组件") {
    FinnInsightsPreview()   // 只看洞察框
}
```

---

## 快捷键汇总

| 操作 | 快捷键 |
|------|--------|
| 运行 App | ⌘ + R |
| 构建 | ⌘ + B |
| 停止运行 | ⌘ + . |
| 显示/隐藏 Canvas | ⌥ + ⌘ + Enter |
| 刷新 Preview | ⌥ + ⌘ + P |
| 固定 Preview | ⌘ + ⇧ + L |

---

## 推荐工作流程

### 1. 首次查看（完整体验）
```
1. 按 ⌘ + R 运行
2. 在模拟器中体验 3 个标签页
3. 测试空状态 → 输入 → Finn 回复
```

### 2. 调整设计（快速迭代）
```
1. 打开对应的文件（如 SettingsView.swift）
2. 启动 Preview（⌥ + ⌘ + P）
3. 修改代码，实时查看效果
4. 无需重新运行整个 App
```

### 3. 查看所有表情
```
1. 打开 FinnAvatar.swift
2. 查看 Preview：显示 5 种表情对比
3. 调整表情细节
```

### 4. 查看动画效果
```
1. 打开 FinnAnimations.swift
2. 查看 Preview：
   - "气泡动画"
   - "发送按钮"
3. 实时查看动画效果
```

---

## 页面导航路径

### 主标签页（MainTabView）

```
FinnApp
  └── MainTabView
       ├── Tab 1: ContentView (记账)
       │    ├── 空状态: EmptyStateView
       │    ├── 对话: MessageBubbleView
       │    └── 加载: FinnLoadingView
       │
       ├── Tab 2: AnalyticsView (分析)
       │    ├── 总览卡片
       │    ├── 条形图
       │    └── Finn 洞察
       │
       └── Tab 3: SettingsView (设置)
            ├── Pro 卡片
            └── 设置列表
```

---

## 常见问题

### Q1: Canvas 不显示？
**A:** 按 ⌥ + ⌘ + Enter 显示 Canvas

### Q2: Preview 显示错误？
**A:** 
1. 按 ⌥ + ⌘ + P 刷新
2. 或点击 "Try Again"
3. 或重启 Xcode

### Q3: 想查看暗黑模式效果？
**A:** 所有页面已强制暗黑模式：
```swift
.preferredColorScheme(.dark)
```

### Q4: 想测试空状态？
**A:** ContentView 默认 `messages = []`，直接运行就是空状态

### Q5: 想测试对话状态？
**A:** 
1. 方法 1：在 App 中输入消息
2. 方法 2：打开 PreviewStates.swift，选择 "对话中" 预览

---

## 调试技巧

### 查看颜色效果
```swift
// 在任何 View 中临时添加
.background(Color.finnOrange)  // 测试橙色
.border(Color.red)             // 测试边界
```

### 查看尺寸
```swift
.frame(width: 100, height: 100)
.background(Color.blue)
```

### 查看动画速度
```swift
.animation(.easeOut(duration: 2.0), value: something)  // 放慢 10 倍
```

---

## 推荐查看顺序（第一次）

1. **主标签页** - 了解整体结构
   ```
   运行 App (⌘ + R)
   ```

2. **记账页** - 核心功能
   ```
   点击底部 "记账" 标签
   尝试输入 "午餐 25"
   查看 Finn 回复
   ```

3. **分析页** - 数据展示
   ```
   点击底部 "分析" 标签
   查看条形图
   阅读 Finn 洞察
   ```

4. **设置页** - 极简设计
   ```
   点击底部 "设置" 标签
   查看 Pro 卡片
   测试 toggle 开关
   ```

5. **Finn 头像** - 表情系统
   ```
   打开 FinnAvatar.swift
   查看 Preview 中的 5 种表情
   ```

6. **动画效果** - 查看流畅度
   ```
   打开 FinnAnimations.swift
   查看气泡和按钮动画
   ```

---

## 现在开始！

### 最简单的方式：
```
1. 按 ⌘ + R
2. 在模拟器中体验完整的 Finn
3. 点击底部标签切换页面
```

### 最快的预览方式：
```
1. 打开 FinnApp.swift
2. 按 ⌥ + ⌘ + P
3. 在 Canvas 中立即查看
```

---

*/
