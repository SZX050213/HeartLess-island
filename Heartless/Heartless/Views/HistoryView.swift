import SwiftUI

struct HistoryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \MoodEntry.createdAt, ascending: false)],
        animation: .default
    ) private var entries: FetchedResults<MoodEntry>

    @State private var selectedMonth = Date()
    @State private var showCalendar = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Month selector
                monthSelector

                // Mood chart
                moodChartSection

                // Entry list
                entryList
            }
            .background(Color(hex: "F8F7FC").ignoresSafeArea())
            .navigationTitle("情绪记录")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var monthSelector: some View {
        HStack {
            Button(action: {
                selectedMonth = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
            }) {
                Image(systemName: "chevron.left")
                    .foregroundColor(Color(hex: "7B6CD5"))
            }

            Spacer()

            Text(monthYearString)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(hex: "2D224A"))

            Spacer()

            Button(action: {
                selectedMonth = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
            }) {
                Image(systemName: "chevron.right")
                    .foregroundColor(currentMonth ? Color(hex: "DDDDEE") : Color(hex: "7B6CD5"))
            }
            .disabled(currentMonth)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private var moodChartSection: some View {
        let monthEntries = entriesForMonth
        return VStack(spacing: 8) {
            if monthEntries.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "calendar.badge.plus")
                        .font(.system(size: 32))
                        .foregroundColor(Color(hex: "CCCCDD"))
                    Text("本月暂无记录")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "BBBBCC"))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            } else {
                // Mini chart
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(daysInMonth, id: \.self) { day in
                        let entriesForDay = monthEntries.filter {
                            Calendar.current.component(.day, from: $0.createdAt ?? Date()) == day
                        }
                        let avgIntensity = entriesForDay.isEmpty ? 0 :
                            Double(entriesForDay.reduce(0) { $0 + $1.intensity }) / Double(entriesForDay.count)

                        VStack(spacing: 3) {
                            Circle()
                                .fill(avgIntensity > 0 ? intensityColor(Double(avgIntensity)) : Color(hex: "EEEEF5"))
                                .frame(width: avgIntensity > 0 ? max(CGFloat(avgIntensity) * 2, 4) : 3,
                                       height: avgIntensity > 0 ? max(CGFloat(avgIntensity) * 2, 4) : 3)
                            if day % 5 == 1 || day == 1 {
                                Text("\(day)")
                                    .font(.system(size: 8))
                                    .foregroundColor(Color(hex: "CCCCDD"))
                            }
                        }
                    }
                }
                .frame(height: 30)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

                // Stats row
                HStack(spacing: 24) {
                    statItem(label: "打卡天数", value: "\(monthEntries.count)天")
                    statItem(label: "情绪均值", value: String(format: "%.1f 分", monthAvg(monthEntries)))
                    statItem(label: "主要情绪", value: dominantEmotion(monthEntries))
                }
                .padding(.bottom, 8)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(.white))
        .padding(.horizontal, 16)
        .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
    }

    private var entryList: some View {
        List {
            let monthEntries = entriesForMonth
            if monthEntries.isEmpty {
                Section {
                    Text("开始你的第一次情绪打卡吧")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "BBBBCC"))
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
            } else {
                ForEach(groupedEntries, id: \.0) { dateKey, dayEntries in
                    Section(header: Text(dateKey).font(.system(size: 13, weight: .medium)).foregroundColor(Color(hex: "9999AA"))) {
                        ForEach(dayEntries, id: \.id) { entry in
                            HistoryRow(entry: entry)
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                PersistenceController.shared.deleteEntry(dayEntries[index])
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    // MARK: - Helpers

    private func statItem(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Color(hex: "2D224A"))
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(Color(hex: "BBBBCC"))
        }
    }

    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年M月"
        return formatter.string(from: selectedMonth)
    }

    private var currentMonth: Bool {
        Calendar.current.isDate(selectedMonth, equalTo: Date(), toGranularity: .month)
    }

    private var entriesForMonth: [MoodEntry] {
        entries.filter {
            Calendar.current.isDate($0.createdAt ?? Date(), equalTo: selectedMonth, toGranularity: .month)
        }
    }

    private var groupedEntries: [(String, [MoodEntry])] {
        let sorted = entriesForMonth.sorted { ($0.createdAt ?? Date()) > ($1.createdAt ?? Date()) }
        let grouped = Dictionary(grouping: sorted) { entry -> String in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = "M月d日 EEEE"
            return formatter.string(from: entry.createdAt ?? Date())
        }
        return grouped.sorted { $0.key > $1.key }
    }

    private var daysInMonth: [Int] {
        let range = Calendar.current.range(of: .day, in: .month, for: selectedMonth)!
        return Array(range)
    }

    private func intensityColor(_ value: Double) -> Color {
        switch value {
        case ...3: return Color(hex: "FF6B6B")
        case 4...6: return Color(hex: "FFB84D")
        case 7...: return Color(hex: "4CAF50")
        default: return .gray
        }
    }

    private func monthAvg(_ entries: [MoodEntry]) -> Double {
        guard !entries.isEmpty else { return 0 }
        return Double(entries.reduce(0) { $0 + $1.intensity }) / Double(entries.count)
    }

    private func dominantEmotion(_ entries: [MoodEntry]) -> String {
        var counts: [String: Int] = [:]
        for entry in entries {
            let tags = (entry.tags ?? "").components(separatedBy: ",").filter { !$0.isEmpty }
            for tag in tags { counts[tag, default: 0] += 1 }
        }
        guard let maxEntry = counts.max(by: { a, b in
            if a.value == b.value { return a.key > b.key }
            return a.value < b.value
        }) else { return "--" }
        return maxEntry.key
    }
}

// MARK: - History Row

struct HistoryRow: View {
    let entry: MoodEntry

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(intensityColor.opacity(0.2))
                    .frame(width: 40, height: 40)
                Text("\(entry.intensity)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(intensityColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    ForEach(tags, id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "7B6CD5"))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(hex: "7B6CD5").opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
                if let trigger = entry.triggerEvent, !trigger.isEmpty {
                    Text(trigger)
                        .font(.system(size: 13))
                        .foregroundColor(Color(hex: "9999AA"))
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(timeText)
                .font(.system(size: 11))
                .foregroundColor(Color(hex: "CCCCDD"))
        }
        .padding(.vertical, 4)
    }

    private var tags: [String] {
        (entry.tags ?? "").components(separatedBy: ",").filter { !$0.isEmpty }
    }

    private var timeText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: entry.createdAt ?? Date())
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
