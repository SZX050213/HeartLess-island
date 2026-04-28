import SwiftUI

struct WeeklyReportView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var enhancedInsight: EnhancedWeeklyInsight?
    @State private var selectedWeekStart: Date = Self.weekStart()

    private var summary: EmotionSummary? { enhancedInsight?.summary }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    weekSelector

                    if let summary = summary, !summary.isEmpty {
                        overviewCard(summary)
                        trendCard(summary)
                        tagsCard(summary)

                        if let enhanced = enhancedInsight {
                            enhancedInsightCard(enhanced)
                        }

                        highlightsCard(summary)
                    } else {
                        emptyState
                    }
                }
                .padding()
            }
            .background(Color(hex: "F8F7FC").ignoresSafeArea())
            .navigationTitle("情绪复盘")
            .navigationBarTitleDisplayMode(.large)
            .onAppear(perform: loadData)
            .onChange(of: selectedWeekStart) { _ in loadData() }
        }
    }

    private var weekSelector: some View {
        HStack {
            Button(action: {
                selectedWeekStart = Calendar.current.date(byAdding: .day, value: -7, to: selectedWeekStart) ?? selectedWeekStart
            }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(Color(hex: "7B6CD5"))
            }

            Spacer()

            VStack(spacing: 2) {
                Text(weekRangeText)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(hex: "2D224A"))
                Text(isCurrentWeek ? "本周" : "")
                    .font(.system(size: 11))
                    .foregroundColor(Color(hex: "7B6CD5"))
            }

            Spacer()

            Button(action: {
                let next = Calendar.current.date(byAdding: .day, value: 7, to: selectedWeekStart) ?? selectedWeekStart
                if next <= Self.weekStart() {
                    selectedWeekStart = next
                }
            }) {
                Image(systemName: "chevron.right")
                    .foregroundColor(isCurrentWeek ? Color(hex: "DDDDEE") : Color(hex: "7B6CD5"))
            }
            .disabled(isCurrentWeek)
        }
        .padding(.horizontal, 8)
    }

    private func overviewCard(_ summary: EmotionSummary) -> some View {
        VStack(spacing: 20) {
            // Average intensity circle
            ZStack {
                Circle()
                    .stroke(Color(hex: "E8E5F5"), lineWidth: 10)
                    .frame(width: 140, height: 140)

                Circle()
                    .trim(from: 0, to: CGFloat(summary.averageIntensity / 10.0))
                    .stroke(
                        avgColor(summary.averageIntensity),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .frame(width: 140, height: 140)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 2) {
                    Text(String(format: "%.1f", summary.averageIntensity))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundColor(avgColor(summary.averageIntensity))
                    Text("周均值")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: "9999AA"))
                }
            }

            // Stats row
            HStack(spacing: 0) {
                statItem(icon: "arrow.up.heart.fill", label: "高光时刻", value: "\(summary.highMoments.count)次", color: Color(hex: "4CAF50"))
                Divider().frame(height: 40)
                statItem(icon: "arrow.down.heart.fill", label: "低谷时刻", value: "\(summary.lowMoments.count)次", color: Color(hex: "FF6B6B"))
                Divider().frame(height: 40)
                statItem(icon: "chart.line.uptrend.xyaxis", label: "总体趋势", value: summary.trend.rawValue, color: Color(hex: "7B6CD5"))
            }
            .padding(.vertical, 8)
        }
        .padding(24)
        .background(RoundedRectangle(cornerRadius: 20).fill(.white))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }

    private func trendCard(_ summary: EmotionSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("趋势分析", systemImage: "chart.line.uptrend.xyaxis")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(hex: "2D224A"))

            HStack(spacing: 4) {
                switch summary.trend {
                case .improving:
                    Image(systemName: "arrow.up.circle.fill")
                        .foregroundColor(Color(hex: "4CAF50"))
                    Text("情绪趋势向好，后半周状态有所提升。你做得很好，继续保持！")
                        .font(.system(size: 14)).lineSpacing(5)
                        .foregroundColor(Color(hex: "555577"))
                case .declining:
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundColor(Color(hex: "FFB84D"))
                    Text("最近可能有些压力在累积。试着给自己安排一些休息时间，减少压力源。")
                        .font(.system(size: 14)).lineSpacing(5)
                        .foregroundColor(Color(hex: "555577"))
                case .stable:
                    Image(systemName: "equal.circle.fill")
                        .foregroundColor(Color(hex: "7B6CD5"))
                    Text("情绪走势平稳。这种稳定本身就是一种力量，说明你有良好的情绪调节能力。")
                        .font(.system(size: 14)).lineSpacing(5)
                        .foregroundColor(Color(hex: "555577"))
                }
                Spacer()
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 16).fill(.white))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }

    private func tagsCard(_ summary: EmotionSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("高频情绪", systemImage: "tag.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(hex: "2D224A"))

            if summary.dominantTags.isEmpty {
                Text("暂无数据")
                    .font(.system(size: 13))
                    .foregroundColor(Color(hex: "BBBBCC"))
            } else {
                HStack(spacing: 8) {
                    ForEach(summary.dominantTags, id: \.tag) { item in
                        VStack(spacing: 4) {
                            Text(item.tag)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color(hex: "7B6CD5"))
                            Text("\(item.count)次")
                                .font(.system(size: 11))
                                .foregroundColor(Color(hex: "BBBBCC"))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(hex: "7B6CD5").opacity(0.08))
                        )
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(.white))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }

    private func enhancedInsightCard(_ insight: EnhancedWeeklyInsight) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Risk level badge
            HStack {
                Label("本周洞察", systemImage: "lightbulb.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(hex: "2D224A"))
                Spacer()
                Text(insight.risk.level.displayName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color(hex: insight.risk.level.colorHex))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(hex: insight.risk.level.colorHex).opacity(0.1))
                    .clipShape(Capsule())
            }

            // Narrative text
            Text(insight.narrativeText)
                .font(.system(size: 14)).lineSpacing(7)
                .foregroundColor(Color(hex: "555577"))

            // Personalized tips
            if !insight.personalizedTips.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("每周建议", systemImage: "sparkles")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color(hex: "7B6CD5"))
                    ForEach(insight.personalizedTips, id: \.self) { tip in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(Color(hex: "7B6CD5"))
                                .frame(width: 5, height: 5)
                                .padding(.top, 6)
                            Text(tip)
                                .font(.system(size: 13)).lineSpacing(5)
                                .foregroundColor(Color(hex: "666677"))
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(
                    colors: [Color(hex: "FFFDF5"), Color(hex: "FFF8E8")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
        )
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }

    private func highlightsCard(_ summary: EmotionSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if !summary.highMoments.isEmpty {
                Label("高光时刻", systemImage: "sparkles")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(hex: "2D224A"))

                ForEach(summary.highMoments.prefix(3), id: \.id) { entry in
                    HStack {
                        Circle()
                            .fill(Color(hex: "4CAF50"))
                            .frame(width: 8, height: 8)
                        Text(entry.triggerEvent ?? "心情不错")
                            .font(.system(size: 14))
                            .foregroundColor(Color(hex: "555577"))
                        Spacer()
                        Text("\(entry.intensity)分")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(hex: "4CAF50"))
                    }
                }
            }

            if !summary.lowMoments.isEmpty {
                Label("低谷时刻", systemImage: "cloud.rain.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(hex: "2D224A"))
                    .padding(.top, 8)

                ForEach(summary.lowMoments.prefix(3), id: \.id) { entry in
                    HStack {
                        Circle()
                            .fill(Color(hex: "FF6B6B"))
                            .frame(width: 8, height: 8)
                        Text(entry.triggerEvent ?? "心情低落")
                            .font(.system(size: 14))
                            .foregroundColor(Color(hex: "555577"))
                        Spacer()
                        Text("\(entry.intensity)分")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(hex: "FF6B6B"))
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(.white))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 48))
                .foregroundColor(Color(hex: "DDDDEE"))
                .padding(.top, 60)

            Text("本周暂无数据")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(Color(hex: "BBBBCC"))

            Text("坚持打卡一周后\n这里会出现你的情绪复盘报告")
                .font(.system(size: 14))
                .foregroundColor(Color(hex: "CCCCDD"))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    // MARK: - Helpers

    private func statItem(icon: String, label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(color)
            Text(value)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(Color(hex: "2D224A"))
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(Color(hex: "BBBBCC"))
        }
        .frame(maxWidth: .infinity)
    }

    private static func weekStart() -> Date {
        let calendar = Calendar.current
        let today = Date()
        var startOfWeek = Date()
        var interval: TimeInterval = 0
        calendar.dateInterval(of: .weekOfYear, start: &startOfWeek, interval: &interval, for: today)
        return startOfWeek
    }

    private var weekRangeText: String {
        let end = Calendar.current.date(byAdding: .day, value: 6, to: selectedWeekStart) ?? selectedWeekStart
        let formatter = DateFormatter()
        formatter.dateFormat = "M.d"
        return "\(formatter.string(from: selectedWeekStart)) - \(formatter.string(from: end))"
    }

    private var isCurrentWeek: Bool {
        Calendar.current.isDate(selectedWeekStart, equalTo: Self.weekStart(), toGranularity: .day)
    }

    private func loadData() {
        let end = Calendar.current.date(byAdding: .day, value: 7, to: selectedWeekStart) ?? selectedWeekStart
        let entries = PersistenceController.shared.fetchEntries(from: selectedWeekStart, to: end)

        let lastWeekStart = Calendar.current.date(byAdding: .day, value: -7, to: selectedWeekStart) ?? selectedWeekStart
        let lastWeekEnd = Calendar.current.date(byAdding: .day, value: 7, to: lastWeekStart) ?? lastWeekStart
        let lastWeekEntries = PersistenceController.shared.fetchEntries(from: lastWeekStart, to: lastWeekEnd)

        if entries.isEmpty {
            enhancedInsight = nil
        } else {
            enhancedInsight = EmotionAnalyzer.shared.analyzeWeekEnhanced(entries, lastWeekEntries: lastWeekEntries)
        }
    }

    private func avgColor(_ value: Double) -> Color {
        switch value {
        case ...3: return Color(hex: "FF6B6B")
        case 4...6: return Color(hex: "FFB84D")
        case 7...: return Color(hex: "4CAF50")
        default: return .gray
        }
    }
}
