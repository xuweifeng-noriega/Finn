//
//  AnalyticsPreview.swift
//  Finn
//
//  分析页的各种预览状态
//

import SwiftUI

// MARK: - 不同数据量的预览

struct AnalyticsFullDataPreview: View {
    var body: some View {
        AnalyticsView()
    }
}

struct AnalyticsMinimalDataPreview: View {
    var body: some View {
        AnalyticsView()
    }
}

// MARK: - 独立组件预览

struct CategoryBarPreview: View {
    var body: some View {
        ZStack {
            Color.finnBlack
                .ignoresSafeArea()
            
            VStack(spacing: 12) {
                // 餐饮 - 最高
                categoryBarExample(
                    icon: "🍜",
                    name: "餐饮",
                    amount: 1280.50,
                    percentage: 39.5,
                    color: Color.finnOrange
                )
                
                // 住房 - 中等
                categoryBarExample(
                    icon: "🏠",
                    name: "住房",
                    amount: 950.00,
                    percentage: 29.3,
                    color: Color(hex: "4DABF7")
                )
                
                // 交通 - 较低
                categoryBarExample(
                    icon: "🚇",
                    name: "交通",
                    amount: 390.00,
                    percentage: 12.0,
                    color: Color(hex: "51CF66")
                )
            }
            .padding()
        }
    }
    
    private func categoryBarExample(
        icon: String,
        name: String,
        amount: Double,
        percentage: Double,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // 分类名和金额
            HStack {
                HStack(spacing: 6) {
                    Text(icon)
                        .font(.system(size: 16))
                    Text(name)
                        .font(.finnBody)
                        .foregroundColor(.finnTextPrimary)
                }
                
                Spacer()
                
                Text(String(format: "¥%.2f", amount))
                    .font(.finnAmount(15))
                    .foregroundColor(.finnTextPrimary)
            }
            
            // 条形图
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // 背景条
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.finnHighlight)
                        .frame(height: 8)
                    
                    // 填充条（带动画）
                    RoundedRectangle(cornerRadius: 6)
                        .fill(color)
                        .frame(
                            width: geometry.size.width * CGFloat(percentage / 100),
                            height: 8
                        )
                }
            }
            .frame(height: 8)
            
            // 百分比
            Text(String(format: "%.1f%%", percentage))
                .font(.system(size: 11))
                .foregroundColor(.finnTextWeak)
        }
        .padding(16)
        .background(Color.finnCard)
        .cornerRadius(.finnCardRadius)
        .overlay(
            RoundedRectangle(cornerRadius: .finnCardRadius)
                .stroke(Color.finnBorder, lineWidth: 0.5)
        )
    }
}

struct FinnInsightsPreview: View {
    var body: some View {
        ZStack {
            Color.finnBlack
                .ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: .finnSpacingNormal) {
                // 标题
                HStack(spacing: 6) {
                    FinnAvatar(size: 24, expression: .calculating)
                    
                    Text("Finn 说")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.finnOrange)
                }
                
                // 洞察列表
                VStack(alignment: .leading, spacing: 12) {
                    insightRow("餐饮支出比上月增加 15%，建议控制外卖频率")
                    insightRow("你已连续 7 天记账，储蓄率达 61.8%")
                    insightRow("交通支出占比最低，出行习惯良好")
                }
            }
            .padding(20)
            .background(Color.finnCard)
            .cornerRadius(.finnCardRadius)
            .overlay(
                // 左侧橙色竖线
                HStack {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.finnOrange)
                        .frame(width: 3)
                    Spacer()
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: .finnCardRadius)
                    .stroke(Color.finnBorder, lineWidth: 0.5)
            )
            .padding()
        }
    }
    
    private func insightRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("›")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.finnOrange)
                .offset(y: -2)
            
            Text(text)
                .font(.finnBody)
                .foregroundColor(.finnTextPrimary)
                .lineSpacing(4)
        }
    }
}

// MARK: - 预览

#Preview("完整分析页") {
    AnalyticsFullDataPreview()
}

#Preview("条形图组件") {
    CategoryBarPreview()
}

#Preview("Finn 洞察组件") {
    FinnInsightsPreview()
}

#Preview("主标签页") {
    MainTabView()
}
