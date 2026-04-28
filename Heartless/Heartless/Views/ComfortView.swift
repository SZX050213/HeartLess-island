import SwiftUI

struct ComfortView: View {
    let comfortResults: [ComfortResult]
    let isEmergency: Bool
    let intensity: Int16
    let tags: [String]
    let triggerEvent: String?
    let entryId: UUID?
    let dailyInsight: DailyInsight?
    @Binding var isPresented: Bool
    var parentDismiss: () -> Void

    @State private var selectedTab = 0
    @State private var breathingPhase: String = ""
    @State private var breathingSeconds: Int = 0
    @State private var breathingTimer: Timer?
    @State private var breathingActive = false
    @State private var textOpacity: Double = 0

    var body: some View {
        NavigationView {
            ZStack {
                backgroundGradient.ignoresSafeArea()

                VStack(spacing: 0) {
                    headerView

                    if comfortResults.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "leaf.fill")
                                .font(.system(size: 36))
                                .foregroundColor(Color(hex: "7B6CD5"))
                            Text("安抚内容加载中...")
                                .font(.system(size: 16))
                                .foregroundColor(Color(hex: "555577"))
                        }
                        Spacer()
                    } else {
                        TabView(selection: $selectedTab) {
                            if let insight = dailyInsight {
                                dailyInsightPage(insight).tag(0)
                            }
                            ForEach(Array(comfortResults.enumerated()), id: \.element.id) { index, result in
                                comfortPage(for: result, index: index)
                                    .tag(dailyInsight != nil ? index + 1 : index)
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .onChange(of: selectedTab) { _ in stopBreathing() }

                        pageIndicator
                    }

                    feedbackSection
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        stopBreathing()
                        parentDismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(hex: "7B6CD5"))
                }
            }
        }
        .onAppear {
            withAnimation(.easeIn(duration: 0.8)) {
                textOpacity = 1
            }
        }
        .onDisappear { stopBreathing() }
    }

    // MARK: - Sub-views

    private var backgroundGradient: some View {
        if isEmergency {
            return LinearGradient(
                colors: [Color(hex: "FFF5F5"), Color(hex: "FFF0E8"), Color(hex: "F8F7FC")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [Color(hex: "F5F0FF"), Color(hex: "F0F0FF"), Color(hex: "F8F7FC")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var headerView: some View {
        VStack(spacing: 8) {
            if isEmergency {
                HStack(spacing: 8) {
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Color(hex: "FF6B6B"))
                    Text("情绪急救")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(Color(hex: "2D224A"))
                }
                Text("别担心，我们在一起")
                    .font(.system(size: 14))
                    .foregroundColor(Color(hex: "FF6B6B").opacity(0.7))
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Color(hex: "7B6CD5"))
                    Text("专属安抚")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(Color(hex: "2D224A"))
                }
                Text("基于你的情绪为你定制")
                    .font(.system(size: 14))
                    .foregroundColor(Color(hex: "7B6CD5").opacity(0.7))
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 16)
        .opacity(textOpacity)
    }

    @ViewBuilder
    private func dailyInsightPage(_ insight: DailyInsight) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Spacer().frame(height: 20)

                // Risk badge
                HStack(spacing: 8) {
                    Image(systemName: riskIcon(insight.riskLevel))
                        .foregroundColor(Color(hex: insight.riskLevel.colorHex))
                    Text(insight.riskLevel.displayName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(hex: insight.riskLevel.colorHex))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color(hex: insight.riskLevel.colorHex).opacity(0.1))
                        .clipShape(Capsule())
                    Spacer()
                    Text("今日洞察")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: "9999AA"))
                }

                // Main response
                Text(insight.immediateResponse)
                    .font(.system(size: 16)).lineSpacing(8)
                    .foregroundColor(Color(hex: "2D224A"))

                // Suggestion card
                VStack(alignment: .leading, spacing: 8) {
                    Label("个性化建议", systemImage: "lightbulb.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(hex: "7B6CD5"))
                    Text(insight.personalizedSuggestion)
                        .font(.system(size: 14)).lineSpacing(6)
                        .foregroundColor(Color(hex: "555577"))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(hex: "7B6CD5").opacity(0.06))
                )

                // Contextual note
                if let note = insight.contextualNote {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 13))
                            .foregroundColor(Color(hex: "FFB84D"))
                        Text(note)
                            .font(.system(size: 13)).lineSpacing(5)
                            .foregroundColor(Color(hex: "888899"))
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(hex: "FFB84D").opacity(0.08))
                    )
                }

                // Detected pattern hint
                if let pattern = insight.detectedPattern {
                    HStack(spacing: 6) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "BBBBCC"))
                        Text(patternLabel(pattern))
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "BBBBCC"))
                    }
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .opacity(textOpacity)
        }
    }

    private func riskIcon(_ level: RiskLevel) -> String {
        switch level {
        case .normal:    return "checkmark.shield.fill"
        case .attention: return "exclamationmark.shield.fill"
        case .caution:   return "exclamationmark.triangle.fill"
        case .crisis:    return "heart.text.square.fill"
        }
    }

    private func patternLabel(_ pattern: DetectedPattern) -> String {
        switch pattern {
        case .consecutiveLow(let days):    return "已连续\(days)天低情绪"
        case .consecutiveHigh(let days):   return "连续\(days)天愉悦"
        case .volatility:                  return "情绪波动较大"
        case .rapidDecline:                return "情绪快速下滑"
        case .rapidImprovement:            return "情绪快速回升"
        case .triggerRecurrence(let t, _): return "'\(t)'反复出现"
        case .weekendEffect:               return "工作日/周末差异"
        case .eveningDip:                  return "晚间情绪偏低"
        case .recovery:                    return "从低点恢复中"
        }
    }

    @ViewBuilder
    private func comfortPage(for result: ComfortResult, index: Int) -> some View {
        switch result.type {
        case .breathing:
            breathingPage(result)
        case .action:
            actionPage(result)
        case .grounding:
            groundingPage(result)
        default:
            textPage(result)
        }
    }

    private func textPage(_ result: ComfortResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Spacer().frame(height: 20)

                HStack {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .foregroundColor(Color(hex: "7B6CD5"))
                    Text("文字安抚")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(hex: "7B6CD5"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color(hex: "7B6CD5").opacity(0.1))
                        .clipShape(Capsule())
                }

                Text(result.title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Color(hex: "2D224A"))

                Text(result.body)
                    .font(.system(size: 16)).lineSpacing(8)
                    .foregroundColor(Color(hex: "555577"))
                    .lineSpacing(6)

                Spacer()
            }
            .padding(.horizontal, 24)
            .opacity(textOpacity)
        }
    }

    private func breathingPage(_ result: ComfortResult) -> some View {
        VStack(spacing: 32) {
            HStack {
                Image(systemName: "wind")
                    .foregroundColor(Color(hex: "4ECDC4"))
                Text("呼吸引导")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(hex: "4ECDC4"))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(hex: "4ECDC4").opacity(0.1))
                    .clipShape(Capsule())
            }

            Text(result.title)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(Color(hex: "2D224A"))

            // Breathing animation circle
            ZStack {
                Circle()
                    .stroke(Color(hex: "4ECDC4").opacity(0.15), lineWidth: 3)
                    .frame(width: 180, height: 180)

                Circle()
                    .fill(Color(hex: "4ECDC4").opacity(breathingActive ? 0.3 : 0.1))
                    .frame(width: breathingActive ? 140 : 80, height: breathingActive ? 140 : 80)
                    .animation(.easeInOut(duration: 4), value: breathingActive)

                VStack(spacing: 6) {
                    Text(breathingPhase.isEmpty ? "准备开始" : breathingPhase)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(Color(hex: "2D224A"))
                    if breathingSeconds > 0 {
                        Text("\(breathingSeconds)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundColor(Color(hex: "4ECDC4"))
                    }
                }
            }

            // Control button
            Button(action: { breathingActive ? stopBreathing() : startBreathing(result) }) {
                HStack(spacing: 8) {
                    Image(systemName: breathingActive ? "stop.fill" : "play.fill")
                    Text(breathingActive ? "停止" : "开始呼吸练习")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "4ECDC4"), Color(hex: "6EDDD6")],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(Capsule())
            }

            Text(result.body)
                .font(.system(size: 14)).lineSpacing(6)
                .foregroundColor(Color(hex: "555577"))
                .padding(.horizontal, 24)
        }
        .padding(.horizontal, 24)
        .opacity(textOpacity)
    }

    private func actionPage(_ result: ComfortResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Spacer().frame(height: 20)

                HStack {
                    Image(systemName: "figure.walk")
                        .foregroundColor(Color(hex: "FFB84D"))
                    Text("微行动任务")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(hex: "FFB84D"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color(hex: "FFB84D").opacity(0.1))
                        .clipShape(Capsule())
                }

                Text(result.title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Color(hex: "2D224A"))

                // Task card
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: "FFB84D").opacity(0.2))
                                .frame(width: 48, height: 48)
                            Image(systemName: "checkmark")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color(hex: "FFB84D"))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("现在就试试")
                                .font(.system(size: 13))
                                .foregroundColor(Color(hex: "FFB84D"))
                            Text("1-5分钟即可完成")
                                .font(.system(size: 12))
                                .foregroundColor(Color(hex: "BBBBCC"))
                        }
                    }

                    Text(result.body)
                        .font(.system(size: 15)).lineSpacing(6)
                        .foregroundColor(Color(hex: "555577"))
                }
                .padding(20)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.white)
                        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
                )

                Spacer()
            }
            .padding(.horizontal, 24)
            .opacity(textOpacity)
        }
    }

    private func groundingPage(_ result: ComfortResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Spacer().frame(height: 20)

                HStack {
                    Image(systemName: "hand.point.up.left.fill")
                        .foregroundColor(Color(hex: "FF6B6B"))
                    Text("接地技巧")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(hex: "FF6B6B"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color(hex: "FF6B6B").opacity(0.1))
                        .clipShape(Capsule())
                }

                Text(result.title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Color(hex: "2D224A"))

                Text(result.body)
                    .font(.system(size: 15)).lineSpacing(8)
                    .foregroundColor(Color(hex: "555577"))

                if let steps = result.steps {
                    VStack(spacing: 12) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .top, spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(Color(hex: "FF6B6B").opacity(0.15))
                                        .frame(width: 28, height: 28)
                                    Text("\(index + 1)")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(Color(hex: "FF6B6B"))
                                }
                                Text(step)
                                    .font(.system(size: 14))
                                    .foregroundColor(Color(hex: "555577"))
                                    .padding(.top, 3)
                            }
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.white)
                    )
                }

                Spacer()
            }
            .padding(.horizontal, 24)
            .opacity(textOpacity)
        }
    }

    private var pageIndicator: some View {
        let total = comfortResults.count + (dailyInsight != nil ? 1 : 0)
        return HStack(spacing: 8) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(i == selectedTab ? Color(hex: "7B6CD5") : Color(hex: "DDDDEE"))
                    .frame(width: i == selectedTab ? 20 : 6, height: 6)
                    .animation(.spring(), value: selectedTab)
            }
        }
        .padding(.vertical, 12)
    }

    private var feedbackSection: some View {
        HStack(spacing: 20) {
            Button(action: {
                if let id = entryId {
                    PersistenceController.shared.updateFeedback(entryId: id, feedback: "有用")
                }
                parentDismiss()
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "hand.thumbsup.fill")
                    Text("有用")
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color(hex: "4CAF50"))
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color(hex: "4CAF50").opacity(0.1))
                .clipShape(Capsule())
            }

            Button(action: {
                if let id = entryId {
                    PersistenceController.shared.updateFeedback(entryId: id, feedback: "没用")
                }
                let total = comfortResults.count + (dailyInsight != nil ? 1 : 0)
                if selectedTab < total - 1 {
                    withAnimation { selectedTab += 1 }
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "hand.thumbsdown.fill")
                    Text("没用")
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color(hex: "9999AA"))
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color(hex: "9999AA").opacity(0.1))
                .clipShape(Capsule())
            }
        }
        .padding(.vertical, 12)
        .padding(.bottom, 24)
    }

    // MARK: - Breathing

    private func startBreathing(_ result: ComfortResult) {
        guard let pattern = result.breathingPattern else { return }
        breathingActive = true

        let times = pattern.components(separatedBy: "-").compactMap { Int($0) }
        guard times.count >= 3 else { return }

        var cycleIndex = 0
        let totalCycles = result.breathingCycles

        func runCycle() {
            guard breathingActive, cycleIndex < totalCycles else {
                stopBreathing()
                return
            }

            let inhale = times[0]
            let hold = times[1]
            let exhale = times[2]
            let postHold = times.count >= 4 ? times[3] : nil

            breathingPhase = "吸气"
            breathingSeconds = inhale
            countdown(from: inhale) {
                guard breathingActive else { return }
                breathingPhase = "屏息"
                breathingSeconds = hold
                countdown(from: hold) {
                    guard breathingActive else { return }
                    breathingPhase = "呼气"
                    breathingSeconds = exhale
                    countdown(from: exhale) {
                        guard breathingActive else { return }
                        if let ph = postHold {
                            breathingPhase = "屏息"
                            breathingSeconds = ph
                            countdown(from: ph) {
                                cycleIndex += 1
                                runCycle()
                            }
                        } else {
                            cycleIndex += 1
                            runCycle()
                        }
                    }
                }
            }
        }

        runCycle()
    }

    private func countdown(from seconds: Int, completion: @escaping () -> Void) {
        var remaining = seconds
        breathingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            remaining -= 1
            breathingSeconds = max(remaining, 0)
            if remaining <= 0 {
                timer.invalidate()
                completion()
            }
        }
    }

    private func stopBreathing() {
        breathingActive = false
        breathingTimer?.invalidate()
        breathingTimer = nil
        breathingPhase = ""
        breathingSeconds = 0
    }
}
