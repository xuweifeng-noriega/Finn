//
//  DESIGN_RULES.swift
//  Finn
//
//  设计规范 - 整体禁止事项和动画原则
//

/*

# 🚫 Finn 设计规范 - 禁止事项

---

## ❌ 禁止 1：任何 shadow（阴影）

### 理由
- 阴影会让界面显得不够锋利
- 用边框代替层次感更精明

### ✅ 正确做法

```swift
// 用细线边框
.overlay(
    RoundedRectangle(cornerRadius: .finnCardRadius)
        .stroke(Color.finnBorder, lineWidth: 0.5)
)
```

### ❌ 错误做法

```swift
// 不要用阴影
.shadow(color: .black.opacity(0.3), radius: 8, y: 4)
```

---

## ❌ 禁止 2：渐变背景（除了 Pro 卡片）

### 理由
- 渐变不够克制，太花哨
- 唯一例外：Pro 升级卡片的微弱橙色渐变

### ✅ 正确做法

```swift
// 纯色背景
.background(Color.finnCard)

// Pro 卡片唯一允许的渐变
LinearGradient(
    gradient: Gradient(colors: [
        Color.finnOrange.opacity(0.08),
        Color.finnOrange.opacity(0.03)
    ]),
    startPoint: .topLeading,
    endPoint: .bottomTrailing
)
```

### ❌ 错误做法

```swift
// 不要用彩色渐变
LinearGradient(
    gradient: Gradient(colors: [.purple, .blue]),
    ...
)
```

---

## ❌ 禁止 3：圆形头像框

### 理由
- Finn 的头像是几何简约风格，不是圆形
- 使用圆角矩形更符合整体设计

### ✅ 正确做法

```swift
// Finn 头像本身已经是合适的形状
FinnAvatar(size: 40, expression: .normal)
// Canvas 绘制，五边形狐狸脸

// 如果需要容器，用圆角矩形
.background(Color.finnCard)
.cornerRadius(12)
```

### ❌ 错误做法

```swift
// 不要用圆形裁剪
.clipShape(Circle())
```

---

## ❌ 禁止 4：emoji 作为功能性图标

### 理由
- emoji 只用在内容里（分类、快捷按钮）
- 功能性图标用 SF Symbols

### ✅ 正确做法

```swift
// 内容区：emoji
Text("🍜 餐饮")

// 功能图标：SF Symbols
Image(systemName: "gear")      // 设置
Image(systemName: "chart.bar") // 分析
Image(systemName: "person")    // 个人信息
```

### ❌ 错误做法

```swift
// 不要用 emoji 作为导航图标
Text("⚙️") // 设置图标
Text("📊") // 分析图标
```

---

## ❌ 禁止 5：大面积彩色

### 理由
- 颜色只用在标签和强调元素
- 大面积使用会显得不够克制

### ✅ 正确做法

```swift
// 小面积橙色：按钮、标签
.background(Color.finnOrange)    // 按钮
.foregroundColor(.finnOrange)    // 金额、强调文字

// 分类标签：半透明彩色
Color.finnOrange.opacity(0.2)    // 餐饮标签背景
```

### ❌ 错误做法

```swift
// 不要大面积彩色背景
VStack {
    ...
}
.background(Color.orange)  // 整个页面橙色
```

---

## ❌ 禁止 6：居中对齐的正文

### 理由
- 除了空状态，所有正文左对齐
- 居中对齐难以阅读

### ✅ 正确做法

```swift
// 正文左对齐
VStack(alignment: .leading, spacing: 12) {
    Text("标题")
    Text("正文内容...")
}

// 空状态居中
EmptyStateView()  // Finn 头像 + 引导文字居中
```

### ❌ 错误做法

```swift
// 不要居中对齐正文
VStack(alignment: .center) {
    Text("这是一段很长的正文...")  // 难以阅读
}
```

---

## 🎬 动画原则 - 少即是多

### 只在关键时刻有动画

| 场景 | 动画 | 时长 | 说明 |
|------|------|------|------|
| Finn 表情切换 | scale 1→0.95→1 | 100ms | 轻微缩放 |
| 气泡出现 | 向上 8px + 淡入 | 200ms | 自然浮现 |
| 标签出现 | staggered，延迟 50ms | 200ms | 交错出现 |
| 发送按钮 | 颜色过渡 | 150ms | 状态切换 |
| 加载小点 | 缩放 + 透明度 | 600ms | 唯一循环 |

### ❌ 禁止的动画

#### 1. 花哨的页面转场

```swift
// ❌ 错误
.transition(.move(edge: .bottom).combined(with: .scale))

// ✅ 正确
// 使用默认 slide，不添加自定义 transition
```

#### 2. Bounce 弹跳动画

```swift
// ❌ 错误
.animation(.spring(dampingFraction: 0.5), value: value)

// ✅ 正确
.animation(.easeOut(duration: 0.2), value: value)
```

#### 3. 持续循环动画

```swift
// ❌ 错误
.rotationEffect(.degrees(rotation))
.onAppear {
    withAnimation(.linear.repeatForever()) {
        rotation = 360
    }
}

// ✅ 正确
// 除了 FinnLoadingView，不要其他循环动画
```

---

## 📏 设置页规范

### 列表行规格

```
┌────────────────────────────────────┐
│ [图标] 标题              [箭头/开关] │ ← 56px 高
├────────────────────────────────────┤
```

- **行高**：固定 56px
- **左边图标**：24px，颜色 `#666`
- **文字**：15px，暖白 `#F5F0E8`
- **右边**：箭头或 toggle
- **分割线**：1px，`#1A1A1A`，左侧留 56px（与图标对齐）

### Pro 升级卡片

```swift
// 唯一允许的渐变
LinearGradient(
    gradient: Gradient(colors: [
        Color.finnOrange.opacity(0.08),  // 微弱橙色
        Color.finnOrange.opacity(0.03)   // 更微弱
    ]),
    startPoint: .topLeading,
    endPoint: .bottomTrailing
)
```

- **标题**："解锁 Finn Pro"（18px，semibold）
- **功能列表**：3 个核心功能，橙色 ✓
- **按钮**：橙色背景，黑色文字

---

## ✅ 设计检查清单

### 颜色使用

- [ ] 背景只用黑色层级（#0D0D0D、#141414、#1E1E1E）
- [ ] 橙色只用在关键元素（按钮、金额、竖线）
- [ ] 分类颜色只用在标签和条形图
- [ ] 没有纯白 #FFFFFF 背景
- [ ] 没有渐变紫色
- [ ] Pro 卡片之外没有渐变

### 视觉效果

- [ ] 所有卡片用边框，不用 shadow
- [ ] 圆角适中（16px 卡片，14px 按钮）
- [ ] 间距宽松（20px 左右边距）
- [ ] Finn 头像不是圆形

### 图标和对齐

- [ ] 功能图标用 SF Symbols
- [ ] emoji 只用在内容区
- [ ] 正文左对齐（空状态除外）
- [ ] 数字用等宽字体

### 动画

- [ ] 只在关键时刻有动画
- [ ] 没有 bounce 弹跳
- [ ] 没有花哨转场
- [ ] 除了加载，没有循环动画
- [ ] 时长克制（100-200ms）

---

## 🎯 核心设计原则

1. **克制** - 少即是多，不滥用颜色和动画
2. **精明** - 用边框不用阴影，用条形图不用饼图
3. **锋利** - 层次分明，对比清晰
4. **呼吸感** - 宽松间距，让元素有空间
5. **自然** - 动画短促精准，不拖泥带水

---

## 📚 相关文档

| 文件 | 内容 |
|------|------|
| `DESIGN_RULES.swift` | 本文件（禁止事项） |
| `FinnAnimations.swift` | 动画系统实现 |
| `SettingsView.swift` | 设置页实现 |
| `FinnTheme.swift` | 设计系统基础 |

---

*/
