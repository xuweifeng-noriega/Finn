//
//  FinnAnimations.swift
//  Finn
//
//  Finn 的动画系统 - 少即是多
//  只在关键时刻有动画，克制、精准
//

import SwiftUI

// MARK: - 动画时长常量

extension Double {
    /// Finn 头像表情切换 - 100ms
    static let finnExpressionDuration: Double = 0.1
    
    /// 气泡淡入 - 200ms
    static let bubbleFadeIn: Double = 0.2
    
    /// 标签延迟间隔 - 50ms
    static let tagStagger: Double = 0.05
    
    /// 按钮颜色过渡 - 150ms
    static let buttonColorTransition: Double = 0.15
}

// MARK: - Finn 头像动画修饰器

extension View {
    /// Finn 头像切换表情时的轻微缩放动画
    /// scale: 1 → 0.95 → 1，duration: 100ms
    func finnExpressionTransition() -> some View {
        self.modifier(FinnExpressionAnimationModifier())
    }
}

struct FinnExpressionAnimationModifier: ViewModifier {
    @State private var scale: CGFloat = 1.0
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .onChange(of: scale) { oldValue, newValue in
                withAnimation(.easeInOut(duration: .finnExpressionDuration)) {
                    scale = 0.95
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + .finnExpressionDuration) {
                    withAnimation(.easeInOut(duration: .finnExpressionDuration)) {
                        scale = 1.0
                    }
                }
            }
    }
}

// MARK: - Finn 表情切换时的“弹一下”动画

/// 当 expression 变化时做一次轻微缩放（1 → 1.08 → 1），让形象切换更明显
struct FinnExpressionPopModifier: ViewModifier {
    let expression: FinnExpression
    @State private var scale: CGFloat = 1.0
    @State private var previousExpression: FinnExpression?
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .onChange(of: expression) { oldValue, newValue in
                guard oldValue != newValue else { return }
                withAnimation(.easeOut(duration: 0.12)) {
                    scale = 1.08
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        scale = 1.0
                    }
                }
            }
    }
}

extension View {
    /// 用于 Finn 头像：表情变化时轻微弹一下
    func finnExpressionPop(expression: FinnExpression) -> some View {
        modifier(FinnExpressionPopModifier(expression: expression))
    }
}

// MARK: - Finn 空闲/加载时的轻微呼吸动画

struct FinnIdlePulseModifier: ViewModifier {
    @State private var scale: CGFloat = 1.0
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 1.2)
                    .repeatForever(autoreverses: true)
                ) {
                    scale = 1.06
                }
            }
    }
}

extension View {
    /// 用于加载中的 Finn 头像：轻微呼吸感
    func finnIdlePulse() -> some View {
        modifier(FinnIdlePulseModifier())
    }
}

// MARK: - Finn 出场动画（新消息出现时头像轻弹出现）

struct FinnAppearPopModifier: ViewModifier {
    @State private var appeared = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(appeared ? 1.0 : 0.6)
            .opacity(appeared ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    appeared = true
                }
            }
    }
}

extension View {
    /// 用于新出现的 Finn 消息头像：从缩小淡入弹到正常
    func finnAppearPop() -> some View {
        modifier(FinnAppearPopModifier())
    }
}

// MARK: - 气泡出现动画

extension View {
    /// 新气泡出现：从下方 8px 淡入，duration 200ms
    func bubbleAppearance() -> some View {
        self.modifier(BubbleAppearanceModifier())
    }
}

struct BubbleAppearanceModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .transition(
                .asymmetric(
                    insertion: .offset(y: 8).combined(with: .opacity),
                    removal: .opacity
                )
            )
    }
}

// MARK: - 标签交错出现

