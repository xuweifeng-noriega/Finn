//
//  FinnApp.swift
//  Finn
//
//  精明狐狸 Finn 的主入口
//

import SwiftUI

@main
struct FinnApp: App {
    @StateObject private var appData = AppData()
    
    var body: some Scene {
        WindowGroup {
            if appData.currentUsername != nil {
                MainTabView()
                    .environmentObject(appData)
            } else {
                LoginRegisterView()
                    .environmentObject(appData)
            }
        }
    }
}
// MARK: - 预览

#Preview("主标签页") {
    MainTabView()
}

#Preview("只看记账页") {
    ContentView()
        .environmentObject(AppData())
}

#Preview("只看分析页") {
    AnalyticsView()
}

#Preview("只看设置页") {
    SettingsView()
}

