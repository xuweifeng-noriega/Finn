//
//  APIConfiguration.swift
//  Finn
//
//  API 配置管理 - MiniMax
//

import Foundation
import Security

// MARK: - API Configuration Manager

class APIConfiguration {
    static let shared = APIConfiguration()
    
    private init() {}
    
    // MARK: - MiniMax 凭证
    
    var minimaxAPIKey: String? {
        get { loadFromKeychain(key: "MinimaxAPIKey") }
        set {
            if let value = newValue {
                saveToKeychain(key: "MinimaxAPIKey", value: value)
            } else {
                deleteFromKeychain(key: "MinimaxAPIKey")
            }
        }
    }
    
    var minimaxGroupID: String? {
        get { loadFromKeychain(key: "MinimaxGroupID") }
        set {
            if let value = newValue {
                saveToKeychain(key: "MinimaxGroupID", value: value)
            } else {
                deleteFromKeychain(key: "MinimaxGroupID")
            }
        }
    }
    
    // MARK: - 验证配置
    
    var isMinimaxConfigured: Bool {
        guard let apiKey = minimaxAPIKey, !apiKey.isEmpty,
              let groupId = minimaxGroupID, !groupId.isEmpty else {
            return false
        }
        return true
    }
    
    // MARK: - Keychain 操作
    
    private func saveToKeychain(key: String, value: String) {
        let data = value.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked
        ]
        
        // 先删除旧的
        SecItemDelete(query as CFDictionary)
        
        // 添加新的
        let status = SecItemAdd(query as CFDictionary, nil)
        
