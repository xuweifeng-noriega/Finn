//
//  FinnLaunchView.swift
//  Finn
//
//  App 启动分段式加载：Hi 我是 Finn → 掌握每一笔 → 一起追求财富自由
//

import SwiftUI

struct FinnLaunchView: View {
    var onComplete: () -> Void
    
    @State private var phase: Int = 1
    @State private var eyesOpacity: Double = 0
    @State private var glowOpacity: Double = 0
    @State private var glowScale: CGFloat = 0.8
    @State private var glowBreathe: CGFloat = 1.0
    @State private var textOpacity: Double = 0
    @State private var textSemibold: Bool = false
    @State private var rippleScale: CGFloat = 1.0
    @State private var rippleOpacity: Double = 0
    
    private let eyeSpacing: CGFloat = 24
    private let eyeSize: CGFloat = 10
    
    var body: some View {
        ZStack {
            Color.finnBlack
                .ignoresSafeArea()
            
            // 金色光晕（第二段由暗转明，平稳呼吸）
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.finnOrange.opacity(0.35),
                            Color.finnOrange.opacity(0.12),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 140
                    )
                )
                .frame(width: 280, height: 280)
                .scaleEffect(glowScale * glowBreathe)
                .opacity(glowOpacity)
                .blur(radius: 20)
            
            // 第三段：涟漪层（一次向外扩散后消失）
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.finnOrange.opacity(0.25),
                            Color.finnOrange.opacity(0.06),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 30,
                        endRadius: 120
                    )
                )
                .frame(width: 260, height: 260)
                .scaleEffect(rippleScale)
                .opacity(rippleOpacity)
                .blur(radius: 25)
                .allowsHitTesting(false)
            
            VStack(spacing: 0) {
                Spacer()
                
                // 两个圆点眼睛
                HStack(spacing: eyeSpacing) {
                    Circle()
                        .fill(Color.finnOrange)
                        .frame(width: eyeSize, height: eyeSize)
                    Circle()
                        .fill(Color.finnOrange)
                        .frame(width: eyeSize, height: eyeSize)
                }
                .opacity(eyesOpacity)
                
                // 第一段仅眼睛亮起（无字）；第二段浮现极细文字；第三段加粗 + 涟漪
                if phase >= 2 {
                    Text(phase == 3 ? "一起追求财富自由！" : "掌握每一笔资金流动，")
                        .font(.system(size: 20, weight: textSemibold ? .semibold : .ultraLight))
                        .foregroundColor(.finnTextPrimary)
                        .opacity(textOpacity)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 28)
                }
                
                Spacer()
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            runPhase1()
        }
    }
    
    private func runPhase1() {
        // 第一段：只有两个圆点眼睛在黑屏中心亮起
        withAnimation(.easeOut(duration: 0.8)) {
            eyesOpacity = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            runPhase2()
        }
    }
    
    private func runPhase2() {
        phase = 2
        // 眼睛下方浮现极细文字
        withAnimation(.easeOut(duration: 0.5)) {
            textOpacity = 1
        }
        // 金色光晕由暗转明
        withAnimation(.easeOut(duration: 1.0)) {
            glowOpacity = 1
            glowScale = 1.0
        }
        // 光晕开始平稳呼吸
        withAnimation(
            .easeInOut(duration: 2.0)
            .repeatForever(autoreverses: true)
        ) {
            glowBreathe = 1.12
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
            runPhase3()
        }
    }
    
    private func runPhase3() {
        phase = 3
        // 文字加粗 Semibold
        withAnimation(.easeOut(duration: 0.25)) {
            textSemibold = true
        }
        // 涟漪：光晕向外扩散一次（先停掉呼吸的 repeatForever 不太好办，用叠加的 ripple 做一次缩放）
        rippleOpacity = 1
        withAnimation(.easeOut(duration: 0.6)) {
            rippleScale = 1.35
        }
        withAnimation(.easeOut(duration: 0.5).delay(0.25)) {
            rippleOpacity = 0
        }
        // 清脆 Success 触觉反馈
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeOut(duration: 0.35)) {
                onComplete()
            }
        }
    }
}

#Preview {
    FinnLaunchView(onComplete: {})
}
