import Foundation

struct EmotionSummary {
    let averageIntensity: Double
    let dominantTags: [(tag: String, count: Int)]
    let topTriggers: [String]
    let highMoments: [MoodEntry]
    let lowMoments: [MoodEntry]
    let trend: Trend

    var isEmpty: Bool { dominantTags.isEmpty && highMoments.isEmpty && lowMoments.isEmpty }

    enum Trend: String {
        case improving = "改善中"
        case stable = "保持稳定"
        case declining = "需要关注"
    }
}

class EmotionAnalyzer {
    static let shared = EmotionAnalyzer()

    private init() {}

    func analyzeWeek(_ entries: [MoodEntry]) -> EmotionSummary {
        guard !entries.isEmpty else {
            return EmotionSummary(
                averageIntensity: 0,
                dominantTags: [],
                topTriggers: [],
                highMoments: [],
                lowMoments: [],
                trend: .stable
            )
        }

        let avgIntensity = Double(entries.reduce(0) { $0 + $1.intensity }) / Double(entries.count)

        var tagCounts: [String: Int] = [:]
        for entry in entries {
            let tags = (entry.tags ?? "").components(separatedBy: ",").filter { !$0.isEmpty }
            for tag in tags {
                tagCounts[tag, default: 0] += 1
            }
        }
        let dominantTags = tagCounts.sorted { $0.value > $1.value }.prefix(3).map { ($0.key, $0.value) }

        var triggerCounts: [String: Int] = [:]
        for entry in entries {
            if let trigger = entry.triggerEvent, !trigger.isEmpty {
                triggerCounts[trigger, default: 0] += 1
            }
        }
        let topTriggers = triggerCounts.sorted { $0.value > $1.value }.prefix(3).map { $0.key }

        let sorted = entries.sorted { ($0.createdAt ?? Date()) > ($1.createdAt ?? Date()) }
        let highMoments = Array(sorted.filter { $0.intensity >= 7 }.prefix(5))
        let lowMoments = Array(sorted.filter { $0.intensity <= 3 }.prefix(5))

        let trend = calculateTrend(entries)

        return EmotionSummary(
            averageIntensity: avgIntensity,
            dominantTags: dominantTags,
            topTriggers: topTriggers,
            highMoments: highMoments,
            lowMoments: lowMoments,
            trend: trend
        )
    }

    private func calculateTrend(_ entries: [MoodEntry]) -> EmotionSummary.Trend {
        let sorted = entries.sorted { ($0.createdAt ?? Date()) < ($1.createdAt ?? Date()) }
        guard sorted.count >= 3 else { return .stable }

        let midpoint = (sorted.count + 1) / 2
        let firstHalf = sorted[0..<midpoint]
        let secondHalf = sorted[midpoint..<sorted.count]

        let firstAvg = Double(firstHalf.reduce(0) { $0 + $1.intensity }) / Double(firstHalf.count)
        let secondAvg = Double(secondHalf.reduce(0) { $0 + $1.intensity }) / Double(secondHalf.count)

        guard secondHalf.count > 0 else { return .stable }

        let diff = secondAvg - firstAvg
        if diff > 0.5 { return .improving }
        if diff < -0.5 { return .declining }
        return .stable
    }

    func generateWeeklyInsight(from summary: EmotionSummary) -> String {
        var parts: [String] = []

        let avg = summary.averageIntensity
        switch avg {
        case ...3: parts.append("本周情绪整体偏低落，这段时间对你来说可能不太容易")
        case 4...6: parts.append("本周情绪总体平稳，在波动中保持着平衡")
        case 7...: parts.append("本周情绪较高，感受到了你的能量和活力")
        default: break
        }

        let tagNames = summary.dominantTags.map { "「\($0.tag)」" }
        if !tagNames.isEmpty {
            parts.append("最常出现的情绪是\(tagNames.joined(separator: "、"))")
        }

        switch summary.trend {
        case .improving: parts.append("趋势在向好，后半周比前半周状态有所提升")
        case .declining: parts.append("后半周情绪有所下滑，也许下周可以从减少压力源开始")
        case .stable: parts.append("情绪走势稳定，这种平稳本身就是一种力量")
        }

        if let best = summary.highMoments.first?.triggerEvent, !best.isEmpty {
            parts.append("本周高光时刻：「\(best)」")
        }

        return parts.joined(separator: "。") + "。"
    }
}
