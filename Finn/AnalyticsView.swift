//
//  AnalyticsView.swift
//  Finn
//
//  分析页 - 条形图 + Finn 洞察
//  不用饼图，更精明的数据展示
//

import SwiftUI

/// 用于分类明细 sheet 的选中项
struct CategoryDetailSelection: Identifiable {
    let id = UUID()
    let name: String
    let isExpense: Bool
}

/// 分析页用到的分类列表（与 FinnPrompt 一致）
private let analyticsCategoryList = ["餐饮", "咖啡饮料", "交通", "住房", "娱乐", "购物", "电子数码", "生鲜水果", "医疗", "教育", "工资", "其他"]

struct AnalyticsView: View {
    @EnvironmentObject var appData: AppData
    @State private var selectedPeriod: Period = .month
    @State private var selectedCategory: CategoryDetailSelection?
    @State private var transactionToEdit: RecordedTransaction?
    
    /// 当前选择周期对应的日历粒度
    private var periodGranularity: Calendar.Component {
        switch selectedPeriod {
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }
    
    /// 当前周期内的支出
    private var periodExpense: Double {
        let calendar = Calendar.current
        let now = Date()
        return appData.recordedTransactions
            .filter { $0.type == "expense" && calendar.isDate($0.date, equalTo: now, toGranularity: periodGranularity) }
            .reduce(0) { $0 + $1.amount }
    }
    
    /// 当前周期内的收入
    private var periodIncome: Double {
        let calendar = Calendar.current
        let now = Date()
        return appData.recordedTransactions
            .filter { $0.type == "income" && calendar.isDate($0.date, equalTo: now, toGranularity: periodGranularity) }
            .reduce(0) { $0 + $1.amount }
    }
    
    private var periodNet: Double { periodIncome - periodExpense }
    
    /// 本月数据（预算进度等仍按本月）
    private var monthlyExpense: Double {
        let calendar = Calendar.current
        let now = Date()
        return appData.recordedTransactions
            .filter { $0.type == "expense" && calendar.isDate($0.date, equalTo: now, toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }
    
    private var monthlyIncome: Double {
        let calendar = Calendar.current
        let now = Date()
        return appData.recordedTransactions
            .filter { $0.type == "income" && calendar.isDate($0.date, equalTo: now, toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }
    
    private var monthlyNet: Double { monthlyIncome - monthlyExpense }
    
    /// 本周总支出（用于周度预算进度）
    private var weeklyExpense: Double {
        let calendar = Calendar.current
        let now = Date()
        return appData.recordedTransactions
            .filter { $0.type == "expense" && calendar.isDate($0.date, equalTo: now, toGranularity: .weekOfYear) }
            .reduce(0) { $0 + $1.amount }
    }
    
    private var hasActiveBudget: Bool {
        appData.budgetAmount > 0 && appData.budgetPeriod != .none
    }
    
    private var budgetTitle: String? {
        guard hasActiveBudget else { return nil }
        switch appData.budgetPeriod {
        case .week: return "本周预算"
        case .month: return "本月预算"
        case .none: return nil
        }
    }
    
    private var budgetUsed: Double {
        switch appData.budgetPeriod {
        case .week: return weeklyExpense
        case .month: return monthlyExpense
        case .none: return 0
        }
    }
    
    /// 当前周期内的分类支出（用于条形图与简报）
    private var periodCategoryData: [CategoryExpense] {
        let calendar = Calendar.current
        let now = Date()
        let expenses = appData.recordedTransactions
            .filter { $0.type == "expense" && calendar.isDate($0.date, equalTo: now, toGranularity: periodGranularity) }
        let total = expenses.reduce(0) { $0 + $1.amount }
        guard total > 0 else { return [] }
        let byCategory = Dictionary(grouping: expenses, by: { $0.category })
        return byCategory.map { name, list in
            let amount = list.reduce(0) { $0 + $1.amount }
            return CategoryExpense(
                icon: Self.icon(for: name),
                name: name,
                amount: amount,
                percentage: amount / total * 100,
                color: Self.color(for: name)
            )
        }.sorted { $0.amount > $1.amount }
    }
    
    /// 当前周期内的分类收入
    private var periodIncomeCategoryData: [CategoryExpense] {
        let calendar = Calendar.current
        let now = Date()
        let incomes = appData.recordedTransactions
            .filter { $0.type == "income" && calendar.isDate($0.date, equalTo: now, toGranularity: periodGranularity) }
        let total = incomes.reduce(0) { $0 + $1.amount }
        guard total > 0 else { return [] }
        let byCategory = Dictionary(grouping: incomes, by: { $0.category })
        return byCategory.map { name, list in
            let amount = list.reduce(0) { $0 + $1.amount }
            return CategoryExpense(
                icon: Self.icon(for: name),
                name: name,
                amount: amount,
                percentage: amount / total * 100,
                color: Color(hex: "51CF66")
            )
        }.sorted { $0.amount > $1.amount }
    }
    
    /// 周期标签（本周/本月/本年）用于总览卡片标题
    private var periodLabel: String { selectedPeriod.rawValue }
    
    /// 最近 5 笔支出（按时间倒序），供「最近账目」展示
    private var recentExpenses: [RecordedTransaction] {
        appData.recordedTransactions
            .filter { $0.type == "expense" }
            .sorted { $0.date > $1.date }
            .prefix(5)
            .map { $0 }
    }
    
    /// 当前周期内支出笔数
    private var periodExpenseCount: Int {
        let calendar = Calendar.current
        let now = Date()
        return appData.recordedTransactions
            .filter { $0.type == "expense" && calendar.isDate($0.date, equalTo: now, toGranularity: periodGranularity) }
            .count
    }
    
    /// Finn 简报：约 5 句话，根据所选周期生成，专业、具体、符合人设
    private var finnBriefLines: [String] {
        let hasExpense = periodExpense > 0
        let hasIncome = periodIncome > 0
        let totalExp = Int(periodExpense.rounded())
        let totalInc = Int(periodIncome.rounded())
        let net = Int(periodNet.rounded())
        let top = periodCategoryData.first
        let second = periodCategoryData.dropFirst().first
        let topShare = top.map { Int($0.percentage.rounded()) } ?? 0
        
        guard hasExpense || hasIncome else {
            return ["\(periodLabel)暂无收支记录。记几笔再来，我帮你看看。"]
        }
        
        var lines: [String] = []
        // 1. 总览：周期内笔数、总支出、最大分类占比
        if hasExpense {
            if let t = top {
                lines.append("\(periodLabel)共 \(periodExpenseCount) 笔支出，合计 ¥\(totalExp)；\(t.name) 占 \(topShare)%，是最大头。")
            } else {
                lines.append("\(periodLabel)共 \(periodExpenseCount) 笔支出，合计 ¥\(totalExp)。")
            }
        }
        
        // 2. 结构：前两大分类（若有）
        if let t = top, let s = second, periodCategoryData.count >= 2 {
            let sShare = Int(s.percentage.rounded())
            lines.append("\(t.name) ¥\(Int(t.amount.rounded()))、\(s.name) ¥\(Int(s.amount.rounded())) 合计占 \(topShare + sShare)%，结构清晰。")
        } else if let t = top, hasExpense {
            lines.append("支出集中在 \(t.name)，其余分类占比不高。")
        }
        
        // 3. 收支与净额
        if hasIncome {
            if hasExpense {
                if net >= 0 {
                    lines.append("收入 ¥\(totalInc)，净流入 ¥\(net)，\(periodLabel)结余为正。")
                } else {
                    lines.append("收入 ¥\(totalInc)，净流出 ¥\(-net)，支出压过收入。")
                }
            } else {
                lines.append("收入 ¥\(totalInc)，\(periodLabel)无支出记录。")
            }
        } else if hasExpense {
            lines.append("\(periodLabel)只出不进，记清比装作没看见强。")
        }
        
        // 4. 习惯点评（专业、具体）
        if hasExpense {
            if topShare >= 50 {
                lines.append("\(top!.name) 一家独大，你心里有数；要调结构就从这里下手。")
            } else if periodNet < 0 && hasIncome {
                lines.append("结余为负时先稳住必要支出，再看可砍项。")
            } else if periodCategoryData.count >= 4 {
                lines.append("分类多但金额分散，记清楚就有数。")
            } else {
                lines.append("数字记清了，下一步怎么花你自己定。")
            }
        }
        
        // 5. 收尾（克制）
        if net < 0 || (hasExpense && !hasIncome) {
            lines.append("……账在，你自己掂量。")
        } else {
            lines.append("……至少账是清楚的。")
        }
        
        return lines
    }
    
    private static func icon(for category: String) -> String {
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
    
    private static func color(for category: String) -> Color {
        switch category {
        case "餐饮": return Color.finnOrange
        case "咖啡饮料": return Color(hex: "C084FC")
        case "交通": return Color(hex: "51CF66")
        case "住房": return Color(hex: "4DABF7")
        case "娱乐": return Color(hex: "845EF7")
        case "购物": return Color(hex: "FF922B")
        case "电子数码": return Color(hex: "22C55E")
        case "生鲜水果": return Color(hex: "F43F5E")
        case "医疗": return Color(hex: "FF6B6B")
        case "教育": return Color(hex: "339AF0")
        case "工资": return Color(hex: "51CF66")
        default: return Color.finnTextSecondary
        }
    }
    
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
                        // 预算进度（有设置预算时显示在最上方）
                        if let title = budgetTitle {
                            budgetProgressCard(title: title)
                        }
                        
                        // 总览卡片（按所选周期：本周/本月/本年）
                        periodOverviewCard
                        
                        // 最近 5 笔开支（长按可编辑/删除）
                        recentExpensesSection
                        
                        // 分类支出（按所选周期）
                        categoryBarChart
                        
                        // 分类收入（有收入时显示，按所选周期）
                        if !periodIncomeCategoryData.isEmpty {
                            incomeCategorySection
                        }
                        
                        // Finn 简报（按所选周期，约 5 句话）
                        if !finnBriefLines.isEmpty {
                            finnInsights
                        }
                    }
                    .padding(.horizontal, .finnPaddingHorizontal)
                    .padding(.vertical, 16)
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $selectedCategory) { selection in
            CategoryDetailSheet(categoryName: selection.name, isExpense: selection.isExpense, period: selectedPeriod)
                .environmentObject(appData)
        }
        .sheet(item: $transactionToEdit) { tx in
            EditTransactionSheet(
                transaction: tx,
                onSave: { amount, category, description in
                    appData.updateTransaction(id: tx.id, amount: amount, category: category, description: description)
                    transactionToEdit = nil
                },
                onDismiss: { transactionToEdit = nil }
            )
        }
    }
    
    /// 本月某分类下的所有流水（用于明细）
    private func transactionsInCurrentMonth(categoryName: String, isExpense: Bool) -> [RecordedTransaction] {
        let calendar = Calendar.current
        let now = Date()
        return appData.recordedTransactions
            .filter {
                $0.category == categoryName
                && $0.type == (isExpense ? "expense" : "income")
                && calendar.isDate($0.date, equalTo: now, toGranularity: .month)
            }
            .sorted { $0.date > $1.date }
    }
    
    // MARK: - 顶部栏
    
    private var topBar: some View {
        HStack {
            Spacer()
            
            // 时间段选择器
            HStack(spacing: 8) {
                periodButton(.week)
                periodButton(.month)
                periodButton(.year)
            }
        }
        .padding(.horizontal, .finnPaddingHorizontal)
        .padding(.vertical, 16)
        .background(Color.finnBlack)
    }
    
    private func periodButton(_ period: Period) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedPeriod = period
            }
        } label: {
            Text(period.rawValue)
                .font(.finnCaption)
                .foregroundColor(selectedPeriod == period ? Color.finnBlack : Color.finnTextSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selectedPeriod == period ? Color.finnOrange : Color.finnHighlight)
                .cornerRadius(10)
        }
    }
    
