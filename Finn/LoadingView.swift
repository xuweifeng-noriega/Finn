//
//  LoadingView.swift
//  Finn
//
//  Finn 的加载状态 - 3个橙色小点呼吸动画
//

import SwiftUI

struct FinnLoadingView: View {
    @State private var animatingDots: [Bool] = [false, false, false]
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.finnOrange)
                    .frame(width: 8, height: 8)
                    .opacity(animatingDots[index] ? 1.0 : 0.3)
                    .scaleEffect(animatingDots[index] ? 1.0 : 0.6)
                    .animation(
                        .easeInOut(duration: 0.6)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.2),
                        value: animatingDots[index]
                    )
            }
        }
        .onAppear {
            for index in 0..<3 {
                animatingDots[index] = true
            }
        }
    }
}

// MARK: - 预览

#Preview {
    VStack {
        FinnLoadingView()
        
        // 在气泡中的效果
        HStack(spacing: 8) {
            FinnAvatar(size: 28, expression: .calculating)
            
            HStack(spacing: 12) {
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
        }
        .padding()
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.finnBlack)
}
