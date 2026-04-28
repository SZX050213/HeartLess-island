import Foundation

class ResponseGenerator {
    static let shared = ResponseGenerator()

    private var recentKeys: [String: Date] = [:]
    private let dedupWindow: TimeInterval = 7 * 24 * 3600

    private init() {}

    // MARK: - Personas

    private enum Persona: CaseIterable {
        case friendly, gentle, playful, direct

        var weight: Int {
            switch self {
            case .friendly: return 60
            case .gentle:   return 20
            case .playful:  return 10
            case .direct:   return 10
            }
        }
    }

    // MARK: - Public API

    func generateDailyInsight(entry: MoodEntry, recentEntries: [MoodEntry],
                               patterns: PatternAnalysis, risk: RiskAssessment) -> DailyInsight {
        pruneHistory()
        let persona = selectPersona()
        let tag = primaryTag(from: entry) ?? "低落"
        let intensityValue = Int(entry.intensity)

        var parts: [String] = []

        // Part 1: Opening
        parts.append(pick(openingPool(for: persona), ctx: [
            "intensity_desc": intensityDesc(intensityValue),
            "tag_name": tag
        ]))

        // Part 2: Pattern observation
        if let primary = patterns.patterns.first {
            if let line = patternLine(for: primary, tag: tag) {
                parts.append(line)
            }
        }

        // Part 3: Interpretation
        parts.append(pick(interpretationPool(intensityValue), ctx: [
            "intensity": "\(intensityValue)",
            "tag_desc": tagVariant(tag)
        ]))

        // Part 4: Bridge + suggestion
        let bridge = pick(bridges, ctx: [:])
        let sug = pick(suggestionPool(intensityValue), ctx: [
            "tag": tag,
            "intensity": "\(intensityValue)"
        ])
        parts.append("\(bridge)\(sug)")

        // Part 5: Contextual note
        var note: String? = nil
        if case .consecutiveLow(let days) = patterns.patterns.first, days >= 3 {
            note = pick(streakNotes, ctx: ["days": "\(days)", "tag_name": tag])
        }

        return DailyInsight(
            entry: entry,
            riskLevel: risk.level,
            immediateResponse: parts.joined(separator: " "),
            personalizedSuggestion: sug,
            detectedPattern: patterns.patterns.first,
            contextualNote: note
        )
    }

    func generateWeeklyNarrative(from insight: EnhancedWeeklyInsight) -> String {
        pruneHistory()
        let avg = insight.summary.averageIntensity
        let trend = insight.summary.trend
        let tags = insight.summary.dominantTags.map { $0.tag }

        var parts: [String] = []

        // Opening
        parts.append(pick(weeklyOpenings, ctx: [
            "avg": String(format: "%.1f", avg),
            "avg_desc": weeklyAvgDesc(avg)
        ]))

        // Tags mention
        if !tags.isEmpty {
            parts.append(pick(weeklyTagLines, ctx: [
                "tags": tags.map { "「\($0)」" }.joined(separator: "、")
            ]))
        }

        // Trend
        parts.append(pick(weeklyTrendLines(for: trend), ctx: [:]))

        // Tips
        if !insight.personalizedTips.isEmpty {
            parts.append(pick(weeklyTipIntros, ctx: [:]) + insight.personalizedTips.first!)
        }

        // Comparison
        if let comparison = insight.comparisonToLastWeek {
            parts.append(comparison)
        }

        return parts.joined(separator: " ")
    }

    // MARK: - Persona selection

    private func selectPersona() -> Persona {
        let total = Persona.allCases.reduce(0) { $0 + $1.weight }
        var roll = Int.random(in: 0..<total)
        for p in Persona.allCases {
            roll -= p.weight
            if roll < 0 { return p }
        }
        return .friendly
    }

    // MARK: - Pool: Openings

