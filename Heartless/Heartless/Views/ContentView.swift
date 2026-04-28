import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var showCheckIn = false
    @State private var showEmergency = false

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                HomeView(showCheckIn: $showCheckIn, showEmergency: $showEmergency)
                    .tabItem {
                        Image(systemName: "house.fill")
                        Text("首页")
                    }
                    .tag(0)

                HistoryView()
                    .tabItem {
                        Image(systemName: "calendar")
                        Text("记录")
                    }
                    .tag(1)

                WeeklyReportView()
                    .tabItem {
                        Image(systemName: "chart.bar.fill")
                        Text("复盘")
                    }
                    .tag(2)
            }
            .accentColor(Color(hex: "7B6CD5"))

            // Floating check-in button
            VStack {
                Spacer()
                Button(action: { showCheckIn = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 18))
                        Text("情绪打卡")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: "7B6CD5"), Color(hex: "9B8FE8")],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(Capsule())
                    .shadow(color: Color(hex: "7B6CD5").opacity(0.4), radius: 12, y: 4)
                }
                .padding(.bottom, 100)
            }
        }
        .sheet(isPresented: $showCheckIn) {
            CheckInView(isPresented: $showCheckIn)
        }
        .sheet(isPresented: $showEmergency) {
            EmergencyView(isPresented: $showEmergency)
        }
    }
}

// MARK: - Home View

struct HomeView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var showCheckIn: Bool
    @Binding var showEmergency: Bool

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \MoodEntry.createdAt, ascending: false)],
        predicate: NSPredicate(format: "createdAt >= %@", Calendar.current.startOfDay(for: Date()) as NSDate),
        animation: .default
    ) private var todayEntries: FetchedResults<MoodEntry>

    @State private var riskBanner: DailyInsight?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection

                    if let banner = riskBanner, banner.riskLevel >= .caution {
                        riskAwarenessBanner(banner)
                    }

                    todayStatusSection

                    emergencyButton

                    recentComfortSection
                }
                .padding()
            }
            .background(Color(hex: "F8F7FC").ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .onAppear { refreshRiskBanner() }
    }

    private func refreshRiskBanner() {
        let allEntries = PersistenceController.shared.fetchAllEntries()
        if let latest = allEntries.first {
            riskBanner = EmotionAnalyzer.shared.analyzeDaily(entry: latest)
        }
    }

    private func riskAwarenessBanner(_ insight: DailyInsight) -> some View {
        Button(action: { showEmergency = true }) {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.shield.fill")
                    .font(.system(size: 22))
                    .foregroundColor(Color(hex: insight.riskLevel.colorHex))
                VStack(alignment: .leading, spacing: 4) {
                    Text("我们注意到你最近有些不容易")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color(hex: "2D224A"))
                    Text("点击打开情绪急救箱，或继续往下看最近的安抚内容")
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: "888899"))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color(hex: "BBBBCC"))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(hex: insight.riskLevel.colorHex).opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(hex: insight.riskLevel.colorHex).opacity(0.2), lineWidth: 1)
                    )
            )
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingMessage)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(Color(hex: "2D224A"))
            Text("你的情绪，总有归处")
                .font(.system(size: 14))
                .foregroundColor(Color(hex: "9999AA"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var todayStatusSection: some View {
        VStack(spacing: 12) {
            if todayEntries.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 36))
                        .foregroundColor(Color(hex: "7B6CD5"))
                    Text("今天还没有记录心情")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(Color(hex: "555577"))
                    Text("花10秒钟，和自己打个招呼吧")
                        .font(.system(size: 13))
                        .foregroundColor(Color(hex: "9999AA"))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.white)
                        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
                )
                .onTapGesture { showCheckIn = true }
            } else if let firstEntry = todayEntries.first {
                TodayMoodCard(entry: firstEntry)
            }
        }
    }

    private var emergencyButton: some View {
        Button(action: { showEmergency = true }) {
            HStack(spacing: 10) {
                Image(systemName: "sos")
                    .font(.system(size: 16, weight: .semibold))
                Text("情绪急救箱")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [Color(hex: "FF6B6B"), Color(hex: "FF8E8E")],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var recentComfortSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近的安抚")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(Color(hex: "2D224A"))

            let recentEntries = PersistenceController.shared.fetchAllEntries().prefix(3)
            if recentEntries.isEmpty {
                Text("完成打卡后会在这里看到你的专属安抚内容")
                    .font(.system(size: 13))
                    .foregroundColor(Color(hex: "9999AA"))
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
            } else {
                ForEach(Array(recentEntries), id: \.id) { entry in
                    RecentComfortRow(entry: entry)
                }
            }
        }
    }

    private var greetingMessage: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6..<12: return "早安"
        case 12..<14: return "午后好"
        case 14..<18: return "下午好"
        case 18..<23: return "晚上好"
        default: return "夜深了"
        }
    }
}

// MARK: - Sub-views

struct TodayMoodCard: View {
    let entry: MoodEntry

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Label("今日已打卡", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color(hex: "4CAF50"))
                    Text(moodSummary)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Color(hex: "2D224A"))
                }
                Spacer()

                ZStack {
                    Circle()
                        .stroke(Color(hex: "E8E5F5"), lineWidth: 6)
                        .frame(width: 56, height: 56)

                    Circle()
                        .trim(from: 0, to: CGFloat(entry.intensity) / 10.0)
                        .stroke(
                            intensityColor,
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .frame(width: 56, height: 56)
                        .rotationEffect(.degrees(-90))

                    Text("\(entry.intensity)")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(intensityColor)
                }
            }

            if let tags = entry.tags, !tags.isEmpty {
                HStack(spacing: 6) {
                    ForEach(tags.components(separatedBy: ","), id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "7B6CD5"))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color(hex: "7B6CD5").opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
            }

            if entry.isEmergency {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("已触发情绪急救")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.orange)
                }
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.white)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    private var moodSummary: String {
        switch entry.intensity {
        case 1...3: return "今天有点难熬"
        case 4...6: return "今天还算平稳"
        case 7...8: return "今天心情不错"
        case 9...10: return "今天超级棒"
        default: return "已记录"
        }
    }

    private var intensityColor: Color {
        switch entry.intensity {
        case 1...3: return Color(hex: "FF6B6B")
        case 4...6: return Color(hex: "FFB84D")
        case 7...: return Color(hex: "4CAF50")
        default: return .gray
        }
    }
}

struct RecentComfortRow: View {
    let entry: MoodEntry

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(intensityColor.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay(
                    Text("\(entry.intensity)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(intensityColor)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(tagsText)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color(hex: "2D224A"))
                if let trigger = entry.triggerEvent, !trigger.isEmpty {
                    Text(trigger)
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: "9999AA"))
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(timeText)
                .font(.system(size: 11))
                .foregroundColor(Color(hex: "BBBBCC"))
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.white)
        )
    }

    private var tagsText: String {
        entry.tags?.components(separatedBy: ",").joined(separator: " · ") ?? "心情记录"
    }

    private var timeText: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.localizedString(for: entry.createdAt ?? Date(), relativeTo: Date())
    }

    private var intensityColor: Color {
        switch entry.intensity {
        case 1...3: return Color(hex: "FF6B6B")
        case 4...6: return Color(hex: "FFB84D")
        case 7...: return Color(hex: "4CAF50")
        default: return .gray
        }
    }
}