    // MARK: - 总览卡片（按所选周期：本周/本月/本年）
    
    private var periodOverviewCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            // 支出
            VStack(alignment: .leading, spacing: 6) {
                Text("\(periodLabel)总支出")
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "666666"))
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("¥")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.finnOrange)
                    Text(String(format: "%.2f", periodExpense))
                        .font(.finnAmount(28))
                        .foregroundColor(.finnOrange)
                }
            }
            
            // 收入
            VStack(alignment: .leading, spacing: 6) {
                Text("\(periodLabel)收入")
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "666666"))
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("¥")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(Color(hex: "51CF66"))
                    Text(String(format: "%.2f", periodIncome))
                        .font(.finnAmount(28))
                        .foregroundColor(Color(hex: "51CF66"))
                }
            }
            
            // 净流入
            HStack(spacing: 16) {
                comparisonMetric(
                    label: "净流入",
                    amount: periodNet,
                    changePercent: nil,
                    isIncrease: nil
                )
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color.finnCard)
        .cornerRadius(.finnCardRadius)
        .overlay(
            RoundedRectangle(cornerRadius: .finnCardRadius)
                .stroke(Color.finnBorder, lineWidth: 0.5)
        )
    }
    
    private func comparisonMetric(
        label: String,
        amount: Double,
        changePercent: Double?,
        isIncrease: Bool?
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.finnCaption)
                .foregroundColor(.finnTextWeak)
            
            HStack(spacing: 4) {
                Text(String(format: "¥%.2f", amount))
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.finnTextPrimary)
                
                if let percent = changePercent, let increase = isIncrease {
                    Text(String(format: "%@%.1f%%", increase ? "↑" : "↓", percent))
                        .font(.system(size: 11))
                        .foregroundColor(increase ? Color(hex: "FF6B6B") : Color(hex: "51CF66"))
                }
            }
        }
    }
    
    // MARK: - 预算进度条
    
    private func budgetProgressCard(title: String) -> some View {
        let used = budgetUsed
        let total = appData.budgetAmount
        let ratio = total > 0 ? min(used / total, 1.0) : 0
        let percent = total > 0 ? Int((used / total * 100).rounded()) : 0
        let barColor = used <= total ? Color(hex: "51CF66") : Color(hex: "FF6B6B")
        
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.finnBodyMedium)
                    .foregroundColor(.finnTextPrimary)
                Spacer()
                if total > 0 {
                    Text(String(format: "¥%.0f / ¥%.0f", used, total))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.finnTextPrimary)
                }
            }
            
            // 进度条
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.finnHighlight)
                        .frame(height: 8)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(barColor)
                        .frame(width: geometry.size.width * CGFloat(ratio), height: 8)
                }
            }
            .frame(height: 8)
            
            if total > 0 {
                Text(String(format: "%d%% 已用", percent))
                    .font(.system(size: 11))
                    .foregroundColor(.finnTextWeak)
            }
        }
        .padding(16)
        .background(Color.finnCard)
        .cornerRadius(.finnCardRadius)
        .overlay(
            RoundedRectangle(cornerRadius: .finnCardRadius)
                .stroke(Color.finnBorder, lineWidth: 0.5)
        )
    }
    
    // MARK: - 最近 5 笔开支
    
    private var recentExpensesSection: some View {
        VStack(alignment: .leading, spacing: .finnSpacingNormal) {
            Text("最近账目")
                .font(.finnBodyMedium)
                .foregroundColor(.finnTextPrimary)
            
            if recentExpenses.isEmpty {
                Text("暂无支出记录")
                    .font(.finnBody)
                    .foregroundColor(.finnTextWeak)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.finnSpacingRelaxed)
                    .background(Color.finnCard)
                    .cornerRadius(.finnCardRadius)
            } else {
                let rowHeight: CGFloat = 64
                List {
                    ForEach(recentExpenses) { tx in
                        recentExpenseRow(tx)
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.finnCard)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button {
                                    transactionToEdit = tx
                                } label: {
                                    Label("编辑", systemImage: "pencil")
                                }
                                .tint(Color.finnOrange)

                                Button(role: .destructive) {
                                    appData.removeTransaction(id: tx.id)
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                    }
                }
                .listStyle(.plain)
                .scrollDisabled(true)
                .scrollContentBackground(.hidden)
                .frame(height: rowHeight * CGFloat(recentExpenses.count))
                .background(Color.finnCard)
                .cornerRadius(.finnCardRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: .finnCardRadius)
                        .stroke(Color.finnBorder, lineWidth: 0.5)
                )
            }
        }
    }
    
    private func recentExpenseRow(_ tx: RecordedTransaction) -> some View {
        HStack(spacing: 12) {
            Text(Self.icon(for: tx.category))
                .font(.system(size: 22))
                .frame(width: 36, height: 36)
                .background(Self.color(for: tx.category).opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.description.isEmpty ? tx.category : tx.description)
                    .font(.finnBody)
                    .foregroundColor(.finnTextPrimary)
                    .lineLimit(1)
                Text(formatTransactionDate(tx.date))
                    .font(.system(size: 12))
                    .foregroundColor(.finnTextWeak)
            }
            
            Spacer()
            
            Text(String(format: "-¥%.2f", tx.amount))
                .font(.finnAmount(15))
                .foregroundColor(.finnOrange)
        }
        .padding(.horizontal, .finnPaddingHorizontal)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
    
    private func formatTransactionDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "M月d日 HH:mm"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
    
    // MARK: - 分类条形图
    
    private var categoryBarChart: some View {
        VStack(alignment: .leading, spacing: .finnSpacingNormal) {
            Text("\(periodLabel)分类支出")
                .font(.finnBodyMedium)
                .foregroundColor(.finnTextPrimary)
            
            VStack(spacing: 12) {
                ForEach(periodCategoryData) { category in
                    Button {
                        selectedCategory = CategoryDetailSelection(name: category.name, isExpense: true)
                    } label: {
                        categoryBarRow(category)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private func categoryBarRow(_ category: CategoryExpense) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // 分类名和金额
            HStack {
                HStack(spacing: 6) {
                    Text(category.icon)
                        .font(.system(size: 16))
                    Text(category.name)
                        .font(.finnBody)
                        .foregroundColor(.finnTextPrimary)
                }
                
                Spacer()
                
                Text(String(format: "¥%.2f", category.amount))
                    .font(.finnAmount(15))
                    .foregroundColor(.finnTextPrimary)
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.finnTextWeak)
            }
            
            // 条形图
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.finnHighlight)
                        .frame(height: 8)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(category.color)
                        .frame(
                            width: geometry.size.width * CGFloat(category.percentage / 100),
                            height: 8
                        )
                }
            }
            .frame(height: 8)
            
            Text(String(format: "%.1f%%", category.percentage))
                .font(.system(size: 11))
                .foregroundColor(.finnTextWeak)
        }
        .padding(16)
        .background(Color.finnCard)
        .cornerRadius(.finnCardRadius)
        .overlay(
            RoundedRectangle(cornerRadius: .finnCardRadius)
                .stroke(Color.finnBorder, lineWidth: 0.5)
        )
    }
    
    // MARK: - 分类收入
    
    private var incomeCategorySection: some View {
        VStack(alignment: .leading, spacing: .finnSpacingNormal) {
            Text("\(periodLabel)分类收入")
                .font(.finnBodyMedium)
                .foregroundColor(.finnTextPrimary)
            
            VStack(spacing: 12) {
                ForEach(periodIncomeCategoryData) { category in
                    Button {
                        selectedCategory = CategoryDetailSelection(name: category.name, isExpense: false)
                    } label: {
                        categoryBarRow(category)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    // MARK: - Finn 简报（根据所选周期：本周/本月/本年，约 5 句话）
    
    private var finnInsights: some View {
        VStack(alignment: .leading, spacing: .finnSpacingNormal) {
            Text("来自 Finn 的\(periodLabel)简报")
                .font(.finnBodyMedium)
                .foregroundColor(.finnTextPrimary)
            
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(finnBriefLines.enumerated()), id: \.offset) { _, line in
                    insightRow(line)
                }
            }
        }
        .padding(20)
        .background(Color.finnCard)
        .cornerRadius(.finnCardRadius)
        .overlay(
            // 左侧橙色竖线
            HStack {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.finnOrange)
                    .frame(width: 3)
                Spacer()
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: .finnCardRadius)
                .stroke(Color.finnBorder, lineWidth: 0.5)
        )
    }
    
    private func insightRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("›")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.finnOrange)
                .offset(y: -2)
            
            Text(text)
                .font(.finnBody)
                .foregroundColor(.finnTextPrimary)
                .lineSpacing(4)
        }
    }
}