    private func openingPool(for persona: Persona) -> [String] {
        switch persona {
        case .friendly:
            return [
                "我感受到了，今天对你来说{intensity_desc}。",
                "谢谢你愿意记录下来。今天确实{intensity_desc}。",
                "收到你的心情信号了。{intensity_desc}的感觉，我懂。",
                "嗯，我在听。{intensity_desc}的一天，对吗？",
                "打卡收到了。{intensity_desc}，没关系，我们一起来看看。",
                "你的心情我收到了。{intensity_desc}的时候，先给自己一个拥抱吧。",
                "好的，我记下了。{intensity_desc}，这本身就是一种勇敢。",
                "感受到了。{intensity_desc}的日子，也是值得被看见的日子。",
            ]
        case .gentle:
            return [
                "每一种情绪都是信使。{intensity_desc}的感受里，藏着你的在意。",
                "心愈的意思是'心的疗愈'。{intensity_desc}不是终点，是路上的一个驿站。",
                "慢慢来。{intensity_desc}的时候，允许自己就这样待一会儿。",
                "情绪如云，来了又走。{intensity_desc}也只是此刻的天气。",
            ]
        case .playful:
            return [
                "叮！心情快递已签收~ 今天的内容是：{intensity_desc}。",
                "嘿，你的情绪小怪兽今天长这样：{intensity_desc}。不过它明天可能就换装了。",
                "今日心情天气：{intensity_desc}，局部地区可能有{tag_name}过境。",
            ]
        case .direct:
            return [
                "好，我们直说。{intensity_desc}，这不丢人。",
                "实话实说：{intensity_desc}。真实的你，比假装很好要强。",
                "不绕弯子。{intensity_desc}。接下来看看能做点什么。",
            ]
        }
    }

    // MARK: - Pool: Interpretations

    private func interpretationPool(_ intensity: Int) -> [String] {
        switch intensity {
        case ...3:
            return [
                "{intensity}分，你的身体和心都在说'我需要休息'。这不是脆弱。",
                "在{intensity}分的时候，{tag_desc}。这种感受是真实的，不需要否定它。",
                "{intensity}分不代表你不好，只代表你现在需要被好好对待。",
                "低分的时候，你不需要急着'好起来'。先让这种感受被看见。",
                "{intensity}分，也许今天不那么容易。能坐在这里记录心情，你已经做了一件了不起的事。",
            ]
        case 4...6:
            return [
                "{intensity}分，在中间地带。不好不坏的日子，其实是最真实的日子。",
                "平稳的{intensity}分。不是每一天都需要大起大落，平稳本身就是一种力量。",
                "{intensity}分。生活多数时候就是这样——不太兴奋，也不太沮丧。这很好。",
                "中段的情绪，像一杯温水。不刺激，但养人。{intensity}分，刚刚好。",
            ]
        default:
            return [
                "{intensity}分！你的能量在发光。记住这个感觉，它是你的情绪资产。",
                "今天{intensity}分的你，值得给自己一个肯定的微笑。",
                "{intensity}分！这样的时刻值得被储存起来，以后翻出来给自己充电。",
                "好状态来了，就好好享受。{intensity}分的你，光芒很亮。",
            ]
        }
    }

    // MARK: - Pool: Suggestions

    private func suggestionPool(_ intensity: Int) -> [String] {
        switch intensity {
        case ...3:
            return [
                "今天只给自己一个目标：照顾好自己。一杯热饮、一段安静的时间、早点睡觉。",
                "如果什么都做不了，就做一次深呼吸。吸气4秒，呼气6秒。就这一次。",
                "找一个舒服的姿势坐5分钟，什么都不想，只感受身体和椅子的接触。",
                "写一句话给自己：'我今天已经尽力了，这就够了。'",
                "泡杯热茶，裹上毯子。今天不需要解决问题，只需要给自己一点温度。",
                "听一首你喜欢的歌，闭上眼睛，让自己沉浸在旋律里三分钟。",
                "如果可以的话，去窗边站一会儿，看看外面的天空。大自然从不催促。",
                "给自己一个拥抱，双臂交叉放在肩上。这个动作可以降低压力荷尔蒙。",
            ]
        case 4...6:
            return [
                "今天适合做点能让你进入'心流'的小事——整理书架、做一顿简单的饭、画一幅小画。",
                "平稳的日子是积蓄能量的好时候。试试记录今天让你觉得舒服的3个瞬间。",
                "给一个很久没联系的朋友发一条简短的消息。不需要说什么特别的。",
                "出门走走吧，不用很远。换一个环境，心情也会跟着换一个频道。",
            ]
        default:
            return [
                "趁状态好，写下让你开心的具体原因。以后低落的时候翻出来看，它们是情绪资产。",
                "好状态就像好天气，适合做一些平时觉得有点难度的事。",
                "把你现在的能量分享出去——给身边的人一个真诚的赞美，快乐会加倍回来。",
                "设定一个小目标，今天完成它。这份成就感会是今天的高光时刻。",
            ]
        }
    }