struct StaggeredTagsView: View {
    let tags: [MessageTag]
    @State private var visibleTags: Set<UUID> = []
    
    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(tags.enumerated()), id: \.element.id) { index, tag in
                if visibleTags.contains(tag.id) {
                    tagView(tag)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .onAppear {
            showTagsWithStagger()
        }
    }
    
    private func showTagsWithStagger() {
        for (index, tag) in tags.enumerated() {
            let delay = Double(index) * .tagStagger
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.easeOut(duration: 0.2)) {
                    _ = visibleTags.insert(tag.id)
                }
            }
        }
    }
    
    private func tagView(_ tag: MessageTag) -> some View {
        Text(tag.text)
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(tagTextColor(for: tag))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tagBackgroundColor(for: tag))
            .cornerRadius(10)
    }
    
    private func tagTextColor(for tag: MessageTag) -> Color {
        switch tag.type {
        case .amount:
            return Color.finnTextSecondary
        case .category:
            return Color.finnTextPrimary
        case .mood:
            return Color(hex: "666666")
        }
    }
    
    private func tagBackgroundColor(for tag: MessageTag) -> Color {
        switch tag.type {
        case .amount, .mood:
            return Color.finnHighlight
        case .category:
            if let color = tag.color {
                switch color {
                case .orange:
                    return Color.finnOrange.opacity(0.2)
                case .blue:
                    return Color.blue.opacity(0.2)
                case .green:
                    return Color.green.opacity(0.2)
                }
            }
            return Color.finnHighlight
        }
    }
}

// MARK: - 发送按钮动画

struct AnimatedSendButton: View {
    let isEnabled: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.up")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(isEnabled ? Color.finnBlack : Color(hex: "333333"))
                .frame(width: 44, height: 44)
                .background(isEnabled ? Color.finnOrange : Color.finnHighlight)
                .cornerRadius(.finnButtonRadius)
        }
        .disabled(!isEnabled)
        .animation(.easeInOut(duration: .buttonColorTransition), value: isEnabled)
    }
}

// MARK: - 禁止的动画（文档说明）

/*

## 禁止使用的动画

### ❌ 页面切换
- 不要花哨转场
- 使用默认 slide

```swift
// ❌ 错误示例
.transition(.move(edge: .bottom).combined(with: .scale))

// ✅ 正确示例
// 使用默认，不添加自定义 transition
```

### ❌ Bounce 弹跳动画
- 不要使用 .spring 的 bounce 效果

```swift
// ❌ 错误示例
.animation(.spring(response: 0.5, dampingFraction: 0.5), value: value)

// ✅ 正确示例
.animation(.easeOut(duration: 0.2), value: value)
```

### ❌ 持续循环动画
- 除了加载的 3 个小点，不要其他循环动画

```swift
// ❌ 错误示例
.rotationEffect(.degrees(rotation))
.onAppear {
    withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
        rotation = 360
    }
}

// ✅ 正确示例
// 只有 FinnLoadingView 允许循环动画
```

---

## 允许的动画时机

| 场景 | 动画 | 时长 | 曲线 |
|------|------|------|------|
| Finn 表情切换 | 缩放 1→0.95→1 | 100ms | easeInOut |
| 气泡出现 | 向上 8px + 淡入 | 200ms | easeOut |
| 标签出现 | 缩放 + 淡入（交错） | 每个延迟 50ms | easeOut |
| 发送按钮 | 颜色过渡 | 150ms | easeInOut |
| 加载小点 | 缩放 + 透明度 | 600ms | easeInOut |

---

*/

// MARK: - 预览

#Preview("气泡动画") {
    ZStack {
        Color.finnBlack.ignoresSafeArea()
        
        VStack(spacing: 20) {
            // 模拟气泡出现
            Text("新消息气泡")
                .padding()
                .background(Color.finnCard)
                .cornerRadius(16)
                .bubbleAppearance()
        }
    }
}

#Preview("发送按钮") {
    ZStack {
        Color.finnBlack.ignoresSafeArea()
        
        VStack(spacing: 20) {
            AnimatedSendButton(isEnabled: false) {}
            AnimatedSendButton(isEnabled: true) {}
        }
    }
}
