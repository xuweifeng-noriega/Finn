//
//  AppData.swift
//  Finn
//
//  全局数据：对话记录 + 记账流水，持久化并供分析页使用
//

import Foundation
import Combine
import SwiftUI

/// 预算周期
enum BudgetPeriod: String, Codable {
    case none
    case week
    case month
}

/// 单条记账记录（来自对话解析）
struct RecordedTransaction: Codable, Identifiable {
    let id: UUID
    let amount: Double
    let category: String
    let description: String
    let type: String  // "expense" / "income"
    let date: Date
    let note: String?    // 重要备注，例如本次洞察或关键信息
    
    init(
        id: UUID = UUID(),
        amount: Double,
        category: String,
        description: String,
        type: String,
        date: Date = Date(),
        note: String? = nil
    ) {
        self.id = id
        self.amount = amount
        self.category = category
        self.description = description
        self.type = type
        self.date = date
        self.note = note
    }
}

private let avatarThemeKey = "Finn.avatarTheme"
private let currentUsernameKey = "Finn.currentUsername"
private let usernamesKey = "Finn.usernames"
private let passwordsKey = "Finn.passwords"
private let currencyCodeKey = "Finn.currencyCode"
private let authTokenKey = "Finn.authToken"

/// 全局应用数据：按用户分类管理对话与流水
final class AppData: ObservableObject {
    private let messagesKeyPrefix = "Finn.messages."
    private let transactionsKeyPrefix = "Finn.transactions."
    private let budgetAmountKeyPrefix = "Finn.budget.amount."
    private let budgetPeriodKeyPrefix = "Finn.budget.period."
    private let savingsGoalAmountKeyPrefix = "Finn.savingsGoal.amount."
    private let savingsGoalNoteKeyPrefix = "Finn.savingsGoal.note."
    
    /// 当前登录用户名，nil 表示未登录
    @Published var currentUsername: String? = nil {
        didSet {
            UserDefaults.standard.set(currentUsername, forKey: currentUsernameKey)
            if currentUsername != nil { loadCurrentUserData() }
        }
    }
    
    /// 已注册用户名列表（邮箱）
    @Published var usernames: [String] = [] {
        didSet { UserDefaults.standard.set(usernames, forKey: usernamesKey) }
    }

    /// 邮箱 -> 密码（本地存储，生产环境建议改用 Keychain + 哈希）
    private var passwords: [String: String] {
        get {
            guard let data = UserDefaults.standard.data(forKey: passwordsKey),
                  let dict = try? JSONDecoder().decode([String: String].self, from: data) else {
                return [:]
            }
            return dict
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            UserDefaults.standard.set(data, forKey: passwordsKey)
        }
    }
    
    @Published var finnAvatarTheme: FinnAvatarTheme = .orange {
        didSet { UserDefaults.standard.set(finnAvatarTheme.rawValue, forKey: avatarThemeKey) }
    }
    
    @Published var messages: [Message] = [] {
        didSet { saveMessages() }
    }
    
    @Published var recordedTransactions: [RecordedTransaction] = [] {
        didSet { saveTransactions() }
    }
    
    /// 当前预算金额（按 budgetPeriod 解释），0 表示未设置
    @Published var budgetAmount: Double = 0 {
        didSet { saveBudget() }
    }
    
    /// 当前预算周期：无 / 周度 / 月度
    @Published var budgetPeriod: BudgetPeriod = .none {
        didSet { saveBudget() }
    }
    
    /// 储蓄目标金额，0 表示未设置
    @Published var savingsGoalAmount: Double = 0 {
        didSet { saveSavingsGoal() }
    }
    
    /// 储蓄目标描述（如「年底」「今年」），用于 Finn 提醒时更自然
    @Published var savingsGoalNote: String = "" {
        didSet { saveSavingsGoal() }
    }
    
    @Published var authError: String? = nil
    
