//
//  FinnAnimationAgent.swift
//  Finn
//
//  AI 财务合伙人 Finn 的动态视频反馈
//  使用 MP4（纯黑背景）+ .blendMode(.screen) 实现伪透明融入 App 背景
//
//  资源：Welcome、finnwavehand、Idle、Thinking、finncoffee、finntyping 等 .mp4 加入 Copy Bundle Resources
//

import SwiftUI
import AVFoundation
import Combine

// MARK: - Finn 动画状态

enum FinnState {
    /// 欢迎界面，播放一次后自动切回 .idle
    case welcome
    /// 招手欢迎（如 finnwavehand），只播一遍后切回 .idle
    case waveHand
    /// 待机/呼吸态，循环播放
    case idle
    /// 正在计算/沉思态，循环播放
    case thinking
    /// 对话页默认：喝咖啡（finncoffee），播一次→暂停 3 秒→再播，循环
    case coffee
    /// 对话页输入/等 AI：打字（finntyping），循环播放
    case typing
}

// MARK: - 状态控制器（外部调用入口）

/// 通过 `updateAgentState(to:)` 在对话、记账或 Onboarding 中切换 Finn 表情
final class FinnAnimationAgentState: ObservableObject {
    @Published private(set) var currentState: FinnState

    init(initialState: FinnState = .welcome) {
        self.currentState = initialState
    }

    /// 外部调用：切换 Finn 状态
    func updateAgentState(to state: FinnState) {
        DispatchQueue.main.async { [weak self] in
            self?.currentState = state
        }
    }
}

// MARK: - 视频播放器（AVQueuePlayer + AVPlayerLooper 无缝循环）

private struct FinnVideoPlayerView: UIViewRepresentable {
    let url: URL?
    let loop: Bool
    /// 非循环时，播完后隔 N 秒再从头播（用于 finncoffee）
    let replayAfterSeconds: Double?
    let onDidPlayToEnd: (() -> Void)?

    init(url: URL?, loop: Bool, replayAfterSeconds: Double? = nil, onDidPlayToEnd: (() -> Void)? = nil) {
        self.url = url
        self.loop = loop
        self.replayAfterSeconds = replayAfterSeconds
        self.onDidPlayToEnd = onDidPlayToEnd
    }

    func makeUIView(context: Context) -> FinnVideoPlayerUIView {
        let view = FinnVideoPlayerUIView()
        view.onDidPlayToEnd = onDidPlayToEnd
        view.replayAfterSeconds = replayAfterSeconds
        return view
    }

    func updateUIView(_ uiView: FinnVideoPlayerUIView, context: Context) {
        uiView.onDidPlayToEnd = onDidPlayToEnd
        uiView.replayAfterSeconds = replayAfterSeconds
        uiView.configure(url: url, loop: loop)
    }
}

private final class FinnVideoPlayerUIView: UIView {
    override static var layerClass: AnyClass { AVPlayerLayer.self }
    private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

    private var player: AVPlayer?
    private var looper: AVPlayerLooper?
    private var endObserver: NSObjectProtocol?

    var onDidPlayToEnd: (() -> Void)?
    var replayAfterSeconds: Double?

    private var currentURL: URL?
    private var currentLoop: Bool = true

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        playerLayer.videoGravity = .resizeAspect
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        if let o = endObserver {
            NotificationCenter.default.removeObserver(o)
        }
    }

    func configure(url: URL?, loop: Bool) {
        guard url != currentURL || loop != currentLoop else { return }
        currentURL = url
        currentLoop = loop

        if let o = endObserver {
            NotificationCenter.default.removeObserver(o)
            endObserver = nil
        }
        looper = nil
        player = nil

        guard let url = url else {
            playerLayer.player = nil
            return
        }

        let item = AVPlayerItem(url: url)

        if loop {
            let queuePlayer = AVQueuePlayer(playerItem: item)
            let looper = AVPlayerLooper(player: queuePlayer, templateItem: item)
            self.looper = looper
            self.player = queuePlayer
            playerLayer.player = queuePlayer
            queuePlayer.play()
        } else {
            let avPlayer = AVPlayer(playerItem: item)
            self.player = avPlayer
            playerLayer.player = avPlayer
            avPlayer.play()

            endObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: item,
                queue: .main
            ) { [weak self] _ in
                guard let self = self else { return }
                if let delay = self.replayAfterSeconds, delay > 0 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                        self?.player?.seek(to: .zero)
                        self?.player?.play()
                    }
                } else {
                    self.onDidPlayToEnd?()
                }
            }
        }
    }
}

// MARK: - 状态对应的视频资源（供 FinnAnimationAgent / FinnVideoExpressionView 共用）

