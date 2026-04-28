import Foundation

// MARK: - Risk Level

enum RiskLevel: Int, Comparable {
    case normal = 0
    case attention = 1
    case caution = 2
    case crisis = 3

    var displayName: String {
        switch self {
        case .normal:    return "平稳"
        case .attention: return "需要关注"
        case .caution:   return "需要警惕"
        case .crisis:    return "需要支援"
        }
    }

    var colorHex: String {
        switch self {
        case .normal:    return "4CAF50"
        case .attention: return "FFB84D"
        case .caution:   return "FF8E72"
        case .crisis:    return "FF6B6B"
        }
    }

    static func < (lhs: RiskLevel, rhs: RiskLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Detected Patterns

enum DetectedPattern {
    case consecutiveLow(days: Int)
    case consecutiveHigh(days: Int)
    case volatility(spread: Double)
    case rapidDecline(from: Double, to: Double, days: Int)
    case rapidImprovement(from: Double, to: Double, days: Int)
    case triggerRecurrence(trigger: String, count: Int)
    case weekendEffect(weekdayAvg: Double, weekendAvg: Double)
    case eveningDip
    case recovery(previousLow: Int16, current: Int16)

    var displayPriority: Int {
        switch self {
        case .rapidDecline:       return 10
        case .consecutiveLow:     return 9
        case .triggerRecurrence:  return 8
        case .volatility:         return 7
        case .eveningDip:         return 5
        case .recovery:           return 4
        case .weekendEffect:      return 3
        case .rapidImprovement:   return 2
        case .consecutiveHigh:    return 1
        }
    }
}

// MARK: - Pattern Analysis

struct PatternAnalysis {
    let patterns: [DetectedPattern]
    let dominantEmotion: String
    let emotionalVolatility: Double
    let streakDescription: String?
    let primaryRiskFactor: String?
}

// MARK: - Risk Assessment

struct RiskAssessment {
    let level: RiskLevel
    let score: Int
    let contributingFactors: [String]
    let recommendedAction: String
    let shouldNotifyEmergency: Bool
}

// MARK: - Daily Insight

struct DailyInsight {
    let entry: MoodEntry
    let riskLevel: RiskLevel
    let immediateResponse: String
    let personalizedSuggestion: String
    let detectedPattern: DetectedPattern?
    let contextualNote: String?
}

// MARK: - Enhanced Weekly Insight

struct EnhancedWeeklyInsight {
    let summary: EmotionSummary
    let patterns: PatternAnalysis
    let risk: RiskAssessment
    let narrativeText: String
    let personalizedTips: [String]
    let comparisonToLastWeek: String?
}
