//
//  ANALYTICS_DESIGN.swift
//  Finn
//
//  分析页设计说明
//

/*

# 📊 Finn 分析页设计

---

## 设计理念

❌ **不用饼图**  
理由：饼图难以精确对比数值，不够精明

✅ **用条形图**  
理由：横向条形图易读，数值对比清晰，符合 Finn 的精明性格

---

## 布局结构

```
┌─────────────────────────────────────────┐
│ 分析              [本周][本月][本年]    │ ← 顶部栏
├─────────────────────────────────────────┤
│                                         │
│ ┌───────────────────────────────────┐   │
│ │ 本月总支出                         │   │
│ │ ¥3,240.50                         │   │ ← 本月总览卡片
│ │ 上月 ¥2,850.00 ↑13.7%             │   │
│ └───────────────────────────────────┘   │
│                                         │
│ 分类支出                                │
│ ┌───────────────────────────────────┐   │
│ │ 🍜 餐饮              ¥1,280.50     │   │
│ │ ████████████░░░░░░░░ 39.5%        │   │ ← 条形图
│ └───────────────────────────────────┘   │
│ ┌───────────────────────────────────┐   │
│ │ 🏠 住房              ¥950.00       │   │
│ │ ████████░░░░░░░░░░░░ 29.3%        │   │
│ └───────────────────────────────────┘   │
│                                         │
│ ┃ 🦊 Finn 说                          │
│ ┃ › 餐饮支出比上月增加 15%...          │ ← Finn 洞察
│ ┃ › 你已连续 7 天记账...              │
│ └───────────────────────────────────┘   │
│                                         │
└─────────────────────────────────────────┘
```

---

## 1️⃣ 本月总览卡片

### 规格

```swift
VStack(alignment: .leading, spacing: 12) {
    // 副标题
    Text("本月总支出")
        .font(.system(size: 12))
        .foregroundColor(Color(hex: "666666"))  // #666
    
    // 大号金额（橙色）
    HStack(alignment: .firstTextBaseline, spacing: 4) {
        Text("¥")
            .font(.system(size: 18, weight: .medium))
            .foregroundColor(.finnOrange)
        
        Text(String(format: "%.2f", monthlyExpense))
            .font(.finnAmount(28))  // 28px 等宽数字
            .foregroundColor(.finnOrange)
    }
}
.padding(20)
.background(Color.finnCard)  // #141414
```

### 视觉特点

- **全宽卡片**
- **背景** `#141414` (finnCard)
- **副标题** 12px `#666`（灰色，低调）
- **主金额** 28px 橙色等宽数字（醒目）
- **对比数据**：
  - 上月金额 + 变化百分比（红↑/绿↓）
  - 日均金额（无变化指示）

---

## 2️⃣ 分类条形图

### 单个条形的结构

```
┌─────────────────────────────────────────┐
│ 🍜 餐饮                    ¥1,280.50    │ ← 分类名 + 金额
│                                         │
│ ████████████░░░░░░░░░░░░                │ ← 条形（填充+背景）
│                                         │
│ 39.5%                                   │ ← 百分比
└─────────────────────────────────────────┘
```

### 规格

```swift
VStack(alignment: .leading, spacing: 8) {
    // 1. 顶部：分类名 + 金额
    HStack {
        HStack(spacing: 6) {
            Text(icon)          // 🍜
            Text(name)          // 餐饮
        }
        Spacer()
        Text(amount)            // ¥1,280.50（等宽）
    }
    
    // 2. 条形图
    GeometryReader { geometry in
        ZStack(alignment: .leading) {
            // 背景条（灰色）
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.finnHighlight)  // #1E1E1E
                .frame(height: 8)
            
            // 填充条（类别颜色）
            RoundedRectangle(cornerRadius: 6)
                .fill(categoryColor)
                .frame(
                    width: geometry.size.width * percentage / 100,
                    height: 8
                )
        }
    }
    .frame(height: 8)
    
    // 3. 底部：百分比
    Text("39.5%")
        .font(.system(size: 11))
        .foregroundColor(.finnTextWeak)
}
```

### 条形颜色映射

| 分类 | 颜色 | 色值 |
|------|------|------|
| 餐饮 | 橙色 | `#FB923C` (finnOrange) |
| 住房 | 蓝色 | `#4DABF7` |
| 娱乐 | 紫色 | `#845EF7` |
| 交通 | 绿色 | `#51CF66` |
| 购物 | 粉色 | `#FF6B9D` |
| 其他 | 灰色 | `#868E96` |

### 视觉特点

- **横向条形**（不是竖向，更易读）
- **每个分类独立卡片**
- **条形背景** `#1E1E1E`（finnHighlight）
- **条形圆角** 6px（柔和但不过分）
- **条形高度** 8px（纤细，精致）
- **分类按金额从高到低排序**

---

## 3️⃣ Finn 的洞察

### 结构

```
┃ ┌─────────────────────────────────────┐
┃ │ 🦊 Finn 说                          │ ← 标题（橙色）
┃ │                                     │
┃ │ › 餐饮支出比上月增加 15%，建议...    │
┃ │ › 你已连续 7 天记账，储蓄率达...     │ ← 洞察列表
┃ │ › 交通支出占比最低，出行习惯良好     │
┃ └─────────────────────────────────────┘
```

### 规格

```swift
VStack(alignment: .leading, spacing: 12) {
    // 标题
    HStack(spacing: 6) {
        FinnAvatar(size: 24, expression: .calculating)
        Text("Finn 说")
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.finnOrange)  // 小号橙色
    }
    
    // 洞察列表
    VStack(alignment: .leading, spacing: 12) {
        ForEach(insights) { insight in
            HStack(alignment: .top, spacing: 8) {
                Text("›")  // 符号
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.finnOrange)
                
                Text(insight)
                    .font(.finnBody)
                    .foregroundColor(.finnTextPrimary)
                    .lineSpacing(4)
            }
        }
    }
}
.padding(20)
.background(Color.finnCard)  // #141414
.overlay(
    // 左侧橙色竖线（3px）
    HStack {
        RoundedRectangle(cornerRadius: 2)
            .fill(Color.finnOrange)
            .frame(width: 3)
        Spacer()
    }
)
```

### 洞察类型

| 类型 | 示例 | Finn 表情 |
|------|------|----------|
| 警告 | "餐饮支出比上月增加 15%，建议控制外卖频率" | judging |
| 鼓励 | "你已连续 7 天记账，储蓄率达 61.8%" | impressed |
| 建议 | "交通支出占比最低，出行习惯良好" | normal |
| 异常 | "本周有 3 笔超过 ¥500 的大额支出" | calculating |

### 视觉特点

- **标题** "Finn 说" 橙色小字（14px）
- **每条洞察前** 橙色 › 符号
- **背景** `#141414`
- **左侧橙色竖线** 3px
- **2-3 条洞察**（不要太多，克制）
- **文字行高** 1.6（易读）

---

## 🎨 颜色使用规范

### 背景层级

```
#0D0D0D (finnBlack)     最底层
  ↓
#141414 (finnCard)      卡片背景
  ↓
#1E1E1E (finnHighlight) 条形背景
```

### 文字层级

```
#FB923C (finnOrange)    标题、金额、符号
#F5F0E8 (finnTextPrimary) 主文字
#888888 (finnTextSecondary) 副文字
#666666                 卡片副标题
#444444 (finnTextWeak)  百分比
```

### 分类颜色

```
餐饮  #FB923C (橙)  ← 最常用，用主色
住房  #4DABF7 (蓝)
娱乐  #845EF7 (紫)
交通  #51CF66 (绿)
购物  #FF6B9D (粉)
其他  #868E96 (灰)
```

---

## 📐 间距系统

```swift
// 卡片间距
.padding(.horizontal, .finnPaddingHorizontal)  // 20px
VStack(spacing: .finnSpacingLoose)             // 24px

// 卡片内部
.padding(20)                                   // 统一 20px

// 元素间距
VStack(spacing: .finnSpacingNormal)            // 12px
HStack(spacing: 6)                             // 小间距
```

---

## 🔄 交互设计

### 时间段切换

```
[本周] [本月] [本年]
  ↑     ↑     ↑
灰色   橙色   灰色  ← 选中状态橙色背景
```

- 点击切换动画：easeInOut 0.2s
- 选中：橙色背景 + 黑色文字
- 未选中：灰色背景 + 灰色文字

### 条形图动画（可选）

```swift
// 进入页面时从左到右展开
.frame(width: geometry.size.width * percentage / 100)
.animation(.spring(response: 0.6, dampingFraction: 0.8), value: percentage)
```

---

## 🎯 数据展示策略

### 排序规则

1. **分类条形图**：按金额从高到低
2. **最多显示 6 个分类**
3. **其他分类合并为"其他"**

### 精度控制

- **金额**：保留 2 位小数
- **百分比**：保留 1 位小数
- **变化率**：保留 1 位小数

### 空状态

如果没有数据：
```
┌─────────────────────────────────┐
│ 🦊 Finn (shocked)               │
│                                 │
│ "还没有数据哦，快去记一笔吧！"   │
└─────────────────────────────────┘
```

---

## 📊 条形图 vs 饼图对比

### ❌ 饼图的问题

```
    餐饮 39.5%
   ╱────╲
  │      │  住房 29.3%
  │ 🍜   │╱────╲
  │      ││ 🏠 │  ← 难以精确对比
   ╲────╱╲────╱
```

- 难以精确对比数值差异
- 分类多时拥挤混乱
- 不够精明（太花哨）

### ✅ 条形图的优势

```
🍜 餐饮  ████████████░░░░░░░░ 39.5%  ¥1,280.50
🏠 住房  ████████░░░░░░░░░░░░ 29.3%  ¥950.00
🎮 娱乐  █████░░░░░░░░░░░░░░░ 19.1%  ¥620.00
```

- 数值对比清晰直观
- 可以显示精确金额
- 克制、专业、精明

---

## 🚀 扩展功能（可选）

### 1. 点击分类查看详情

```swift
.onTapGesture {
    // 展开该分类的详细交易列表
    showCategoryDetail(category)
}
```

### 2. 趋势图（折线图）

```
¥
│     ╱╲
│    ╱  ╲    ╱
│   ╱    ╲  ╱
│  ╱      ╲╱
└─────────────→
 1周 2周 3周 4周
```

### 3. 预算对比

```
餐饮预算 ¥1,500
已花费   ¥1,280.50
剩余     ¥219.50  (14.6%)
████████████████░░ 85.4%
```

---

## ✅ 设计检查清单

本月总览：
- [x] 背景 #141414
- [x] 副标题 12px #666
- [x] 金额 28px 橙色等宽
- [x] 全宽卡片

条形图：
- [x] 横向条形
- [x] 每个分类一行
- [x] 左边分类名，右边金额
- [x] 背景 #1E1E1E，填充类别颜色
- [x] 条形高度 8px，圆角 6px

Finn 洞察：
- [x] 标题 "Finn 说" 橙色
- [x] 2-3 条洞察
- [x] › 符号（橙色）
- [x] 背景 #141414
- [x] 左侧 3px 橙色竖线

---

## 📝 代码示例

### 快速创建分析页

```swift
import SwiftUI

struct MyAnalyticsView: View {
    var body: some View {
        AnalyticsView()
    }
}
```

### 自定义分类颜色

```swift
extension CategoryExpense {
    var color: Color {
        switch name {
        case "餐饮": return .finnOrange
        case "住房": return Color(hex: "4DABF7")
        case "娱乐": return Color(hex: "845EF7")
        case "交通": return Color(hex: "51CF66")
        default: return Color(hex: "868E96")
        }
    }
}
```

---

*/