// MARK: - 编辑单笔账目 Sheet

struct EditTransactionSheet: View {
    let transaction: RecordedTransaction
    let onSave: (Double, String, String) -> Void
    let onDismiss: () -> Void
    
    @State private var amountText: String
    @State private var selectedCategory: String
    @State private var descriptionText: String
    @FocusState private var isAmountFocused: Bool
    
    /// 分类列表：常用分类 + 若当前记录为用户新增分类则一并显示
    private var categoryOptions: [String] {
        if analyticsCategoryList.contains(transaction.category) {
            return analyticsCategoryList
        }
        return analyticsCategoryList + [transaction.category]
    }
    
    init(transaction: RecordedTransaction, onSave: @escaping (Double, String, String) -> Void, onDismiss: @escaping () -> Void) {
        self.transaction = transaction
        self.onSave = onSave
        self.onDismiss = onDismiss
        _amountText = State(initialValue: String(format: "%.2f", transaction.amount))
        _selectedCategory = State(initialValue: transaction.category)
        _descriptionText = State(initialValue: transaction.description)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("金额") {
                    TextField("0.00", text: $amountText)
                        .keyboardType(.decimalPad)
                        .focused($isAmountFocused)
                }
                Section("分类") {
                    Picker("分类", selection: $selectedCategory) {
                        ForEach(categoryOptions, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                    .pickerStyle(.menu)
                }
                Section("描述（选填）") {
                    TextField("描述", text: $descriptionText)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.finnBlack)
            .navigationTitle("编辑账目")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        onDismiss()
                    }
                    .foregroundColor(.finnTextSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveAndDismiss()
                    }
                    .foregroundColor(.finnOrange)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private func saveAndDismiss() {
        let amount = Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? transaction.amount
        let safeAmount = amount > 0 ? amount : transaction.amount
        onSave(safeAmount, selectedCategory, descriptionText.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

// MARK: - 分类明细 Sheet（按所选周期展示明细）

struct CategoryDetailSheet: View {
    let categoryName: String
    let isExpense: Bool
    var period: Period = .month
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) private var dismiss
    
    private var periodGranularity: Calendar.Component {
        switch period {
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }
    
    private var transactions: [RecordedTransaction] {
        let calendar = Calendar.current
        let now = Date()
        return appData.recordedTransactions
            .filter {
                $0.category == categoryName
                && $0.type == (isExpense ? "expense" : "income")
                && calendar.isDate($0.date, equalTo: now, toGranularity: periodGranularity)
            }
            .sorted { $0.date > $1.date }
    }
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(transactions) { tx in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(formatDate(tx.date))
                                .font(.system(size: 12))
                                .foregroundColor(.finnTextWeak)
                            Spacer()
                            Text(String(format: "%@¥%.2f", isExpense ? "-" : "+", tx.amount))
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(isExpense ? .finnTextPrimary : Color(hex: "51CF66"))
                        }
                        if !tx.description.isEmpty {
                            Text(tx.description)
                                .font(.system(size: 14))
                                .foregroundColor(.finnTextPrimary)
                        }
                        if let note = tx.note, !note.isEmpty {
                            Text(note)
                                .font(.system(size: 12))
                                .foregroundColor(.finnTextWeak)
                        }
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                    .contextMenu {
                        Button(role: .destructive) {
                            appData.removeTransaction(id: tx.id)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.finnBlack)
            .navigationTitle("\(categoryName) \(period.rawValue)明细")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(.finnOrange)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    private func formatDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "M月d日 HH:mm"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
}

// MARK: - 数据模型

enum Period: String, CaseIterable {
    case week = "本周"
    case month = "本月"
    case year = "本年"
}

struct CategoryExpense: Identifiable {
    let id: UUID
    let icon: String
    let name: String
    let amount: Double
    let percentage: Double
    let color: Color
    
    init(id: UUID = UUID(), icon: String, name: String, amount: Double, percentage: Double, color: Color) {
        self.id = id
        self.icon = icon
        self.name = name
        self.amount = amount
        self.percentage = percentage
        self.color = color
    }
}

extension CategoryExpense {
    static let sampleData: [CategoryExpense] = [
        CategoryExpense(
            icon: "🍜",
            name: "餐饮",
            amount: 1280.50,
            percentage: 39.5,
            color: Color.finnOrange
        ),
        CategoryExpense(
            icon: "🏠",
            name: "住房",
            amount: 950.00,
            percentage: 29.3,
            color: Color(hex: "4DABF7")
        ),
        CategoryExpense(
            icon: "🎮",
            name: "娱乐",
            amount: 620.00,
            percentage: 19.1,
            color: Color(hex: "845EF7")
        ),
        CategoryExpense(
            icon: "🚇",
            name: "交通",
            amount: 390.00,
            percentage: 12.0,
            color: Color(hex: "51CF66")
        )
    ]
}

// MARK: - 预览

#Preview {
    AnalyticsView()
        .environmentObject(AppData())
}
