import Foundation

class PatternDetector {
    static let shared = PatternDetector()
    private init() {}

    func analyzePatterns(entries: [MoodEntry]) -> PatternAnalysis {
        let sorted = entries.sorted { ($0.createdAt ?? Date()) < ($1.createdAt ?? Date()) }
        guard sorted.count >= 2 else {
            return PatternAnalysis(
                patterns: [],
                dominantEmotion: primaryTag(from: sorted.first) ?? "--",
                emotionalVolatility: 0,
                streakDescription: nil,
                primaryRiskFactor: nil
            )
        }

        var patterns: [DetectedPattern] = []

        patterns.append(contentsOf: detectConsecutiveStreaks(sorted))
        let volatility = calculateVolatility(sorted)
        if volatility > 2.0 { patterns.append(.volatility(spread: volatility)) }
        if let decline = detectRapidChange(sorted, window: 3, threshold: 3.0) { patterns.append(decline) }
        patterns.append(contentsOf: detectTriggerRecurrence(sorted, minOccurrences: 3, windowDays: 14))
        if let recovery = detectRecovery(sorted) { patterns.append(recovery) }
        if let weekend = detectWeekendEffect(sorted) { patterns.append(weekend) }

        patterns.sort { $0.displayPriority > $1.displayPriority }

        let dominant = calculateDominantTag(sorted)
        let streak = streakDescription(from: patterns)
        let riskFactor = patterns.first.map { patternSummary($0) }

        return PatternAnalysis(
            patterns: patterns,
            dominantEmotion: dominant ?? "--",
            emotionalVolatility: volatility,
            streakDescription: streak,
            primaryRiskFactor: riskFactor
        )
    }

    // MARK: - Consecutive Streaks

    private func detectConsecutiveStreaks(_ sorted: [MoodEntry]) -> [DetectedPattern] {
        var maxLow = 0, maxHigh = 0
        var currentLow = 0, currentHigh = 0

        for entry in sorted {
            if entry.intensity <= 3 {
                currentLow += 1; currentHigh = 0
                maxLow = max(maxLow, currentLow)
            } else if entry.intensity >= 7 {
                currentHigh += 1; currentLow = 0
                maxHigh = max(maxHigh, currentHigh)
            } else {
                currentLow = 0; currentHigh = 0
            }
        }

        var result: [DetectedPattern] = []
        if maxLow >= 2 { result.append(.consecutiveLow(days: maxLow)) }
        if maxHigh >= 2 { result.append(.consecutiveHigh(days: maxHigh)) }
        return result
    }

    // MARK: - Volatility

    private func calculateVolatility(_ sorted: [MoodEntry]) -> Double {
        let values = sorted.map { Double($0.intensity) }
        guard values.count > 1 else { return 0 }
        let mean = values.reduce(0, +) / Double(values.count)
        let variance = values.reduce(0) { $0 + pow($1 - mean, 2) } / Double(values.count)
        return sqrt(variance)
    }

    // MARK: - Rapid Change

    private func detectRapidChange(_ sorted: [MoodEntry], window: Int, threshold: Double) -> DetectedPattern? {
        guard sorted.count >= window else { return nil }
        let recent = Array(sorted.suffix(window))
        let first = Double(recent.first!.intensity)
        let last = Double(recent.last!.intensity)
        let diff = last - first

        if diff <= -threshold { return .rapidDecline(from: first, to: last, days: window) }
        if diff >= threshold { return .rapidImprovement(from: first, to: last, days: window) }
        return nil
    }

    // MARK: - Trigger Recurrence

    private func detectTriggerRecurrence(_ sorted: [MoodEntry], minOccurrences: Int, windowDays: Int) -> [DetectedPattern] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -windowDays, to: Date()) ?? Date()
        let recent = sorted.filter { ($0.createdAt ?? Date()) >= cutoff }

        var counts: [String: Int] = [:]
        for entry in recent {
            if let trigger = entry.triggerEvent, !trigger.isEmpty {
                counts[trigger, default: 0] += 1
            }
        }
        return counts.filter { $0.value >= minOccurrences }
            .map { .triggerRecurrence(trigger: $0.key, count: $0.value) }
    }

    // MARK: - Recovery

    private func detectRecovery(_ sorted: [MoodEntry]) -> DetectedPattern? {
        guard sorted.count >= 2 else { return nil }
        let lastTwo = sorted.suffix(2)
        let prev = lastTwo.first!, curr = lastTwo.last!
        if prev.intensity <= 3 && curr.intensity >= 5 {
            return .recovery(previousLow: prev.intensity, current: curr.intensity)
        }
        return nil
    }

    // MARK: - Weekend Effect

    private func detectWeekendEffect(_ sorted: [MoodEntry]) -> DetectedPattern? {
        let weekday = sorted.filter {
            let wd = Calendar.current.component(.weekday, from: $0.createdAt ?? Date())
            return wd >= 2 && wd <= 6
        }
        let weekend = sorted.filter {
            let wd = Calendar.current.component(.weekday, from: $0.createdAt ?? Date())
            return wd == 1 || wd == 7
        }
        guard weekday.count >= 3, weekend.count >= 2 else { return nil }
        let wdAvg = Double(weekday.reduce(0) { $0 + $1.intensity }) / Double(weekday.count)
        let weAvg = Double(weekend.reduce(0) { $0 + $1.intensity }) / Double(weekend.count)
        if abs(wdAvg - weAvg) > 1.5 { return .weekendEffect(weekdayAvg: wdAvg, weekendAvg: weAvg) }
        return nil
    }

    // MARK: - Helpers

    private func primaryTag(from entry: MoodEntry?) -> String? {
        guard let entry = entry else { return nil }
        return (entry.tags ?? "").components(separatedBy: ",").first
    }

    private func calculateDominantTag(_ sorted: [MoodEntry]) -> String? {
        var counts: [String: Int] = [:]
        for entry in sorted {
            let tags = (entry.tags ?? "").components(separatedBy: ",").filter { !$0.isEmpty }
            for tag in tags { counts[tag, default: 0] += 1 }
        }
        return counts.max(by: { a, b in
            if a.value == b.value { return a.key > b.key }
            return a.value < b.value
        })?.key
    }

    private func streakDescription(from patterns: [DetectedPattern]) -> String? {
        for p in patterns {
            if case .consecutiveLow(let days) = p, days >= 2 {
                return "连续\(days)天低情绪"
            }
            if case .consecutiveHigh(let days) = p, days >= 2 {
                return "连续\(days)天愉悦"
            }
        }
        return nil
    }

    private func patternSummary(_ pattern: DetectedPattern) -> String {
        switch pattern {
        case .consecutiveLow(let days):    return "连续\(days)天情绪低落"
        case .consecutiveHigh(let days):   return "连续\(days)天情绪愉悦"
        case .volatility(let spread):      return "情绪波动较大(σ=\(String(format: "%.1f", spread)))"
        case .rapidDecline(let f, let t, let d): return "\(d)天内从\(Int(f))分降至\(Int(t))分"
        case .rapidImprovement(let f, let t, let d): return "\(d)天内从\(Int(f))分升至\(Int(t))分"
        case .triggerRecurrence(let trigger, let count): return "'\(trigger)'反复出现\(count)次"
        case .weekendEffect:              return "工作日与周末情绪差异明显"
        case .eveningDip:                 return "晚间情绪偏低"
        case .recovery(let prev, let curr): return "从\(prev)分恢复到\(curr)分"
        }
    }
}
