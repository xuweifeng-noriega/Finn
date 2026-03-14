//
//  MainTabView.swift
//  Finn
//
//  主标签页 - 聊天 + 分析
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Tab = .chat
    
    var body: some View {
        ZStack {
            // 纯黑背景
            Color.finnBlack
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 内容区
                Group {
                    switch selectedTab {
                    case .chat:
                        ContentView()
                    case .analytics:
                        AnalyticsView()
                    case .settings:
                        SettingsView()
                    }
                }
                
                // 底部导航栏
                bottomTabBar
            }
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - 底部导航栏
    
    private var bottomTabBar: some View {
        HStack(spacing: 0) {
            // 聊天标签
            tabButton(
                tab: .chat,
                icon: "bubble.left.fill",
                label: "对话"
            )
            
            // 分析标签
            tabButton(
                tab: .analytics,
                icon: "chart.bar.fill",
                label: "分析"
            )
            
            // 设置标签
            tabButton(
                tab: .settings,
                icon: "gearshape.fill",
                label: "设置"
            )
        }
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(Color.finnCard)
        .overlay(
            // 顶部细线
            VStack {
                Rectangle()
                    .fill(Color.finnBorder)
                    .frame(height: 0.5)
                Spacer()
            }
        )
    }
    
    private func tabButton(tab: Tab, icon: String, label: String) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(selectedTab == tab ? Color.finnOrange : Color.finnTextWeak)
                
                Text(label)
                    .font(.system(size: 11))
                    .foregroundColor(selectedTab == tab ? Color.finnOrange : Color.finnTextWeak)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }
}

// MARK: - Tab 枚举

enum Tab {
    case chat
    case analytics
    case settings
}

// MARK: - 预览

#Preview {
    MainTabView()
}
