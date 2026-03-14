//
//  ContentView.swift
//  Finn
//
//  精明狐狸 Finn 的聊天式记账界面
//  高级暗黑 + Noir 质感
//

import SwiftUI
import Speech
import AVFoundation

// MARK: - MiniMax 测试（临时）

private let MINIMAX_API_KEY = "sk-api-cGBleH2vcS0ndaJFumggRrjJRfe88mPsxhzBcQl_hwHuq9R-1QM-d_UVe4AAAwq3MKYyLmExl6JO1ys0whYDrtN8wA3tA-CoNsvW0siE3ejrTa5mg0uKPVc"  // ⚠️ 替换这里
private let MINIMAX_GROUP_ID = "2026826833076429173"  // ⚠️ 替换这里

private func testMinimaxAPI(_ text: String) async {
    do {
        let url = URL(string: "https://api.minimax.chat/v1/text/chatcompletion_v2")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(MINIMAX_API_KEY)", forHTTPHeaderField: "Authorization")
        request.setValue(MINIMAX_GROUP_ID, forHTTPHeaderField: "GroupId")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "model": "abab6.5-chat",
            "messages": [
                [
                    "role": "system",
                    "content": "你是精明的狐狸记账助手 Finn。你只返回 JSON 格式的数据。"
                ],
                [
                    "role": "user",
                    "content": """
                    解析以下记账文本："\(text)"
                    
                    返回 JSON 格式：
                    {"amount": 数字, "category": "分类", "description": "描述", "type": "expense"}
                    
                    分类：餐饮、交通、住房、娱乐、购物、工资、其他
                    """
                ]
            ],
            "temperature": 0.1,
            "max_tokens": 200
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        print("\n📤 测试: \(text)")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = response as? HTTPURLResponse {
            print("状态码: \(httpResponse.statusCode)")
            
            if httpResponse.statusCode == 200 {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let choices = json["choices"] as? [[String: Any]],
                   let firstChoice = choices.first,
                   let message = firstChoice["message"] as? [String: Any],
                   let content = message["content"] as? String {
                    
                    print("✅ 返回: \(content)")
                }
            } else {
                if let errorString = String(data: data, encoding: .utf8) {
                    print("❌ 错误: \(errorString)")
                }
            }
        }
        
    } catch {
        print("❌ 异常: \(error)")
    }
}

struct ContentView: View {
    @EnvironmentObject var appData: AppData
    @State private var inputText = ""
    @State private var isLoading = false
    @FocusState private var isInputFocused: Bool
    @State private var isListening = false
    @State private var voiceInputError: String?
    @State private var showBetaLimitAlert = false
    @State private var currentGreetingLine: String?
    @StateObject private var finnChatAgentState = FinnAnimationAgentState(initialState: .coffee)

    private var messages: [Message] { appData.messages }
    
