//
//  SettingsView.swift
//  Finn
//
//  设置页 - 极简列表风格
//  克制、精明、无废话
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appData: AppData
    @State private var showSavingsGoalSheet = false
    @State private var showBudgetSheet = false
    @State private var showCurrencySheet = false
    
    var body: some View {
        ZStack {
            // 纯黑背景
            Color.finnBlack
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 顶部栏
                topBar
                
                // 滚动内容
                ScrollView {
                    VStack(spacing: .finnSpacingLoose) {
                        // 当前用户 + 退出登录
                        if let name = appData.currentUsername {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("当前用户")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.finnTextWeak)
                                HStack {
                                    Text(name)
                                        .font(.system(size: 16))
                                        .foregroundColor(.finnTextPrimary)
                                    Spacer()
                                    Button("退出登录") {
                                        appData.logout()
                                    }
                                    .font(.system(size: 14))
                                    .foregroundColor(.finnOrange)
                                }
                                .padding(16)
                                .background(Color.finnCard)
                                .cornerRadius(.finnCardRadius)
                            }
                        }
                        
                        // Pro 升级入口
                        proUpgradeCard
                        
                        // 目标：储蓄目标 + 预算管理
                        settingsSection(
                            title: "目标",
                            items: [
                                SettingItem(
                                    icon: "target",
                                    title: savingsGoalTitle,
                                    action: { showSavingsGoalSheet = true }
                                ),
                                SettingItem(
                                    icon: "chart.bar",
                                    title: budgetTitle,
                                    action: { showBudgetSheet = true }
                                )
                            ]
                        )
                        
                        // 账户
                        settingsSection(
                            title: "账户",
                            items: [
                                SettingItem(icon: "key", title: "重置密码", action: {}),
                                SettingItem(icon: "icloud", title: "iCloud 同步", action: {})
                            ]
                        )
                        
                        // 偏好（默认货币、导出数据）
                        settingsSection(
                            title: "偏好",
                            items: [
                                SettingItem(
                                    icon: "dollarsign.circle",
                                    title: "默认货币",
                                    subtitle: currencyDisplayName,
                                    action: { showCurrencySheet = true }
                                ),
                                SettingItem(icon: "square.and.arrow.up", title: "导出数据", action: {})
                            ]
                        )
                        
                        // 关于
                        settingsSection(
                            title: "关于",
                            items: [
                                SettingItem(icon: "info.circle", title: "帮助与反馈", action: {}),
                                SettingItem(icon: "doc.text", title: "隐私政策", action: {}),
                                SettingItem(icon: "star", title: "给 Finn 评分", action: {})
                            ]
                        )
                        
                        // 版本信息
                        versionInfo
                    }
                    .padding(.horizontal, .finnPaddingHorizontal)
                    .padding(.vertical, 16)
                }
            }
        }
        .sheet(isPresented: $showSavingsGoalSheet) {
            SavingsGoalSheet(
                amount: appData.savingsGoalAmount,
                note: appData.savingsGoalNote,
                onSave: { amount, note in
                    appData.setSavingsGoal(amount: amount, note: note)
                    showSavingsGoalSheet = false
                },
                onDismiss: { showSavingsGoalSheet = false }
            )
        }
        .sheet(isPresented: $showBudgetSheet) {
            BudgetManageSheet(
                amount: appData.budgetAmount,
                period: appData.budgetPeriod,
                onSave: { amount, period in
                    appData.setBudget(amount: amount, period: period)
                    showBudgetSheet = false
                },
                onDismiss: { showBudgetSheet = false }
            )
        }
        .sheet(isPresented: $showCurrencySheet) {
            CurrencySheet(
                selectedCode: appData.currencyCode,
                onSelect: { code in
                    appData.currencyCode = code
                    showCurrencySheet = false
                },
                onDismiss: { showCurrencySheet = false }
            )
        }
        .preferredColorScheme(.dark)
    }
    
    private var savingsGoalTitle: String {
        if appData.savingsGoalAmount > 0 {
            let note = appData.savingsGoalNote.isEmpty ? "" : appData.savingsGoalNote + " "
            return "储蓄目标  \(note)¥\(Int(appData.savingsGoalAmount))"
        }
        return "储蓄目标"
    }
    
    private var budgetTitle: String {
        if appData.budgetAmount > 0, appData.budgetPeriod != .none {
            let period = appData.budgetPeriod == .week ? "本周" : "本月"
            return "预算管理  \(period) ¥\(Int(appData.budgetAmount))"
        }
        return "预算管理"
    }
    
    private var currencyDisplayName: String {
        switch appData.currencyCode {
        case "CNY": return "人民币"
        case "USD": return "美元"
        case "EUR": return "欧元"
        case "GBP": return "英镑"
        case "JPY": return "日元"
        default: return appData.currencyCode
        }
    }
    
    // MARK: - 顶部栏
    
    private var topBar: some View {
        HStack {
            Text("设置")
                .font(.finnTitleLarge)
                .foregroundColor(.finnTextPrimary)
            
            Spacer()
        }
        .padding(.horizontal, .finnPaddingHorizontal)
        .padding(.vertical, 16)
        .background(Color.finnBlack)
    }
    
    // MARK: - Pro 升级卡片
    
    private var proUpgradeCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            // 标题（Finn Normal 图片）
            HStack(spacing: 8) {
                Image("FinnNormal")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 32, height: 32)
                
                Text("解锁 Finn Pro")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.finnTextPrimary)
            }
            
            // 核心功能列表
            VStack(alignment: .leading, spacing: 10) {
                proFeature("无限制自定义分类和预算")
                proFeature("高级数据分析和趋势预测")
                proFeature("跨设备实时同步")
            }
            
            // 升级按钮
            Button {
                // 打开 Pro 购买页
            } label: {
                Text("立即升级")
                    .font(.finnBodyMedium)
                    .foregroundColor(.finnBlack)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.finnOrange)
                    .cornerRadius(.finnButtonRadius)
            }
        }
        .padding(20)
        .background(
            // 微弱橙色渐变（唯一允许的渐变）
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.finnOrange.opacity(0.08),
                    Color.finnOrange.opacity(0.03)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .background(Color.finnCard)
        .cornerRadius(.finnCardRadius)
        .overlay(
            RoundedRectangle(cornerRadius: .finnCardRadius)
                .stroke(Color.finnOrange.opacity(0.2), lineWidth: 1)
        )
    }
    
    private func proFeature(_ text: String) -> some View {
        HStack(spacing: 8) {
            // 橙色对勾
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.finnOrange)
            
            Text(text)
                .font(.finnBody)
                .foregroundColor(.finnTextPrimary)
        }
    }
    
    // MARK: - 设置分组
    
    private func settingsSection(title: String, items: [SettingItem]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // 分组标题
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.finnTextWeak)
                .padding(.horizontal, 4)
                .padding(.bottom, 8)
            
            // 设置项列表
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    settingRow(item)
                    
                    // 分割线（最后一项不显示）
                    if index < items.count - 1 {
                        Rectangle()
                            .fill(Color(hex: "1A1A1A"))
                            .frame(height: 1)
                            .padding(.leading, 56) // 与图标对齐
                    }
                }
            }
            .background(Color.finnCard)
            .cornerRadius(.finnCardRadius)
            .overlay(
                RoundedRectangle(cornerRadius: .finnCardRadius)
                    .stroke(Color.finnBorder, lineWidth: 0.5)
            )
        }
    }
    
    // MARK: - 设置行
    
    private func settingRow(_ item: SettingItem) -> some View {
        Button {
            if !item.hasToggle {
                item.action?()
            }
        } label: {
            HStack(spacing: 12) {
                // 左边图标（24px，#666）
                Image(systemName: item.icon)
                    .font(.system(size: 18))
                    .foregroundColor(item.isDestructive ? Color(hex: "FF6B6B") : Color(hex: "666666"))
                    .frame(width: 24, height: 24)
                
                // 文字
                Text(item.title)
                    .font(.finnBody)
                    .foregroundColor(item.isDestructive ? Color(hex: "FF6B6B") : .finnTextPrimary)
                
                Spacer()
                
                // 右边：副标题（如当前货币）、toggle 或箭头
                if let sub = item.subtitle, !sub.isEmpty {
                    Text(sub)
                        .font(.system(size: 14))
                        .foregroundColor(.finnTextWeak)
                }
                if item.hasToggle, let toggleValue = item.toggleValue {
                    Toggle("", isOn: toggleValue)
                        .labelsHidden()
                        .tint(.finnOrange)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.finnTextWeak)
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 56) // 固定 56px 高度
            .contentShape(Rectangle())
        }
        .buttonStyle(SettingsRowButtonStyle())
    }
    
    // MARK: - 版本信息
    
    private var versionInfo: some View {
        Text("Finn Beta 2026 Noriega Software")
            .font(.system(size: 11))
            .foregroundColor(.finnTextWeak)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
    }
}

