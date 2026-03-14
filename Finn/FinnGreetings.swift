//
//  FinnGreetings.swift
//  Finn
//
//  按时间段与场景分类的招呼语，支持随机调用
//

import Foundation

enum FinnGreetings {
    
    // MARK: - 清晨 (06:00 - 09:00) 唤醒与计划
    
    private static let morning: [String] = [
        "早安！新的一天开始了。",
        "嘿！昨晚睡得好吗？"
    ]
    
    // MARK: - 上午 (09:00 - 12:00) 专注与提醒
    
    private static let forenoon: [String] = [
        "上午好！这个时间段通常是你最专注的时候。",
        "工作辛苦啦！休息一分钟吧！",
        "嘿，你看了今天的热搜吗？感觉我们要聊的话题有很多，不如先从记录一笔开销开始？"
    ]
    
    // MARK: - 中午 (12:00 - 14:00) 能量补给
    
    private static let noon: [String] = [
        "午餐时间到！今天的午饭是外卖还是自己做的？如果是大餐，记得告诉我！",
        "午安！别忘了给身体充充电。"
    ]
    
    // MARK: - 下午 (14:00 - 18:00) 闲暇与社交
    
    private static let afternoon: [String] = [
        "下午茶时间！"
    ]
    
    // MARK: - 晚上 (18:00 - 22:00) 回顾与温馨
    
    private static let evening: [String] = [
        "欢迎回家！",
        "晚上好！结束了一天的忙碌，感觉如何？",
        "今天过得充实吗？"
    ]
    
    // MARK: - 深夜 (22:00 - 06:00) 情感与私密
    
    private static let lateNight: [String] = [
        "还没睡吗？深夜的购物冲动最难控制了，记得在下单前先跟我商量一下！",
        "深夜好。如果还在为明天的预算担心，别怕，Finn 会帮你处理好一切的，快去睡吧。",
        "早点休息，明天我们再继续。"
    ]
    
    // MARK: - 其他（通用）
    
    private static let other: [String] = [
        "嘿！我刚刚学到了一个新的理财技巧，你想听听看吗？"
    ]
    
    // MARK: - 按时间段取文案数组
    
    private static func greetings(for date: Date) -> [String] {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: date)
        let minute = cal.component(.minute, from: date)
        let totalMinutes = hour * 60 + minute
        
        switch totalMinutes {
        case 0..<360:           // 00:00 - 05:59 深夜
            return lateNight
        case 360..<540:         // 06:00 - 08:59 清晨
            return morning
        case 540..<720:         // 09:00 - 11:59 上午
            return forenoon
        case 720..<840:         // 12:00 - 13:59 中午
            return noon
        case 840..<1080:        // 14:00 - 17:59 下午
            return afternoon
        case 1080..<1320:      // 18:00 - 21:59 晚上
            return evening
        default:                // 22:00 - 23:59 深夜
            return lateNight
        }
    }
    
    /// 根据当前时间随机返回一条该时间段的招呼语
    static func randomGreeting(for date: Date = Date()) -> String {
        let list = greetings(for: date)
        return list.randomElement() ?? other.randomElement() ?? "嘿！"
    }
    
    /// 从「其他」中随机取一条（通用、不限时段）
    static func randomOtherGreeting() -> String {
        other.randomElement() ?? "嘿！"
    }
    
    /// 所有招呼语（按时段归类），便于调试或扩展
    static func allGreetingsByPeriod() -> [(period: String, lines: [String])] {
        [
            ("清晨 06:00-09:00", morning),
            ("上午 09:00-12:00", forenoon),
            ("中午 12:00-14:00", noon),
            ("下午 14:00-18:00", afternoon),
            ("晚上 18:00-22:00", evening),
            ("深夜 22:00-06:00", lateNight),
            ("其他", other)
        ]
    }
}