    /// Beta 测试期间：当日用户发送消息数（用于限制每日 20 次）
    private var todayUserMessageCount: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return appData.messages.filter { msg in
            msg.isFromUser && calendar.isDate(msg.timestamp, inSameDayAs: today)
        }.count
    }
    private var todayAmount: Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return appData.recordedTransactions
            .filter { $0.type == "expense" && calendar.isDate($0.date, inSameDayAs: today) }
            .reduce(0) { $0 + $1.amount }
    }
    // ⚠️ MiniMax API 凭证
    private let MINIMAX_API_KEY = "sk-api-cGBleH2vcS0ndaJFumggRrjJRfe88mPsxhzBcQl_hwHuq9R-1QM-d_UVe4AAAwq3MKYyLmExl6JO1ys0whYDrtN8wA3tA-CoNsvW0siE3ejrTa5mg0uKPVc"
    private let MINIMAX_GROUP_ID = "2026826833076429173"
    
    var body: some View {
        ZStack {
            Color.finnBlack
                .ignoresSafeArea()

            GeometryReader { geo in
                let topHeight = geo.size.height * 0.40
                let bottomHeight = geo.size.height * 0.60

                VStack(spacing: 0) {
                    // 上约 40%：Finn 形象区域，点击可收起键盘
                    FinnAnimationAgent(agentState: finnChatAgentState)
                        .frame(height: topHeight)
                        .scaleEffect(1.12)
                        .clipped()
                        .contentShape(Rectangle())
                        .onTapGesture {
                            isInputFocused = false
                        }

                    // 下约 58%：对话框放大一些
                    VStack(spacing: 0) {
                        topBar

                        if messages.isEmpty {
                            conversationEmptyPrompt
                        } else {
                            ScrollViewReader { proxy in
                                ScrollView {
                                    VStack(spacing: 16) {
                                        ForEach(messages) { message in
                                            MessageBubbleView(message: message, theme: appData.finnAvatarTheme)
                                                .id(message.id)
                                                .transition(.asymmetric(
                                                    insertion: .offset(y: 8).combined(with: .opacity),
                                                    removal: .opacity
                                                ))
                                        }
                                        if isLoading {
                                            loadingBubble
                                        }
                                    }
                                    .padding(.horizontal, .finnPaddingHorizontal)
                                    .padding(.vertical, 16)
                                }
                                .onChange(of: messages.count) { _, _ in
                                    scrollToBottom(with: proxy)
                                }
                                .onAppear {
                                    scrollToBottom(with: proxy, animated: false)
                                }
                            }
                        }

                        inputBar
                    }
                    .frame(height: bottomHeight)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .preferredColorScheme(.dark)
        .alert("语音输入", isPresented: Binding(get: { voiceInputError != nil }, set: { if !$0 { voiceInputError = nil } })) {
            Button("确定", role: .cancel) { voiceInputError = nil }
        } message: {
            if let msg = voiceInputError {
                Text(msg)
            }
        }
        .alert("提示", isPresented: $showBetaLimitAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text("Beta测试期间，每天的对话限制为20次。敬请谅解，期待Finn的正式上线！")
        }
        .onAppear {
            syncFinnChatState()
            Task {
                await testMinimaxAPI("午餐 25")
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                await testMinimaxAPI("打车 38")
            }
        }
        .onChange(of: isInputFocused) { _, _ in syncFinnChatState() }
        .onChange(of: isListening) { _, _ in syncFinnChatState() }
        .onChange(of: isLoading) { _, _ in syncFinnChatState() }
    }

    /// 输入中或等 AI → finntyping 循环；否则 → finncoffee（播一次停 3 秒再播）
    private func syncFinnChatState() {
        let useTyping = isInputFocused || isListening || isLoading
        finnChatAgentState.updateAgentState(to: useTyping ? .typing : .coffee)
    }

    /// 将聊天滚动到底部（最新一条消息）
    private func scrollToBottom(with proxy: ScrollViewProxy, animated: Bool = true) {
        guard let last = messages.last else { return }
        if animated {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        } else {
            proxy.scrollTo(last.id, anchor: .bottom)
        }
    }

    /// 打招呼页下方随机轮换的句子（包含主句 + 5～10 句变体）
    private static let greetingLines: [String] = [
        "你的钱，我替你看着。说吧。",
        "记清楚，花明白。说吧。",
        "账记清，心不慌。说吧。",
        "钱的事，我帮你记着。说吧。",
        "花多少记多少，说吧。",
        "一笔一笔记，心里有数。说吧。",
        "你的账，我来看。说吧。",
        "记好账，再花钱。说吧。",
        "钱怎么走的，我帮你记下。说吧。",
        "记下来，再聊。说吧。",
    ]
    
    /// 无消息时下方引导文案：主句 + 随机一句招呼（进入页面时选一次，轮流出现）
    private var conversationEmptyPrompt: some View {
        VStack(spacing: 12) {
            Spacer()
            Text("我是 Finn。")
                .font(.system(size: 16, weight: .regular))
                .foregroundColor(.finnTextSecondary)
            Text(currentGreetingLine ?? Self.greetingLines[0])
                .font(.system(size: 16, weight: .regular))
                .foregroundColor(.finnTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            if currentGreetingLine == nil {
                currentGreetingLine = Self.greetingLines.randomElement()
            }
        }
        .onChange(of: messages.isEmpty) { _, isEmpty in
            if isEmpty { currentGreetingLine = Self.greetingLines.randomElement() }
        }
    }
    
    // MARK: - 加载气泡
    
    private var loadingBubble: some View {
        HStack(alignment: .top, spacing: 8) {
            // Finn 头像（加载中）：沉思态 MP4
            FinnVideoExpressionView(state: .thinking)
                .frame(width: 56, height: 56)
                .offset(y: -4)
            
            HStack {
                FinnLoadingView()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.finnCard)
            .cornerRadius(16, corners: [.topLeft, .topRight, .bottomRight])
            .overlay(
                // 左侧橙色竖线
                HStack {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.finnOrange)
                        .frame(width: 2)
                    Spacer()
                }
            )
            
            Spacer()
        }
    }
    
    // MARK: - 顶部栏
    
    private var topBar: some View {
        HStack(spacing: 12) {
            // 清空历史（只清空页面对话，不清空记账数据）
            if !messages.isEmpty {
                Button {
                    appData.messages = []
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 16))
                        .foregroundColor(.finnTextWeak)
                }
                .buttonStyle(.plain)
            }
            
            Spacer()
            
            if !messages.isEmpty {
                // 今日总支出/收入合计
                Text(String(format: "¥%.2f", todayAmount))
                    .font(.finnAmount(15))
                    .foregroundColor(.finnTextPrimary)
            }
        }
        .padding(.horizontal, .finnPaddingHorizontal)
        .padding(.vertical, 12)
        .frame(height: 56)
        .background(Color.finnBlack)
    }
    
    // MARK: - 输入框
    
    private var inputBar: some View {
        VStack(spacing: 0) {
            // 顶部细线
            Rectangle()
                .fill(Color.finnBorder)
                .frame(height: 1)
            
            HStack(spacing: 12) {
                // 仅保留文本输入框与发送按钮，已取消语音输入按钮
                TextField("", text: $inputText, prompt: Text("").foregroundColor(Color(hex: "3A3A3A")))
                    .font(.finnBody)
                    .foregroundColor(.finnTextPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color(hex: "1A1A1A"))
                    .cornerRadius(.finnButtonRadius)
                    .overlay(
                        RoundedRectangle(cornerRadius: .finnButtonRadius)
                            .stroke(Color(hex: "333333"), lineWidth: 1)
                    )
                    .focused($isInputFocused)
                
                // 发送按钮（44x44px，动画）
                AnimatedSendButton(isEnabled: !inputText.isEmpty) {
                    sendMessage()
                }
            }
            .padding(.horizontal, .finnPaddingHorizontal)
            .padding(.vertical, 12)
            .background(Color.finnCard)
        }
    }
    
    // MARK: - 语音输入
    
    private func startVoiceInput() {
        Task {
            await runVoiceInput()
        }
    }
    
    private func runVoiceInput() async {
        let status = SFSpeechRecognizer.authorizationStatus()
        switch status {
        case .notDetermined:
            await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                SFSpeechRecognizer.requestAuthorization { newStatus in
                    Task { @MainActor in
                        if newStatus == .authorized {
                            cont.resume()
                        } else {
                            voiceInputError = "未获得麦克风权限"
                            cont.resume()
                        }
                    }
                }
            }
        case .denied:
            voiceInputError = "请在设置中允许麦克风与语音识别"
            return
        case .restricted:
            voiceInputError = "语音识别不可用"
            return
        case .authorized:
            break
        @unknown default:
            return
        }
        
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh_CN")), recognizer.isAvailable else {
            voiceInputError = "当前语言识别不可用"
            return
        }
        
        await MainActor.run { isListening = true }
        defer { Task { @MainActor in isListening = false } }
        
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            await MainActor.run { voiceInputError = "无法使用麦克风" }
            return
        }
        
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = false
        
        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        
        do {
            engine.prepare()
            try engine.start()
        } catch {
            await MainActor.run { voiceInputError = "无法启动录音" }
            return
        }
        
        final class OneShot {
            var cont: CheckedContinuation<(SFSpeechRecognitionResult?, Error?), Never>?
            func resume(result: SFSpeechRecognitionResult?, error: Error?) {
                guard let c = cont else { return }
                cont = nil
                c.resume(returning: (result, error))
            }
        }
        let oneShot = OneShot()
        let (result, recognitionError): (SFSpeechRecognitionResult?, Error?) = await withCheckedContinuation { cont in
            oneShot.cont = cont
            recognizer.recognitionTask(with: request) { result, error in
                if let r = result, r.isFinal {
                    oneShot.resume(result: r, error: nil)
                } else if let e = error {
                    oneShot.resume(result: nil, error: e)
                }
            }
            Task {
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                oneShot.resume(result: nil, error: nil)
            }
        }
        
        engine.stop()
        inputNode.removeTap(onBus: 0)
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
        
        if let result = result {
            let transcript = result.bestTranscription.formattedString
            if !transcript.isEmpty {
                await MainActor.run {
                    inputText = transcript
                    isInputFocused = true
                }
            }
        } else if recognitionError != nil {
            await MainActor.run { voiceInputError = "识别失败，请重试" }
        }
    }
    
    // MARK: - MiniMax API 调用（使用 Finn 共同成长型首席财务管家 Prompt，带对话上下文）
    
    /// 最近几轮对话最多取 10 条（5 轮），用于理解「15」是补充金额等
    private static let maxContextMessages = 10

    /// 根据 MiniMax 返回的匹配条件在流水里找到对应的一笔（支出优先，按时间倒序）
    private func findTransaction(matchRecent: Bool?, matchCategory: String?, matchAmount: Double?, matchDaysAgo: Int?) -> RecordedTransaction? {
        let cal = Calendar.current
        let now = Date()
        var list = appData.recordedTransactions.filter { $0.type == "expense" }
        if let days = matchDaysAgo {
            let targetDay = cal.date(byAdding: .day, value: -days, to: now) ?? now
            list = list.filter { cal.isDate($0.date, inSameDayAs: targetDay) }
        }
        if let cat = matchCategory, !cat.isEmpty {
            // 兼容「购物」的子分类：电子数码 / 生鲜水果
            if cat == "购物" {
                list = list.filter { $0.category == "购物" || $0.category == "电子数码" || $0.category == "生鲜水果" }
            } else {
                list = list.filter { $0.category == cat }
            }
        }
        if let amt = matchAmount, amt > 0 {
            list = list.filter { abs($0.amount - amt) < 0.01 }
        }
        list.sort { $0.date > $1.date }
        if matchRecent == true {
            return list.first
        }
        return list.first
    }
    
    /// 从用户文本中提取第一个数字（支持整数/小数），用于 modify 兜底
    private func extractFirstNumber(from text: String) -> Double? {
        let pattern = #"(\d+(\.\d+)?)"#
        guard let r = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let m = r.firstMatch(in: text, range: range),
              let rr = Range(m.range(at: 1), in: text) else { return nil }
        return Double(String(text[rr]))
    }

    /// 当月分析数据（与分析页一致）：支出笔数、支出总额、收入总额
    private func currentMonthStats() -> (expenseCount: Int, expenseTotal: Double, incomeTotal: Double) {
        let cal = Calendar.current
        let now = Date()
        let expenses = appData.recordedTransactions.filter { $0.type == "expense" && cal.isDate($0.date, equalTo: now, toGranularity: .month) }
        let incomes = appData.recordedTransactions.filter { $0.type == "income" && cal.isDate($0.date, equalTo: now, toGranularity: .month) }
        let expenseTotal = expenses.reduce(0) { $0 + $1.amount }
        let incomeTotal = incomes.reduce(0) { $0 + $1.amount }
        return (expenses.count, expenseTotal, incomeTotal)
    }

    private func parseWithMinimax(_ text: String, conversationContext: [(isUser: Bool, content: String)]? = nil, monthlyStats: (expenseCount: Int, expenseTotal: Double, incomeTotal: Double)? = nil) async throws -> FinnParseResponse {
        let url = URL(string: "https://api.minimax.chat/v1/text/chatcompletion_v2")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(MINIMAX_API_KEY)", forHTTPHeaderField: "Authorization")
        request.setValue(MINIMAX_GROUP_ID, forHTTPHeaderField: "GroupId")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let savingsGoal: (amount: Double, note: String)? = appData.savingsGoalAmount > 0 ? (appData.savingsGoalAmount, appData.savingsGoalNote) : nil
        let userContent = FinnPrompt.userPrompt(for: text, conversationContext: conversationContext, monthlyStats: monthlyStats, savingsGoal: savingsGoal)
        let body: [String: Any] = [
            "model": "abab6.5-chat",
            "messages": [
                ["role": "system", "content": FinnPrompt.system],
                ["role": "user", "content": userContent]
            ],
            "temperature": 0.1,
            "max_tokens": 350
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw MinimaxError.apiError(statusCode: (response as? HTTPURLResponse)?.statusCode ?? 0, message: String(data: data, encoding: .utf8) ?? "Unknown error")
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw MinimaxError.emptyResponse
        }
        
        let jsonString: String
        if let start = content.firstIndex(of: "{"), let end = content.lastIndex(of: "}") {
            jsonString = String(content[start...end])
        } else {
            jsonString = content
        }
        
        guard let jsonData = jsonString.data(using: .utf8) else { throw MinimaxError.invalidJSON }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        // 先尝试新格式（emotion_code + response + insight）；失败则按旧格式（仅 amount/category/description/type）解析，兼容收入类如「奖金 5000」
        if let parsed = try? decoder.decode(FinnParseResponse.self, from: jsonData) {
            return parsed
        }
        let legacy = try decoder.decode(ParsedTransaction.self, from: jsonData)
        return FinnParseResponse.from(parsed: legacy)
    }
    
    /// emotion_code 0→normal, 1→calculating, 2→shocked(警觉), 3→impressed(认可)
    private func finnExpression(from emotionCode: Int) -> FinnExpression {
        switch emotionCode {
        case 1: return .calculating
        case 2: return .shocked
        case 3: return .impressed
        default: return .normal
        }
    }
    
    private func getCategoryIcon(_ category: String) -> String {
        switch category {
        case "餐饮": return "🍜"
        case "咖啡饮料": return "☕"
        case "交通": return "🚇"
        case "住房": return "🏠"
        case "娱乐": return "🎮"
        case "购物": return "🛒"
        case "电子数码": return "💻"
        case "生鲜水果": return "🍎"
        case "医疗": return "💊"
        case "教育": return "📚"
        case "工资": return "💰"
        default: return "📦"
        }
    }

    /// 普通记账（开支）时 Finn 的简短评论，10 字以内，符合精明克制的个性；句式要多样，避免连续几条雷同
    private func finnCommentForExpense(category: String, amount: Double) -> String {
        let byCategory: [String: [String]] = [
            "餐饮": ["吃好记清就行。", "小钱记清，不慌。", "记下了，有数。", "饭钱记一笔。", "入账。"],
            "咖啡饮料": ["记好了。", "喝多少记多少。", "记一笔。", "入账。"],
            "交通": ["出行有数，挺好。", "路费记一笔。", "通勤成本门儿清。", "记下了。"],
            "住房": ["大项记好，心里稳。", "房租记下。", "固定支出记牢。", "入账。"],
            "娱乐": ["花在开心上，值。", "娱乐有度，记着。", "玩归玩，账要清。", "记好了。"],
            "购物": ["买都买了，记好。", "记一笔，不糊涂。", "理性消费，记下。", "入账。"],
            "电子数码": ["数码归数码，账归账。", "电子产品记清楚。", "记下了。", "入账。"],
            "生鲜水果": ["新鲜也要记清。", "生鲜一笔，心里有数。", "记下了。", "入账。"],
            "医疗": ["健康优先，记好。", "该花的记清楚。", "医疗支出记下。", "记下了。"],
            "教育": ["投资自己，值得。", "学习开支记好。", "教育投入记清。", "记好了。"],
            "其他": ["记下了，有数。", "小笔支出门儿清。", "记好账，不糊涂。", "入账。", "记一笔。"]
        ]
        let list = byCategory[category] ?? byCategory["其他"]!
        return list.randomElement() ?? "记下了，有数。"
    }
    
    // MARK: - 发送消息（✅ 使用 MiniMax API）
    
    private func sendMessage() {
        print("\n========================================")
        print("🚀 sendMessage() 被调用")
        
        guard !inputText.isEmpty else {
            print("⚠️ 输入为空，返回")
            return
        }
        
        // Beta 测试期间：每日对话上限 20 次
        if todayUserMessageCount >= 20 {
            showBetaLimitAlert = true
            return
        }
        
        let userInput = inputText
        print("📝 用户输入: [\(userInput)]")
        
        // 添加用户消息（持久化到历史）
        withAnimation(.easeOut(duration: 0.2)) {
            let userMessage = Message(
                id: UUID(),
                content: userInput,
                isFromUser: true,
                timestamp: Date(),
                tags: [],
                insight: nil,
                finnComment: nil,
                finnExpression: nil
            )
            appData.addMessage(userMessage)
            print("✅ 用户消息已添加")
        }
        
        inputText = ""
        isLoading = true
        print("⏳ 开始加载...")
        
        // ✅ 调用 MiniMax API
        Task {
            print("🔵 Task 开始执行")
            do {
                print("🤖 调用 MiniMax API 解析: [\(userInput)]")
                
                let recent = Array(appData.messages.dropLast().suffix(Self.maxContextMessages))
                let context: [(isUser: Bool, content: String)]? = recent.isEmpty ? nil : recent.map { (isUser: $0.isFromUser, content: $0.content) }
                if let ctx = context {
                    print("📎 附带 \(ctx.count) 条对话上下文")
                }
                let stats = currentMonthStats()
                let monthlyStats: (expenseCount: Int, expenseTotal: Double, incomeTotal: Double)? = (stats.expenseCount > 0 || stats.incomeTotal > 0) ? stats : nil
                let parsed = try await parseWithMinimax(userInput, conversationContext: context, monthlyStats: monthlyStats)
                
                print("✨ 解析成功: 金额=\(parsed.amount), 分类=\(parsed.category), emotion=\(parsed.emotionCode), growth=\(parsed.growthPoints)")
                
                // 2. 生成 Finn 回复（使用 AI 返回的 response / insight / emotion_code）
                await MainActor.run {
                    withAnimation(.easeOut(duration: 0.2)) {
                        isLoading = false
                        
                        let cmd = (parsed.command ?? "record").lowercased()
                        
                        // 预算设置：不记账，只更新 AppData 并回复确认
                        if cmd == "set_budget" {
                            let rawAmount = parsed.budgetAmount ?? parsed.amount
                            let amount = max(0, rawAmount)
                            let periodString = (parsed.budgetPeriod ?? "").lowercased()
                            let period: BudgetPeriod = (periodString == "week") ? .week : .month
                            if amount > 0 {
                                appData.setBudget(amount: amount, period: period)
                            } else {
                                appData.setBudget(amount: 0, period: .none)
                            }
                            let replyText: String
                            if amount > 0 {
                                let title = period == .week ? "本周" : "本月"
                                replyText = String(format: "%@预算设为 ¥%.0f。超了我会用数字提醒你。", title, amount)
                            } else {
                                replyText = "预算先关掉了。想重新设随时跟我说。"
                            }
                            let msg = Message(
                                id: UUID(),
                                content: replyText,
                                isFromUser: false,
                                timestamp: Date(),
                                tags: [],
                                insight: parsed.insight.isEmpty ? nil : parsed.insight,
                                finnComment: nil,
                                finnExpression: .normal
                            )
                            appData.addMessage(msg)
                            return
                        }
                        
                        if cmd == "modify" || cmd == "delete" {
                            let found = findTransaction(
                                matchRecent: parsed.matchRecent,
                                matchCategory: parsed.matchCategory,
                                matchAmount: parsed.matchAmount,
                                matchDaysAgo: parsed.matchDaysAgo
                            )
                            if let t = found {
                                if cmd == "modify" {
                                    // 兜底：模型偶尔会漏填 new_amount，但用户输入里往往有明确数字（如「错了应该是300」）
                                    let extractedAmt = extractFirstNumber(from: userInput)
                                    let newAmt = parsed.newAmount ?? extractedAmt ?? t.amount
                                    let newCat = parsed.newCategory ?? t.category
                                    appData.updateTransaction(id: t.id, amount: newAmt, category: newCat)
                                } else {
                                    appData.removeTransaction(id: t.id)
                                }
                                let replyContent = parsed.response.isEmpty ? (cmd == "modify" ? "改好了。" : "删掉了。") : parsed.response
                                let msg = Message(
                                    id: UUID(),
                                    content: replyContent,
                                    isFromUser: false,
                                    timestamp: Date(),
                                    tags: [],
                                    insight: nil,
                                    finnComment: nil,
                                    finnExpression: .normal
                                )
                                appData.addMessage(msg)
                            } else {
                                let msg = Message(
                                    id: UUID(),
                                    content: parsed.response.isEmpty ? "没找到那笔，再说清楚点？" : parsed.response,
                                    isFromUser: false,
                                    timestamp: Date(),
                                    tags: [],
                                    insight: nil,
                                    finnComment: nil,
                                    finnExpression: .judging
                                )
                                appData.addMessage(msg)
                            }
                            return
                        }
                        
                        // 金额未明确或非记账对话：展示 MiniMax 返回的 response
                        if parsed.amount <= 0 {
                            let replyText = parsed.response.isEmpty ? "……多少钱？" : parsed.response
                            let askMessage = Message(
                                id: UUID(),
                                content: replyText,
                                isFromUser: false,
                                timestamp: Date(),
                                tags: [],
                                insight: nil,
                                finnComment: nil,
                                finnExpression: .judging
                            )
                            appData.addMessage(askMessage)
                            return
                        }
                        
                        let tx = parsed.toParsedTransaction()
                        let categoryIcon = getCategoryIcon(parsed.category)
                        // 仅「已发生」时展示金额/分类标签；「想买」等意向只展示回复与洞察
                        let tags: [MessageTag] = parsed.record ? [
                            MessageTag(
                                type: .amount,
                                text: String(format: tx.type == .income ? "+¥%.2f" : "-¥%.2f", parsed.amount)
                            ),
                            MessageTag(
                                type: .category,
                                text: "\(categoryIcon) \(parsed.category)",
                                color: .orange
                            ),
                            MessageTag(type: .mood, text: "日常")
                        ] : []
                        
                        let finnComment: String? = (parsed.record && (parsed.type == "expense")) ? finnCommentForExpense(category: parsed.category, amount: parsed.amount) : nil
                        let finnReply = Message(
                            id: UUID(),
                            content: parsed.response,
                            isFromUser: false,
                            timestamp: Date(),
                            tags: tags,
                            insight: parsed.insight.isEmpty ? nil : parsed.insight,
                            finnComment: finnComment,
                            finnExpression: finnExpression(from: parsed.emotionCode)
                        )
                        appData.addMessage(finnReply)
                        // 仅当「已发生」时同步到分析页；备注用用户输入的重要信息（截取前 200 字）
                        if parsed.record {
                            let noteText = String(userInput.prefix(200)).trimmingCharacters(in: .whitespacesAndNewlines)
                            appData.addTransaction(
                                amount: parsed.amount,
                                category: parsed.category,
                                description: tx.description,
                                type: tx.type.rawValue,
                                date: Date(),
                                note: noteText.isEmpty ? nil : noteText
                            )
                            print("✅ Finn 回复已添加，已同步到分析并记录备注")
                        } else {
                            print("✅ Finn 回复已添加（仅意向，未记流水）")
                        }
                    }
                }
                
            } catch {
                print("❌ API 调用失败: \(error)")
                
                // 错误处理
                await MainActor.run {
                    isLoading = false
                    
                    let errorMessage = Message(
                        id: UUID(),
                        content: "抱歉，我没理解。能再说一遍吗？",
                        isFromUser: false,
                        timestamp: Date(),
                        tags: [],
                        insight: nil,
                        finnComment: nil,
                        finnExpression: .judging
                    )
                    appData.addMessage(errorMessage)
                }
            }
        }
        print("========================================\n")
    }
}