    // MARK: - Pool: Pattern lines

    private func patternLine(for pattern: DetectedPattern, tag: String) -> String? {
        switch pattern {
        case .consecutiveLow(let days):
            return pick(consecutiveLowLines, ctx: ["count": "\(days)", "tag_name": tag])
        case .consecutiveHigh(let days):
            return pick(consecutiveHighLines, ctx: ["count": "\(days)"])
        case .rapidDecline:
            return pick(rapidDeclineLines, ctx: [:])
        case .volatility:
            return pick(volatilityLines, ctx: [:])
        case .triggerRecurrence(let trigger, let count):
            return pick(triggerLines, ctx: ["trigger": trigger, "count": "\(count)"])
        case .recovery(let prev, let curr):
            return pick(recoveryLines, ctx: ["previous": "\(prev)", "current": "\(curr)"])
        default: return nil
        }
    }

    private let consecutiveLowLines = [
        "我注意到这已经是第{count}天你感到{tag_name}了。连续的低落不是软弱，是身体在发出信号。",
        "第{count}天了。或许不是你的问题，是最近的环境对你不那么友好。",
        "连续{count}天的{tag_name}，这段时间一定很辛苦吧。",
        "三天了。你知道吗，能每天坚持记录心情的你，已经比大多数人更勇敢了。",
        "第{count}天。如果这是一场雨，它不会永远下不去。",
    ]

    private let consecutiveHighLines = [
        "连续{count}天状态不错！好好享受这段好时光。",
        "{count}天持续好状态，你是不是找到了让自己开心的秘诀？",
    ]

    private let rapidDeclineLines = [
        "情绪像坐了过山车。突然的下跌不一定是发生了什么大事，有时候是累积太久了。",
        "这几天情绪下降得有点快。停下来看一看发生了什么，这本身就是在保护自己。",
    ]

    private let volatilityLines = [
        "最近你的情绪起伏比较大。大喜大悲之间，最消耗的是心力。",
        "情绪像海面，波动大的时候需要更多的锚定点。规律的生活节奏会帮到你。",
    ]

    private let triggerLines = [
        "我注意到'{trigger}'这个词已经不是第一次出现了。它在反复影响你。",
        "'{trigger}'又来了。既然它反复出现，也许需要一个不一样的应对方式。",
        "关于'{trigger}'，它出现了{count}次。有时候，看见它的存在，就已经解决了一半。",
    ]

    private let recoveryLines = [
        "从{previous}分到{current}分，你在慢慢好起来。这是一个值得注意的转折点。",
        "回升了！哪怕只是一点点，也是在往好的方向走。给自己一点肯定吧。",
    ]

    // MARK: - Pool: Bridges

    private let bridges = [
        "说起来，",
        "对了，",
        "另外我想说的是，",
        "还有一个小观察，",
        "顺便提一句，",
        "你知道吗，",
        "其实，",
        "我想了想，",
        "换个角度想，",
        "说真的，",
    ]

    // MARK: - Pool: Streak notes

    private let streakNotes = [
        "如果明天还是一样的感觉，记得你随时可以打开'情绪急救箱'。我在那里准备了一些能帮到你的练习。",
        "{days}天了。不要一个人扛着，和朋友聊聊，或者来这里和我说说话。",
        "连续{days}天的{tag_name}，我在认真关注。你不是一个人在面对这些。",
        "你已经撑了{days}天了，这本身就证明了你有多坚韧。现在，也许该给自己一个喘息的机会。",
    ]

    // MARK: - Pool: Weekly

    private let weeklyOpenings = [
        "本周你的情绪均值是{avg}分，{avg_desc}。",
        "回顾这一周，你的平均心情在{avg}分——{avg_desc}。",
        "又一周过去了。{avg}分的均值背后，{avg_desc}。",
    ]