// MARK: - 储蓄目标编辑 Sheet

struct SavingsGoalSheet: View {
    @State private var amountText: String
    @State private var noteText: String
    let onSave: (Double, String) -> Void
    let onDismiss: () -> Void
    
    init(amount: Double, note: String, onSave: @escaping (Double, String) -> Void, onDismiss: @escaping () -> Void) {
        _amountText = State(initialValue: amount > 0 ? String(Int(amount)) : "")
        _noteText = State(initialValue: note)
        self.onSave = onSave
        self.onDismiss = onDismiss
    }
    
    private var parsedAmount: Double {
        guard !amountText.isEmpty, let v = Double(amountText.replacingOccurrences(of: ",", with: "")) else { return 0 }
        return max(0, v)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.finnBlack.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 20) {
                    Text("Finn 会在记账和聊收支时，偶尔提醒你的储蓄目标。")
                        .font(.finnBody)
                        .foregroundColor(.finnTextSecondary)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("目标金额（元）")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.finnTextWeak)
                        TextField("例如 50000", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 16))
                            .foregroundColor(.finnTextPrimary)
                            .padding(14)
                            .background(Color.finnCard)
                            .cornerRadius(.finnCardRadius)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("目标描述（选填）")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.finnTextWeak)
                        TextField("如：年底、今年", text: $noteText)
                            .font(.system(size: 16))
                            .foregroundColor(.finnTextPrimary)
                            .padding(14)
                            .background(Color.finnCard)
                            .cornerRadius(.finnCardRadius)
                    }
                    
                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("储蓄目标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onDismiss() }
                        .foregroundColor(.finnTextSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(parsedAmount, noteText.trimmingCharacters(in: .whitespacesAndNewlines))
                    }
                    .fontWeight(.medium)
                    .foregroundColor(.finnOrange)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - 预算管理 Sheet

struct BudgetManageSheet: View {
    @State private var amountText: String
    @State private var selectedPeriod: BudgetPeriod
    let onSave: (Double, BudgetPeriod) -> Void
    let onDismiss: () -> Void
    
    init(amount: Double, period: BudgetPeriod, onSave: @escaping (Double, BudgetPeriod) -> Void, onDismiss: @escaping () -> Void) {
        _amountText = State(initialValue: amount > 0 ? String(Int(amount)) : "")
        _selectedPeriod = State(initialValue: period == .none ? .month : period)
        self.onSave = onSave
        self.onDismiss = onDismiss
    }
    
    private var parsedAmount: Double {
        guard !amountText.isEmpty, let v = Double(amountText.replacingOccurrences(of: ",", with: "")) else { return 0 }
        return max(0, v)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.finnBlack.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 20) {
                    Text("设置支出预算，超支时 Finn 会提醒你。")
                        .font(.finnBody)
                        .foregroundColor(.finnTextSecondary)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("预算周期")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.finnTextWeak)
                        Picker("", selection: $selectedPeriod) {
                            Text("本周").tag(BudgetPeriod.week)
                            Text("本月").tag(BudgetPeriod.month)
                        }
                        .pickerStyle(.segmented)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("预算金额（元）")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.finnTextWeak)
                        TextField("例如 3000", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 16))
                            .foregroundColor(.finnTextPrimary)
                            .padding(14)
                            .background(Color.finnCard)
                            .cornerRadius(.finnCardRadius)
                    }
                    
                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("预算管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onDismiss() }
                        .foregroundColor(.finnTextSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if parsedAmount > 0 {
                            onSave(parsedAmount, selectedPeriod)
                        } else {
                            onSave(0, .none)
                        }
                    }
                    .fontWeight(.medium)
                    .foregroundColor(.finnOrange)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - 默认货币选择 Sheet

struct CurrencySheet: View {
    let selectedCode: String
    let onSelect: (String) -> Void
    let onDismiss: () -> Void
    
    private static let currencies: [(code: String, name: String)] = [
        ("CNY", "人民币"),
        ("USD", "美元"),
        ("EUR", "欧元"),
        ("GBP", "英镑"),
        ("JPY", "日元")
    ]
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.finnBlack.ignoresSafeArea()
                List {
                    ForEach(Self.currencies, id: \.code) { item in
                        Button {
                            onSelect(item.code)
                        } label: {
                            HStack {
                                Text(item.name)
                                    .font(.finnBody)
                                    .foregroundColor(.finnTextPrimary)
                                Spacer()
                                if item.code == selectedCode {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.finnOrange)
                                }
                            }
                        }
                        .listRowBackground(Color.finnCard)
                        .listRowSeparatorTint(Color.finnBorder)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("默认货币")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onDismiss() }
                        .foregroundColor(.finnTextSecondary)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - 设置项数据模型

struct SettingItem {
    let icon: String
    let title: String
    let subtitle: String?
    let hasToggle: Bool
    let toggleValue: Binding<Bool>?
    let isDestructive: Bool
    let action: (() -> Void)?
    
    init(
        icon: String,
        title: String,
        subtitle: String? = nil,
        hasToggle: Bool = false,
        toggleValue: Binding<Bool>? = nil,
        isDestructive: Bool = false,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.hasToggle = hasToggle
        self.toggleValue = toggleValue
        self.isDestructive = isDestructive
        self.action = action
    }
}

// MARK: - 按钮样式（无高亮效果）

struct SettingsRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                configuration.isPressed
                    ? Color.finnHighlight.opacity(0.5)
                    : Color.clear
            )
    }
}

// MARK: - 预览

#Preview {
    SettingsView()
        .environmentObject(AppData())
}