// MARK: - 消息气泡视图

struct MessageBubbleView: View {
    let message: Message
    var theme: FinnAvatarTheme = .orange
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if message.isFromUser {
                Spacer()
                userBubble
            } else {
                finnBubble
                Spacer()
            }
        }
    }
    
    // 用户气泡（右侧）
    private var userBubble: some View {
        Text(message.content)
            .font(.system(size: 16))
            .foregroundColor(Color(hex: "B0A898"))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.finnHighlight)
            .cornerRadius(16, corners: [.topLeft, .topRight, .bottomLeft])
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(hex: "333333"), lineWidth: 0.5)
            )
            .frame(maxWidth: 320, alignment: .trailing)
    }
    
    // Finn 气泡（左侧）
    private var finnBubble: some View {
        HStack(alignment: .top, spacing: 8) {
            // Finn 头像：idle / thinking 对应 MP4（.calculating → 沉思，其余 → 待机）
            if message.finnExpression != nil {
                FinnVideoExpressionView(
                    state: message.finnExpression == .calculating ? .thinking : .idle
                )
                .frame(width: 56, height: 56)
                .offset(y: -4)
                .finnAppearPop()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                // 气泡内容
                Text(message.content)
                    .font(.system(size: 16))
                    .foregroundColor(.finnTextPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.finnCard)
                    .cornerRadius(16, corners: [.topLeft, .topRight, .bottomRight])
                    .overlay(
                        // 左侧橙色竖线
                        HStack {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.finnOrange)
                                .frame(width: 2)
                            Spacer()
                        }
                    )
                
                // 标签行（记账时显示金额、分类等）
                if !message.tags.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(message.tags) { tag in
                            tagView(tag)
                        }
                    }
                }
                
                // 消费习惯分析（2～3 句，符合 Finn 性格）
                if let insight = message.insight, !insight.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Text("💡")
                            .font(.system(size: 14))
                        Text(insight)
                            .font(.system(size: 13))
                            .foregroundColor(Color(hex: "C49A3C"))
                            .lineSpacing(4)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.finnOrange.opacity(0.08))
                    .cornerRadius(8)
                }
                
                // Finn 简短点评（10 字以内）
                if let comment = message.finnComment, !comment.isEmpty {
                    Text(comment)
                        .font(.system(size: 13))
                        .foregroundColor(Color(hex: "888888"))
                }
            }
            .frame(maxWidth: 320, alignment: .leading)
        }
    }
    
    // 标签视图
    private func tagView(_ tag: MessageTag) -> some View {
        Text(tag.text)
            .font(.system(size: 14, weight: .medium))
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
    
    // Insight 视图
    private func insightView(_ text: String) -> some View {
        HStack(spacing: 8) {
            Text("💡")
                .font(.system(size: 14))
            
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "C49A3C"))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.finnOrange.opacity(0.08))
        .cornerRadius(8)
        .overlay(
            HStack {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.finnOrange.opacity(0.4))
                    .frame(width: 3)
                Spacer()
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.finnOrange.opacity(0.2), lineWidth: 0.5)
        )
    }
}