    private let weeklyTagLines = [
        "这周最常出现的是{tags}，它们是你本周的情绪底色。",
        "你的高频情绪是{tags}。看到它们，其实就看到了一周的主线。",
        "{tags}——它们是你这周情绪的常客。理解它们，就能更好地理解自己。",
    ]

    private func weeklyTrendLines(for trend: EmotionSummary.Trend) -> [String] {
        switch trend {
        case .improving:
            return [
                "好在趋势在变好，后半周的状态比前半周有提升。这个转折值得被记住。",
                "趋势向好，说明你做的某些事情在起作用。继续保持。",
            ]
        case .declining:
            return [
                "需要注意趋势在下滑，也许下周可以从减少压力源开始。",
                "后半周有所回落。有时候知道'哪里不对劲'，就是改变的第一步。",
            ]
        case .stable:
            return [
                "情绪波动不大，走势平稳。这种稳定本身就是一种力量。",
                "稳稳的一周。不是没有波澜，而是你有能力承载它们。",
            ]
        }
    }

    private let weeklyTipIntros = [
        "下一个小建议：",
        "分享一个可能对你有用的想法：",
        "想到一个小建议想给你：",
    ]

    // MARK: - Context variants

    private func intensityDesc(_ value: Int) -> String {
        switch value {
        case ...3: return ["有些低落", "不太好受", "有点难熬", "不太轻松"].randomElement()!
        case 4...6: return ["还算平稳", "在中间地带", "不好不坏", "平平静静"].randomElement()!
        default: return ["状态不错", "能量挺足", "心情明亮", "感觉很好"].randomElement()!
        }
    }

    private func weeklyAvgDesc(_ value: Double) -> String {
        switch value {
        case ...3: return "这段时间对你不算轻松"
        case 4...6: return "你在波动中保持住了平衡"
        default: return "感受到了你的能量和活力"
        }
    }

    private func tagVariant(_ tag: String) -> String {
        let map: [String: [String]] = [
            "焦虑": ["心里有些不安", "有些事在让你担心", "心里紧绷着"],
            "低落": ["心情往下沉", "提不起劲", "有些灰蒙蒙的"],
            "烦躁": ["心里像有火在烧", "耐心快用完了", "什么东西堵着"],
            "疲惫": ["身体在喊停", "电量快耗尽了", "累到不想动"],
            "委屈": ["觉得不公平", "说不出的难受", "心里憋着"],
            "平静": ["心里很安稳", "水面无波", "安安静静的"],
            "愉悦": ["心里亮堂堂的", "像晒到了太阳", "轻快明亮"],
            "满足": ["恰到好处的舒服", "心里满满的", "觉得一切都刚好"],
        ]
        return map[tag]?.randomElement() ?? "有情绪在流动"
    }

    // MARK: - Selection with dedup

    private func pick(_ pool: [String], ctx: [String: String]) -> String {
        guard !pool.isEmpty else { return "" }

        // Try to find a non-recent phrase
        let shuffled = pool.shuffled()
        for template in shuffled {
            let key = template + ctx.values.sorted().joined()
            if recentKeys[key] == nil {
                recentKeys[key] = Date()
                return fill(template, ctx: ctx)
            }
        }

        // All used recently — fallback to random
        let fallback = pool.randomElement()!
        recentKeys[fallback] = Date()
        return fill(fallback, ctx: ctx)
    }

    private func fill(_ template: String, ctx: [String: String]) -> String {
        var result = template
        for (key, value) in ctx {
            result = result.replacingOccurrences(of: "{\(key)}", with: value)
        }
        return result
    }

    private func pruneHistory() {
        let cutoff = Date().addingTimeInterval(-dedupWindow)
        recentKeys = recentKeys.filter { $0.value > cutoff }
        if recentKeys.count > 300 {
            let sorted = recentKeys.sorted { $0.value < $1.value }
            recentKeys = Dictionary(uniqueKeysWithValues: sorted.prefix(200).map { ($0.key, $0.value) })
        }
    }

    private func primaryTag(from entry: MoodEntry) -> String? {
        (entry.tags ?? "").components(separatedBy: ",").first
    }
}