    /// 后端登录成功后下发的 JWT，后续鉴权请求需在 Header 带 Authorization: Bearer &lt;token&gt;
    @Published var authToken: String? = nil {
        didSet {
            if let t = authToken {
                UserDefaults.standard.set(t, forKey: authTokenKey)
            } else {
                UserDefaults.standard.removeObject(forKey: authTokenKey)
            }
        }
    }
    
    /// 默认货币代码（CNY / USD / EUR 等），用于展示与记账
    @Published var currencyCode: String = "CNY" {
        didSet {
            UserDefaults.standard.set(currencyCode, forKey: currencyCodeKey)
        }
    }

    init() {
        if let raw = UserDefaults.standard.string(forKey: avatarThemeKey),
           let theme = FinnAvatarTheme(rawValue: raw) {
            finnAvatarTheme = theme
        }
        usernames = UserDefaults.standard.stringArray(forKey: usernamesKey) ?? []
        currentUsername = UserDefaults.standard.string(forKey: currentUsernameKey)
        currencyCode = UserDefaults.standard.string(forKey: currencyCodeKey) ?? "CNY"
        authToken = UserDefaults.standard.string(forKey: authTokenKey)
        if currentUsername != nil {
            loadCurrentUserData()
        }
    }
    
    /// 注册：调用后端 POST /auth/register，成功后保存 token 并登录
    func register(username: String, password: String) async -> Bool {
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let pwd = password.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            await MainActor.run { authError = "请输入邮箱" }
            return false
        }
        guard !pwd.isEmpty else {
            await MainActor.run { authError = "请设置密码" }
            return false
        }
        await MainActor.run { authError = nil }
        do {
            let response = try await AuthService.register(email: name, password: pwd)
            await MainActor.run {
                authToken = response.token
                currentUsername = response.user?.email ?? name
                if !usernames.contains(name) { usernames.append(name) }
                var stored = passwords
                stored[name] = pwd
                passwords = stored
                messages = []
                recordedTransactions = []
            }
            return true
        } catch {
            await MainActor.run {
                authError = error.localizedDescription
            }
            return false
        }
    }

    /// 登录：调用后端 POST /auth/login，成功后保存 token
    func login(username: String, password: String) async -> Bool {
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let pwd = password.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            await MainActor.run { authError = "请输入邮箱" }
            return false
        }
        guard !pwd.isEmpty else {
            await MainActor.run { authError = "请输入密码" }
            return false
        }
        await MainActor.run { authError = nil }
        do {
            let response = try await AuthService.login(email: name, password: pwd)
            await MainActor.run {
                authToken = response.token
                currentUsername = response.user?.email ?? name
                loadCurrentUserData()
            }
            return true
        } catch {
            await MainActor.run {
                authError = error.localizedDescription
            }
            return false
        }
    }
    
    /// 登出（清空当前用户与 token，不删本地缓存数据）
    func logout() {
        authToken = nil
        currentUsername = nil
        messages = []
        recordedTransactions = []
        budgetAmount = 0
        budgetPeriod = .none
        savingsGoalAmount = 0
        savingsGoalNote = ""
    }
    
    func addMessage(_ message: Message) {
        messages.append(message)
    }
    
    func addTransaction(amount: Double, category: String, description: String, type: String, date: Date = Date(), note: String? = nil) {
        let newTx = RecordedTransaction(
            amount: amount,
            category: category,
            description: description,
            type: type,
            date: date,
            note: note
        )
        recordedTransactions = recordedTransactions + [newTx]
    }
    
    func removeTransaction(id: UUID) {
        recordedTransactions = recordedTransactions.filter { $0.id != id }
    }
    
    /// 根据 id 更新某笔记录的金额、分类或描述（nil 表示不修改该字段）
    func updateTransaction(id: UUID, amount: Double? = nil, category: String? = nil, description: String? = nil) {
        guard let index = recordedTransactions.firstIndex(where: { $0.id == id }) else { return }
        let t = recordedTransactions[index]
        let updated = RecordedTransaction(
            id: t.id,
            amount: amount ?? t.amount,
            category: category ?? t.category,
            description: description ?? t.description,
            type: t.type,
            date: t.date,
            note: t.note
        )
        var copy = recordedTransactions
        copy[index] = updated
        recordedTransactions = copy
    }
    
    /// 设置预算（amount 为正数时生效，否则视为关闭预算）
    func setBudget(amount: Double, period: BudgetPeriod) {
        if amount <= 0 {
            budgetAmount = 0
            budgetPeriod = .none
        } else {
            budgetAmount = amount
            budgetPeriod = period
        }
    }
    
    /// 设置储蓄目标（amount 为正数时生效，note 如「年底」「今年」可为空）
    func setSavingsGoal(amount: Double, note: String = "") {
        if amount <= 0 {
            savingsGoalAmount = 0
            savingsGoalNote = ""
        } else {
            savingsGoalAmount = amount
            savingsGoalNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
    
    // MARK: - 按用户持久化
    
    private func loadCurrentUserData() {
        guard let user = currentUsername else { return }
        loadMessages(user: user)
        loadTransactions(user: user)
        loadBudget(user: user)
        loadSavingsGoal(user: user)
    }
    
    private func loadMessages(user: String) {
        // 退出 app 后再次打开不恢复上次对话，始终从空对话框开始
        messages = []
    }
    
    private func saveMessages() {
        guard let user = currentUsername else { return }
        let key = messagesKeyPrefix + user
        guard let data = try? JSONEncoder().encode(messages) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
    
    private func loadTransactions(user: String) {
        let key = transactionsKeyPrefix + user
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([RecordedTransaction].self, from: data) else {
            recordedTransactions = []
            return
        }
        recordedTransactions = decoded
    }
    
    private func saveTransactions() {
        guard let user = currentUsername else { return }
        let key = transactionsKeyPrefix + user
        guard let data = try? JSONEncoder().encode(recordedTransactions) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
    
    private func loadBudget(user: String) {
        let amountKey = budgetAmountKeyPrefix + user
        let periodKey = budgetPeriodKeyPrefix + user
        let storedAmount = UserDefaults.standard.object(forKey: amountKey) as? Double ?? 0
        budgetAmount = storedAmount
        if let raw = UserDefaults.standard.string(forKey: periodKey),
           let period = BudgetPeriod(rawValue: raw) {
            budgetPeriod = period
        } else {
            budgetPeriod = .none
        }
    }
    
    private func saveBudget() {
        guard let user = currentUsername else { return }
        let amountKey = budgetAmountKeyPrefix + user
        let periodKey = budgetPeriodKeyPrefix + user
        if budgetPeriod == .none || budgetAmount <= 0 {
            UserDefaults.standard.removeObject(forKey: amountKey)
            UserDefaults.standard.removeObject(forKey: periodKey)
        } else {
            UserDefaults.standard.set(budgetAmount, forKey: amountKey)
            UserDefaults.standard.set(budgetPeriod.rawValue, forKey: periodKey)
        }
    }
    
    private func loadSavingsGoal(user: String) {
        let amountKey = savingsGoalAmountKeyPrefix + user
        let noteKey = savingsGoalNoteKeyPrefix + user
        savingsGoalAmount = UserDefaults.standard.object(forKey: amountKey) as? Double ?? 0
        savingsGoalNote = UserDefaults.standard.string(forKey: noteKey) ?? ""
    }
    
    private func saveSavingsGoal() {
        guard let user = currentUsername else { return }
        let amountKey = savingsGoalAmountKeyPrefix + user
        let noteKey = savingsGoalNoteKeyPrefix + user
        if savingsGoalAmount <= 0 {
            UserDefaults.standard.removeObject(forKey: amountKey)
            UserDefaults.standard.removeObject(forKey: noteKey)
        } else {
            UserDefaults.standard.set(savingsGoalAmount, forKey: amountKey)
            UserDefaults.standard.set(savingsGoalNote, forKey: noteKey)
        }
    }
}
