import Foundation

class RiskAssessor {
    static let shared = RiskAssessor()
    private init() {}

    func assess(entry: MoodEntry, recentEntries: [MoodEntry], patterns: PatternAnalysis) -> RiskAssessment {
        var score = 0
        var factors: [String] = []

        if entry.intensity <= 2 {
            score += 30
            factors.append("当前情绪强度极低(\(entry.intensity)分)")
        } else if entry.intensity <= 3 {
            score += 15
            factors.append("当前情绪强度偏低(\(entry.intensity)分)")
        }

        for pattern in patterns.patterns {
            switch pattern {
            case .consecutiveLow(let days):
                let add = min(days * 25, 75)
                score += add
                if days >= 3 { factors.append("连续\(days)天情绪低落") }
            case .rapidDecline(let from, let to, let days):
                score += 20
                factors.append("\(days)天内从\(Int(from))分降至\(Int(to))分")
            case .volatility:
                score += 15
                factors.append("情绪波动较大")
            case .triggerRecurrence(let trigger, let count):
                score += 10
                factors.append("'\(trigger)'反复出现\(count)次")
            default: break
            }
        }

        let lastTwoDays = recentEntries.filter {
            ($0.createdAt ?? Date()) >= Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date()
        }
        if lastTwoDays.isEmpty && recentEntries.count > 2 {
            score += 10
            factors.append("近2天未打卡")
        }

        score = min(score, 100)

        let level: RiskLevel
        switch score {
        case 0...20:  level = .normal
        case 21...40: level = .attention
        case 41...70: level = .caution
        default:      level = .crisis
        }

        return RiskAssessment(
            level: level,
            score: score,
            contributingFactors: factors,
            recommendedAction: recommendedAction(for: level, factors: factors),
            shouldNotifyEmergency: level == .crisis
        )
    }

    private func recommendedAction(for level: RiskLevel, factors: [String]) -> String {
        switch level {
        case .normal:
            return "当前状态平稳，继续保持打卡习惯就好。"
        case .attention:
            return "建议留意：\(factors.joined(separator: "；"))。可以给自己安排一些放松的时间。"
        case .caution:
            return "你的情绪需要更多关照。试着减少压力源，每天留15分钟给自己，和信任的人聊一聊。需要即刻支持的话，随时打开'情绪急救箱'。"
        case .crisis:
            return "我们注意到你正在经历一段不容易的时期。请优先照顾自己：试试'情绪急救箱'中的呼吸练习，如需专业支持请拨打心理援助热线。你不需要独自面对这一切。"
        }
    }
}