// MARK: - 数据模型（ParsedTransaction、MinimaxError 见 MinimaxService.swift）

struct Message: Identifiable, Codable {
    let id: UUID
    let content: String
    let isFromUser: Bool
    let timestamp: Date
    let tags: [MessageTag]
    let insight: String?
    /// 普通记账时 Finn 的简短评论（10 字以内，符合 Finn 个性）
    let finnComment: String?
    let finnExpression: FinnExpression?

    init(id: UUID, content: String, isFromUser: Bool, timestamp: Date, tags: [MessageTag], insight: String?, finnComment: String? = nil, finnExpression: FinnExpression?) {
        self.id = id
        self.content = content
        self.isFromUser = isFromUser
        self.timestamp = timestamp
        self.tags = tags
        self.insight = insight
        self.finnComment = finnComment
        self.finnExpression = finnExpression
    }

    enum CodingKeys: String, CodingKey {
        case id, content, isFromUser, timestamp, tags, insight, finnExpression
        case finnComment = "finn_comment"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        content = try c.decode(String.self, forKey: .content)
        isFromUser = try c.decode(Bool.self, forKey: .isFromUser)
        timestamp = try c.decode(Date.self, forKey: .timestamp)
        tags = try c.decode([MessageTag].self, forKey: .tags)
        insight = try c.decodeIfPresent(String.self, forKey: .insight)
        finnComment = try c.decodeIfPresent(String.self, forKey: .finnComment)
        finnExpression = try c.decodeIfPresent(FinnExpression.self, forKey: .finnExpression)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(content, forKey: .content)
        try c.encode(isFromUser, forKey: .isFromUser)
        try c.encode(timestamp, forKey: .timestamp)
        try c.encode(tags, forKey: .tags)
        try c.encodeIfPresent(insight, forKey: .insight)
        try c.encodeIfPresent(finnComment, forKey: .finnComment)
        try c.encodeIfPresent(finnExpression, forKey: .finnExpression)
    }
}