        if status != errSecSuccess {
            print("⚠️ Keychain save failed for \(key): \(status)")
        }
    }
    
    private func loadFromKeychain(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        if status == errSecSuccess,
           let data = result as? Data,
           let value = String(data: data, encoding: .utf8) {
            return value
        }
        
        return nil
    }
    
    private func deleteFromKeychain(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - 设置页 API 配置 UI

import SwiftUI

struct APIConfigurationView: View {
    @State private var apiKey = ""
    @State private var groupId = ""
    @State private var showSuccess = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        ZStack {
            Color.finnBlack
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 顶部栏
                HStack {
                    Button {
                        // 返回
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.finnTextPrimary)
                    }
                    
                    Text("MiniMax API 配置")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.finnTextPrimary)
                    
                    Spacer()
                }
                .padding(.horizontal, .finnPaddingHorizontal)
                .padding(.vertical, 16)
                .background(Color.finnBlack)
                
                ScrollView {
                    VStack(spacing: .finnSpacingLoose) {
                        // 说明卡片
                        infoCard
                        
                        // 配置表单
                        configForm
                        
                        // 测试按钮
                        testButton
                    }
                    .padding(.horizontal, .finnPaddingHorizontal)
                    .padding(.vertical, 16)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            loadCredentials()
        }
        .alert("保存成功", isPresented: $showSuccess) {
            Button("确定", role: .cancel) {}
        } message: {
            Text("MiniMax API 配置已保存")
        }
        .alert("错误", isPresented: $showError) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }
    
    // MARK: - 说明卡片
    
    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("ℹ️")
                    .font(.system(size: 20))
                Text("关于 MiniMax API")
                    .font(.finnBodyMedium)
                    .foregroundColor(.finnTextPrimary)
            }
            
            Text("MiniMax 提供强大的中文理解能力，用于智能解析记账文本和生成洞察。")
                .font(.finnBody)
                .foregroundColor(.finnTextSecondary)
                .lineSpacing(4)
            
            Link(destination: URL(string: "https://api.minimax.chat")!) {
                HStack {
                    Text("获取 API Key")
                        .font(.finnCaption)
                        .foregroundColor(.finnOrange)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10))
                        .foregroundColor(.finnOrange)
                }
            }
        }
        .padding(16)
        .background(
            Color.finnOrange.opacity(0.08)
        )
        .cornerRadius(.finnCardRadius)
        .overlay(
            RoundedRectangle(cornerRadius: .finnCardRadius)
                .stroke(Color.finnOrange.opacity(0.2), lineWidth: 0.5)
        )
    }
    
    // MARK: - 配置表单
    
    private var configForm: some View {
        VStack(spacing: 16) {
            // API Key
            VStack(alignment: .leading, spacing: 8) {
                Text("API Key")
                    .font(.finnCaptionMedium)
                    .foregroundColor(.finnTextSecondary)
                
                TextField("", text: $apiKey, prompt: Text("输入你的 API Key").foregroundColor(Color(hex: "3A3A3A")))
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.finnTextPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color(hex: "1A1A1A"))
                    .cornerRadius(.finnButtonRadius)
                    .overlay(
                        RoundedRectangle(cornerRadius: .finnButtonRadius)
                            .stroke(Color(hex: "333333"), lineWidth: 1)
                    )
                    .autocapitalization(.none)
                    .autocorrectionDisabled()
            }
            
            // Group ID
            VStack(alignment: .leading, spacing: 8) {
                Text("Group ID")
                    .font(.finnCaptionMedium)
                    .foregroundColor(.finnTextSecondary)
                
                TextField("", text: $groupId, prompt: Text("输入你的 Group ID").foregroundColor(Color(hex: "3A3A3A")))
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.finnTextPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color(hex: "1A1A1A"))
                    .cornerRadius(.finnButtonRadius)
                    .overlay(
                        RoundedRectangle(cornerRadius: .finnButtonRadius)
                            .stroke(Color(hex: "333333"), lineWidth: 1)
                    )
                    .autocapitalization(.none)
                    .autocorrectionDisabled()
            }
            
            // 保存按钮
            Button {
                saveCredentials()
            } label: {
                Text("保存配置")
                    .font(.finnBodyMedium)
                    .foregroundColor(.finnBlack)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.finnOrange)
                    .cornerRadius(.finnButtonRadius)
            }
            .disabled(apiKey.isEmpty || groupId.isEmpty)
            .opacity(apiKey.isEmpty || groupId.isEmpty ? 0.5 : 1.0)
        }
        .padding(20)
        .background(Color.finnCard)
        .cornerRadius(.finnCardRadius)
        .overlay(
            RoundedRectangle(cornerRadius: .finnCardRadius)
                .stroke(Color.finnBorder, lineWidth: 0.5)
        )
    }
    
    // MARK: - 测试按钮
    
    private var testButton: some View {
        Button {
            testConnection()
        } label: {
            Text("测试连接")
                .font(.finnBodyMedium)
                .foregroundColor(.finnTextPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.finnCard)
                .cornerRadius(.finnButtonRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: .finnButtonRadius)
                        .stroke(Color.finnBorder, lineWidth: 1)
                )
        }
        .disabled(!APIConfiguration.shared.isMinimaxConfigured)
        .opacity(APIConfiguration.shared.isMinimaxConfigured ? 1.0 : 0.5)
    }
    
    // MARK: - 操作
    
    private func loadCredentials() {
        apiKey = APIConfiguration.shared.minimaxAPIKey ?? ""
        groupId = APIConfiguration.shared.minimaxGroupID ?? ""
    }
    
    private func saveCredentials() {
        APIConfiguration.shared.minimaxAPIKey = apiKey
        APIConfiguration.shared.minimaxGroupID = groupId
        showSuccess = true
    }
    
    private func testConnection() {
        Task {
            do {
                let minimax = MinimaxService(
                    apiKey: apiKey,
                    groupId: groupId
                )
                
                // 测试解析一个简单的文本
                let _ = try await minimax.parseTransaction("午餐 25")
                
                await MainActor.run {
                    showSuccess = true
                }
            } catch {
                await MainActor.run {
                    errorMessage = "连接失败：\(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }
}

// MARK: - 预览

#Preview {
    APIConfigurationView()
}