private func videoURL(for state: FinnState) -> URL? {
    let candidates: [String]
    switch state {
    case .welcome:   candidates = ["finnhello", "FinnHello", "FinnWelcome", "Welcome"]
    case .waveHand:  candidates = ["finnwavehand", "FinnWavehand", "FinnWaveHand"]
    case .idle:      candidates = ["FinnIdle", "Idle"]
    case .thinking: candidates = ["FinnThinking", "Thinking"]
    case .coffee:    candidates = ["finncoffee", "FinnCoffee", "FinnCoffee"]
    case .typing:    candidates = ["finntyping", "FinnTyping", "FinnTyping"]
    }
    for name in candidates {
        if let url = Bundle.main.url(forResource: name, withExtension: "mp4") {
            return url
        }
    }
    return nil
}

private func videoLoops(for state: FinnState) -> Bool {
    switch state {
    case .welcome, .waveHand, .coffee: return false
    case .idle, .thinking, .typing: return true
    }
}

/// finncoffee：播完暂停 2 秒再播
private func replayAfterSeconds(for state: FinnState) -> Double? {
    state == .coffee ? 2 : nil
}

// MARK: - 只读视频表情视图（用于消息气泡、加载态等固定状态）

/// 按固定状态显示 MP4，无需状态机。用于单条消息头像、加载气泡等。
struct FinnVideoExpressionView: View {
    let state: FinnState

    var body: some View {
        ZStack {
            FinnVideoPlayerView(
                url: videoURL(for: state),
                loop: videoLoops(for: state),
                replayAfterSeconds: replayAfterSeconds(for: state),
                onDidPlayToEnd: nil
            )
            .aspectRatio(contentMode: .fit)
        }
        .blendMode(.screen)
    }
}

// MARK: - Finn 动画代理视图（伪透明 + 状态机）

struct FinnAnimationAgent: View {
    @ObservedObject var agentState: FinnAnimationAgentState
    /// 为 true 时，welcome/waveHand 播完后不切到 idle，停在最后一帧不消失
    var freezeAtEnd: Bool = false

    private var currentState: FinnState { agentState.currentState }

    var body: some View {
        ZStack {
            FinnVideoPlayerView(
                url: videoURL(for: currentState),
                loop: videoLoops(for: currentState),
                replayAfterSeconds: replayAfterSeconds(for: currentState),
                onDidPlayToEnd: (!freezeAtEnd && (currentState == .welcome || currentState == .waveHand)) ? {
                    if agentState.currentState == .welcome || agentState.currentState == .waveHand {
                        agentState.updateAgentState(to: .idle)
                    }
                } : nil
            )
            .aspectRatio(contentMode: .fit)
        }
        .blendMode(.screen)
    }
}

// MARK: - 外部调用接口说明

/*
 使用方式：

 1) 在父视图创建状态并传入：

     @StateObject private var finnAgentState = FinnAnimationAgentState(initialState: .welcome)

     var body: some View {
         ZStack {
             Color.finnBlack.ignoresSafeArea()
             FinnAnimationAgent(agentState: finnAgentState)
                 .frame(width: 200, height: 200)
         }
     }

 2) 在任意时机切换状态：

     finnAgentState.updateAgentState(to: .idle)      // 待机/呼吸
     finnAgentState.updateAgentState(to: .thinking)  // 发送消息、等待 AI 时
     finnAgentState.updateAgentState(to: .welcome)   // 欢迎（播完自动回 .idle）
 */

// MARK: - Demo 预览（欢迎 → 呼吸 → 沉思）

struct FinnAnimationAgentDemo: View {
    @StateObject private var agentState = FinnAnimationAgentState(initialState: .welcome)
    @State private var simulatedThinking = false

    var body: some View {
        ZStack {
            Color.finnBlack.ignoresSafeArea()

            VStack(spacing: 32) {
                Text("Finn 动画代理")
                    .font(.finnTitle)
                    .foregroundColor(.finnTextPrimary)

                ZStack {
                    FinnAnimationAgent(agentState: agentState)
                        .frame(width: 220, height: 220)
                }
                .frame(height: 240)

                VStack(spacing: 12) {
                    Text("当前状态: \(stateLabel)")
                        .font(.finnCaption)
                        .foregroundColor(.finnTextSecondary)

                    HStack(spacing: 12) {
                        Button("欢迎") {
                            agentState.updateAgentState(to: .welcome)
                        }
                        .finnSecondaryButton()

                        Button("呼吸态") {
                            agentState.updateAgentState(to: .idle)
                        }
                        .finnSecondaryButton()

                        Button(simulatedThinking ? "思考中…" : "模拟发送") {
                            simulatedThinking = true
                            agentState.updateAgentState(to: .thinking)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                                simulatedThinking = false
                                agentState.updateAgentState(to: .idle)
                            }
                        }
                        .finnPrimaryButton()
                    }
                }
            }
        }
    }

    private var stateLabel: String {
        switch agentState.currentState {
        case .welcome:  return "欢迎"
        case .waveHand: return "招手欢迎"
        case .idle:     return "待机/呼吸"
        case .thinking: return "沉思/计算"
        case .coffee:   return "喝咖啡"
        case .typing:   return "打字中"
        }
    }
}

#Preview("Finn 动画代理 Demo") {
    FinnAnimationAgentDemo()
}
