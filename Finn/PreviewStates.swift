//
//  PreviewStates.swift
//  Finn
//
//  演示各种状态的预览
//

import SwiftUI

// MARK: - 空状态预览

struct EmptyStatePreview: View {
    var body: some View {
        ContentView()
    }
}

// MARK: - 加载状态预览

struct LoadingStatePreview: View {
    @State private var messages: [Message] = [
        Message(
            id: UUID(),
            content: "午餐 25",
            isFromUser: true,
            timestamp: Date(),
            tags: [],
            insight: nil,
            finnComment: nil,
            finnExpression: nil
        )
    ]
    
    var body: some View {
        ZStack {
            Color.finnBlack.ignoresSafeArea()
            
            VStack {
                HStack(alignment: .top, spacing: 8) {
                    FinnAvatar(size: 28, expression: .calculating)
                        .offset(y: -4)
                    
                    HStack {
                        FinnLoadingView()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.finnCard)
                    .cornerRadius(16)
                    .overlay(
                        HStack {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.finnOrange)
                                .frame(width: 2)
                            Spacer()
                        }
                    )
                    
                    Spacer()
                }
                .padding()
            }
        }
    }
}

// MARK: - 对话状态预览

struct ChatStatePreview: View {
    @State private var messages: [Message] = Message.sampleMessages
    
    var body: some View {
        ContentView()
    }
}

// MARK: - 预览

#Preview("空状态") {
    EmptyStatePreview()
}

#Preview("加载中") {
    LoadingStatePreview()
}

#Preview("对话中") {
    ChatStatePreview()
}