struct MessageTag: Identifiable, Codable {
    let id: UUID
    let type: TagType
    let text: String
    let color: TagColor?
    
    init(id: UUID = UUID(), type: TagType, text: String, color: TagColor? = nil) {
        self.id = id
        self.type = type
        self.text = text
        self.color = color
    }
    
    enum TagType: String, Codable {
        case amount
        case category
        case mood
    }
    
    enum TagColor: String, Codable {
        case orange
        case blue
        case green
    }
}

// MARK: - 示例数据

extension Message {
    static let sampleMessages: [Message] = [
        Message(
            id: UUID(),
            content: "早上好！昨天你花了 ¥263.50，记了 5 笔。继续保持记账习惯。",
            isFromUser: false,
            timestamp: Date().addingTimeInterval(-3600),
            tags: [],
            insight: nil,
            finnComment: nil,
            finnExpression: .normal
        ),
        Message(
            id: UUID(),
            content: "午餐 25",
            isFromUser: true,
            timestamp: Date().addingTimeInterval(-1800),
            tags: [],
            insight: nil,
            finnComment: nil,
            finnExpression: nil
        ),
        Message(
            id: UUID(),
            content: "已记录。午餐 25 元，分类为餐饮。",
            isFromUser: false,
            timestamp: Date().addingTimeInterval(-1790),
            tags: [
                MessageTag(type: .amount, text: "-¥25.00"),
                MessageTag(type: .category, text: "🍜 餐饮", color: .orange),
                MessageTag(type: .mood, text: "日常")
            ],
            insight: "本周餐饮已花费 ¥180，接近预算上限",
            finnComment: "记下了，有数。",
            finnExpression: .calculating
        ),
        Message(
            id: UUID(),
            content: "收到工资 8500",
            isFromUser: true,
            timestamp: Date().addingTimeInterval(-900),
            tags: [],
            insight: nil,
            finnComment: nil,
            finnExpression: nil
        ),
        Message(
            id: UUID(),
            content: "恭喜！工资到账 8500 元。本月净收入已达 ¥5260。",
            isFromUser: false,
            timestamp: Date().addingTimeInterval(-890),
            tags: [
                MessageTag(type: .amount, text: "+¥8500.00"),
                MessageTag(type: .category, text: "💰 工资", color: .green),
                MessageTag(type: .mood, text: "开心")
            ],
            insight: "你的储蓄率为 61.8%，超过 85% 的用户",
            finnComment: nil,
            finnExpression: .impressed
        )
    ]
}

// MARK: - 圆角扩展

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - 预览

#Preview {
    ContentView()
        .environmentObject(AppData())
}
