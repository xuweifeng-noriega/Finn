//
//  EmptyStateView.swift
//  Finn
//
//  空状态 - Finn 上方打字效果文案 + 头像
//

import SwiftUI

private let typingFullText = "我是 Finn。你的钱，我替你看着。说吧。"

struct EmptyStateView: View {
    let onQuickAction: (String) -> Void
    var theme: FinnAvatarTheme = .orange

    @StateObject private var finnAgentState = FinnAnimationAgentState(initialState: .welcome)
    @State private var appeared = false
    @State private var typingCount: Int = 0
    
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            
            // 打字效果：在 Finn 上方
            Text(typingDisplayText)
                .font(.system(size: 18, weight: .regular))
                .foregroundColor(.finnTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
                .padding(.bottom, 20)
                .fixedSize(horizontal: false, vertical: true)
            
            // Finn 头像：Welcome 播一次后自动切 Idle，MP4 自带呼吸感
            FinnAnimationAgent(agentState: finnAgentState)
                .frame(width: 360, height: 360)
                .opacity(appeared ? 1 : 0.95)
                .onAppear {
                    withAnimation(.easeOut(duration: 0.3)) {
                        appeared = true
                    }
                    startTyping()
                }
            
            Spacer()
        }
    }
    
    private var typingDisplayText: String {
        let index = typingFullText.index(typingFullText.startIndex, offsetBy: min(typingCount, typingFullText.count))
        return String(typingFullText[..<index]) + (typingCount < typingFullText.count ? "|" : "")
    }
    
    private func startTyping() {
        guard typingCount < typingFullText.count else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            typingCount += 1
            startTyping()
        }
    }
}

// MARK: - 预览

#Preview {
    EmptyStateView { action in
        print("Selected: \(action)")
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.finnBlack)
}
