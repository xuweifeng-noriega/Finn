//
//  LoginRegisterView.swift
//  Finn
//
//  注册/登录：Finn 动画 + 先打出「我是Finn」，点击后向左退出，再以打字形式打出「你的私人财务顾问」（一行）
//

import SwiftUI

private let line1Text = "我是Finn"
private let line2Text = "你的私人财务顾问"

private enum SubtitleStage {
    case firstTyping   // 正在打出「我是Finn」
    case waitingTap    // 打完了，等点击
    case exiting       // 「我是Finn」往左退出
    case secondTyping  // 以打字形式打出「你的私人财务顾问」
}

struct LoginRegisterView: View {
    @EnvironmentObject var appData: AppData
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var isAuthLoading = false
    @StateObject private var finnAgentState = FinnAnimationAgentState(initialState: .welcome)
    @State private var line1Count: Int = 0
    @State private var line2Count: Int = 0
    @State private var subtitleStage: SubtitleStage = .firstTyping
    @State private var exitOffset: CGFloat = 0
    @State private var keyboardHeight: CGFloat = 0

    var body: some View {
        ZStack {
            Color.finnBlack
                .ignoresSafeArea(edges: .top)

            VStack(spacing: 0) {
                // 再上移：缩小 Finn 占位，保证两行说明文字完整露出
                VStack(spacing: 0) {
                    FinnAnimationAgent(agentState: finnAgentState, freezeAtEnd: true)
                        .frame(width: 520, height: 520)
                        .padding(.bottom, 8)

                    // 一行：先打出「我是Finn」，点击后向左退出，再打字打出「你的私人财务顾问」
                    ZStack(alignment: .center) {
                        switch subtitleStage {
                        case .firstTyping, .waitingTap, .exiting:
                            Text(line1Display)
                                .font(.system(size: 31, weight: .semibold))
                                .foregroundColor(.finnTextPrimary)
                                .offset(x: exitOffset)
                        case .secondTyping:
                            Text(line2Display)
                                .font(.system(size: 31, weight: .semibold))
                                .foregroundColor(.finnTextPrimary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .clipped()
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        handleSubtitleTap()
                    }
                }
                .padding(.top, 4)

                Spacer()

                // 注册登录栏（限制宽度适配 iOS 移动端）
                VStack(spacing: 10) {
                    if let err = appData.authError {
                        Text(err)
                            .font(.system(size: 12))
                            .foregroundColor(Color(hex: "E85C5C"))
                    }

                    TextField("邮箱", text: $username)
                        .font(.system(size: 15))
                        .foregroundColor(.finnTextPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(hex: "1A1A1A"))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.finnBorder, lineWidth: 1)
                        )
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)

                    SecureField("密码", text: $password)
                        .font(.system(size: 15))
                        .foregroundColor(.finnTextPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(hex: "1A1A1A"))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.finnBorder, lineWidth: 1)
                        )
                        .textContentType(.password)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    HStack(spacing: 10) {
                        Button {
                            Task {
                                isAuthLoading = true
                                defer { Task { @MainActor in isAuthLoading = false } }
                                _ = await appData.register(username: username, password: password)
                            }
                        } label: {
                            Text(isAuthLoading ? "..." : "注册")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.finnBlack)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.finnOrange)
                                .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                        .disabled(isAuthLoading)
                        
                        Button {
                            Task {
                                isAuthLoading = true
                                defer { Task { @MainActor in isAuthLoading = false } }
                                _ = await appData.login(username: username, password: password)
                            }
                        } label: {
                            Text(isAuthLoading ? "..." : "登录")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.finnTextPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.finnHighlight)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.finnBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(isAuthLoading)
                    }
                }
                .frame(maxWidth: 320)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
                .padding(.bottom, keyboardHeight)
            }
        }
        .preferredColorScheme(.dark)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { notification in
            guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                keyboardHeight = frame.height
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.easeOut(duration: 0.25)) {
                keyboardHeight = 0
            }
        }
        .onAppear {
            startLine1Typewriter()
        }
    }

    private var line1Display: String {
        let end = min(line1Count, line1Text.count)
        guard end > 0 else { return "" }
        let index = line1Text.index(line1Text.startIndex, offsetBy: end)
        return String(line1Text[..<index])
    }

    private var line2Display: String {
        let end = min(line2Count, line2Text.count)
        guard end > 0 else { return "" }
        let index = line2Text.index(line2Text.startIndex, offsetBy: end)
        return String(line2Text[..<index])
    }

    private func startLine1Typewriter() {
        guard line1Count < line1Text.count else {
            subtitleStage = .waitingTap
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            line1Count += 1
            startLine1Typewriter()
        }
    }

    private func startLine2Typewriter() {
        guard line2Count < line2Text.count else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            line2Count += 1
            startLine2Typewriter()
        }
    }

    private func handleSubtitleTap() {
        guard subtitleStage == .waitingTap else { return }
        subtitleStage = .exiting
        withAnimation(.easeIn(duration: 0.35)) {
            exitOffset = -400
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            subtitleStage = .secondTyping
            exitOffset = 0
            startLine2Typewriter()
        }
    }
}

#Preview {
    LoginRegisterView()
        .environmentObject(AppData())
}
