//
//  FinnTheme.swift
//  Finn
//
//  精明狐狸 Finn 的设计系统
//  高级暗黑 + Noir 质感
//

import SwiftUI

// MARK: - 颜色系统

extension Color {
    // 背景层级
    static let finnBlack = Color(hex: "0D0D0D")        // 纯黑背景
    static let finnCard = Color(hex: "141414")         // 卡片层
    static let finnHighlight = Color(hex: "1E1E1E")    // 高亮层
    static let finnBorder = Color(hex: "2A2A2A")       // 细线边框
    
    // Finn 橙 - 主色，克制使用
    static let finnOrange = Color(hex: "FB923C")
    
    // 文字层级
    static let finnTextPrimary = Color(hex: "F5F0E8")  // 暖白主文字
    static let finnTextSecondary = Color(hex: "888888") // 副文字
    static let finnTextWeak = Color(hex: "444444")      // 弱文字
    
    // 便捷初始化
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - 圆角系统

extension CGFloat {
    static let finnCardRadius: CGFloat = 16
    static let finnButtonRadius: CGFloat = 14
    static let finnPillRadius: CGFloat = 20
}

// MARK: - 间距系统

extension CGFloat {
    static let finnPaddingHorizontal: CGFloat = 20
    static let finnSpacingTight: CGFloat = 8
    static let finnSpacingNormal: CGFloat = 12
    static let finnSpacingRelaxed: CGFloat = 16
    static let finnSpacingLoose: CGFloat = 24
}

// MARK: - 字体系统

extension Font {
    // 金额数字 - 等宽，有存在感
    static func finnAmount(_ size: CGFloat = 32) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
            .monospacedDigit()
    }
    
    // 标题
    static let finnTitle = Font.system(size: 20, weight: .semibold)
    static let finnTitleLarge = Font.system(size: 24, weight: .semibold)
    
    // 正文
    static let finnBody = Font.system(size: 15, weight: .regular)
    static let finnBodyMedium = Font.system(size: 15, weight: .medium)
    
    // 标签
    static let finnCaption = Font.system(size: 12, weight: .regular)
    static let finnCaptionMedium = Font.system(size: 12, weight: .medium)
}

// MARK: - 自定义修饰器

extension View {
    /// Finn 卡片样式
    func finnCard(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(Color.finnCard)
            .cornerRadius(.finnCardRadius)
            .overlay(
                RoundedRectangle(cornerRadius: .finnCardRadius)
                    .stroke(Color.finnBorder, lineWidth: 0.5)
            )
    }
    
    /// Finn 主按钮样式（橙色）
    func finnPrimaryButton() -> some View {
        self
            .font(.finnBodyMedium)
            .foregroundColor(Color.finnBlack)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Color.finnOrange)
            .cornerRadius(.finnButtonRadius)
    }
    
    /// Finn 次要按钮样式（描边）
    func finnSecondaryButton() -> some View {
        self
            .font(.finnBodyMedium)
            .foregroundColor(Color.finnTextPrimary)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(Color.finnCard)
            .cornerRadius(.finnButtonRadius)
            .overlay(
                RoundedRectangle(cornerRadius: .finnButtonRadius)
                    .stroke(Color.finnBorder, lineWidth: 1)
            )
    }
    
    /// Finn 标签样式（pill 形状）
    func finnTag(isSelected: Bool = false) -> some View {
        self
            .font(.finnCaptionMedium)
            .foregroundColor(isSelected ? Color.finnBlack : Color.finnTextSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.finnOrange : Color.finnHighlight)
            .cornerRadius(.finnPillRadius)
    }
}

// MARK: - 阴影效果（可选，克制使用）

extension View {
    /// Finn 风格的轻微阴影
    func finnShadow() -> some View {
        self.shadow(
            color: Color.black.opacity(0.3),
            radius: 8,
            x: 0,
            y: 4
        )
    }
}
