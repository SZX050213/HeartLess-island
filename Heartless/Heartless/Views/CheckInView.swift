import SwiftUI

struct CheckInView: View {
    @Binding var isPresented: Bool
    @Environment(\.managedObjectContext) private var viewContext

    @State private var currentStep = 0
    @State private var intensity: Double = 5
    @State private var selectedTags: Set<String> = []
    @State private var triggerEvent: String = ""
    @State private var showComfort = false
    @State private var comfortResults: [ComfortResult] = []
    @State private var isEmergency = false
    @State private var currentEntryId: UUID?
    @State private var dailyInsight: DailyInsight?

    private let emotionTags = ["平静", "愉悦", "满足", "焦虑", "低落", "烦躁", "疲惫", "委屈"]

    private let intensityColors: [Color] = [
        Color(hex: "FF6B6B"), Color(hex: "FF8E72"), Color(hex: "FFB066"),
        Color(hex: "FFCC5C"), Color(hex: "FFE066"), Color(hex: "CCE05E"),
        Color(hex: "80D66A"), Color(hex: "5CC97A"), Color(hex: "4DBD7A"),
        Color(hex: "4CAF50")
    ]

    private func safeIntensityColor() -> Color {
        let index = Int(intensity) - 1
        guard index >= 0, index < intensityColors.count else { return .gray }
        return intensityColors[index]
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color(hex: "F8F7FC").ignoresSafeArea()

                VStack(spacing: 0) {
                    // Progress indicator
                    stepProgressBar

                    // Step content
                    ScrollView {
                        VStack(spacing: 24) {
                            switch currentStep {
                            case 0: intensityStep
                            case 1: tagsStep
                            case 2: triggerStep
                            default: EmptyView()
                            }
                        }
                        .padding(24)
                    }

                    // Bottom button
                    bottomButton
                }
            }
            .navigationTitle(navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { isPresented = false }
                        .foregroundColor(Color(hex: "9999AA"))
                }
                if currentStep > 0 {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("上一步") { withAnimation { currentStep -= 1 } }
                            .foregroundColor(Color(hex: "7B6CD5"))
                    }
                }
            }
            .sheet(isPresented: $showComfort) {
                ComfortView(
                    comfortResults: comfortResults,
                    isEmergency: isEmergency,
                    intensity: Int16(intensity),
                    tags: Array(selectedTags),
                    triggerEvent: triggerEvent,
                    entryId: currentEntryId,
                    dailyInsight: dailyInsight,
                    isPresented: $showComfort,
                    parentDismiss: { isPresented = false }
                )
            }
        }
    }

    // MARK: - Step Progress

    private var stepProgressBar: some View {
        HStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(i <= currentStep ? Color(hex: "7B6CD5") : Color(hex: "E8E5F5"))
                    .frame(height: 3)
                    .padding(.horizontal, 3)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }

    // MARK: - Step 0: Intensity

    private var intensityStep: some View {
        VStack(spacing: 32) {
            VStack(spacing: 8) {
                Text("现在感觉怎么样？")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color(hex: "2D224A"))
                Text("滑动选择情绪强度")
                    .font(.system(size: 14))
                    .foregroundColor(Color(hex: "9999AA"))
            }
            .padding(.top, 20)

            // Intensity display
            ZStack {
                Circle()
                    .stroke(Color(hex: "E8E5F5"), lineWidth: 12)
                    .frame(width: 180, height: 180)

                Circle()
                    .trim(from: 0, to: intensity / 10.0)
                    .stroke(
                        safeIntensityColor(),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 180, height: 180)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: intensity)

                VStack(spacing: 4) {
                    Text("\(Int(intensity))")
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundColor(safeIntensityColor())
                    Text("分")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "9999AA"))
                }
            }
            .padding(.vertical, 20)

            // Slider
            VStack(spacing: 8) {
                Slider(value: $intensity, in: 1...10, step: 1)
                    .accentColor(safeIntensityColor())

                HStack {
                    Text("极度低落")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "BBBBCC"))
                    Spacer()
                    Text("极度愉悦")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "BBBBCC"))
                }
            }

            if intensity <= 3 {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.white)
                    Text("检测到较低情绪值，完成打卡后将触发紧急安抚")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                }
                .padding(12)
                .background(Color.orange)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    // MARK: - Step 1: Tags

    private var tagsStep: some View {
        VStack(spacing: 28) {
            VStack(spacing: 8) {
                Text("哪种情绪最能描述现在的你？")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Color(hex: "2D224A"))
                Text("可选1-3个标签")
                    .font(.system(size: 14))
                    .foregroundColor(Color(hex: "9999AA"))
            }
            .padding(.top, 20)

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ], spacing: 12) {
                ForEach(emotionTags, id: \.self) { tag in
                    Button(action: { toggleTag(tag) }) {
                        HStack(spacing: 6) {
                            Text(tagEmoji(tag))
                                .font(.system(size: 20))
                            Text(tag)
                                .font(.system(size: 15, weight: .medium))
                        }
                        .foregroundColor(selectedTags.contains(tag) ? .white : Color(hex: "555577"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(selectedTags.contains(tag) ? Color(hex: "7B6CD5") : .white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(selectedTags.contains(tag) ? Color.clear : Color(hex: "E8E5F5"), lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    // MARK: - Step 2: Trigger

    private var triggerStep: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Text("发生了什么？")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color(hex: "2D224A"))
                Text("选填，一句话就够了")
                    .font(.system(size: 14))
                    .foregroundColor(Color(hex: "9999AA"))
            }
            .padding(.top, 20)

            VStack(spacing: 16) {
                TextEditor(text: $triggerEvent)
                    .frame(height: 140)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color(hex: "E8E5F5"), lineWidth: 1)
                            )
                    )
                    .font(.system(size: 15))
                    .overlay(
                        Group {
                            if triggerEvent.isEmpty {
                                Text("比如：今天加班被领导批评了，感觉很委屈...")
                                    .font(.system(size: 14))
                                    .foregroundColor(Color(hex: "CCCCDD"))
                                    .padding(.horizontal, 20)
                                    .padding(.top, 22)
                                    .allowsHitTesting(false)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            }
                        }
                    )

                // Quick suggestions
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickSuggestions, id: \.self) { suggestion in
                            Button(action: { triggerEvent = suggestion }) {
                                Text(suggestion)
                                    .font(.system(size: 12))
                                    .foregroundColor(Color(hex: "7B6CD5"))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color(hex: "7B6CD5").opacity(0.08))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Bottom Button

    private var bottomButton: some View {
        VStack(spacing: 0) {
            Divider()
            Button(action: handleNext) {
                Text(currentStep < 2 ? "下一步" : "完成打卡")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: "7B6CD5"), Color(hex: "9B8FE8")],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
            }
            .disabled(currentStep == 2 && selectedTags.isEmpty) // Allow triggerEvent to be empty
        }
        .background(.white)
    }

    // MARK: - Actions

    private var navTitle: String {
        switch currentStep {
        case 0: return "情绪强度"
        case 1: return "情绪标签"
        case 2: return "触发事件"
        default: return "情绪打卡"
        }
    }

    private func toggleTag(_ tag: String) {
        if selectedTags.contains(tag) {
            selectedTags.remove(tag)
        } else if selectedTags.count < 3 {
            selectedTags.insert(tag)
        } else {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }
    }

    private func handleNext() {
        if currentStep < 2 {
            withAnimation { currentStep += 1 }
        } else {
            completeCheckIn()
        }
    }

    private func completeCheckIn() {
        let entry = PersistenceController.shared.createMoodEntry(
            intensity: Int16(intensity),
            tags: Array(selectedTags),
            triggerEvent: triggerEvent.isEmpty ? nil : triggerEvent,
            note: nil
        )
        currentEntryId = entry.id

        if intensity <= 3 {
            isEmergency = true
            comfortResults = ComfortEngine.shared.getEmergencyResources(context: PersistenceController.shared)
        } else {
            let tags = selectedTags.isEmpty ? ["低落"] : Array(selectedTags)
            comfortResults = ComfortEngine.shared.matchComfort(
                emotionTags: tags,
                intensity: Int16(intensity),
                triggerEvent: triggerEvent.isEmpty ? nil : triggerEvent,
                context: PersistenceController.shared
            )
        }

        if let first = comfortResults.first, let entryId = entry.id {
            PersistenceController.shared.updateComfort(
                entryId: entryId,
                comfortType: first.type.rawValue,
                comfortContent: first.title
            )
        }

        dailyInsight = EmotionAnalyzer.shared.analyzeDaily(entry: entry)
        showComfort = true
    }

    private func tagEmoji(_ tag: String) -> String {
        switch tag {
        case "平静": return "😌"
        case "愉悦": return "😊"
        case "满足": return "😋"
        case "焦虑": return "😰"
        case "低落": return "😔"
        case "烦躁": return "😤"
        case "疲惫": return "😫"
        case "委屈": return "🥺"
        default: return "💭"
        }
    }

    private var quickSuggestions: [String] {
        switch Array(selectedTags).first {
        case "焦虑": return ["工作deadline快到了", "明天的演讲让我紧张", "有很多事还没做完"]
        case "低落": return ["一个人待了一整天", "感觉做什么都没意思", "和朋友闹矛盾了"]
        case "烦躁": return ["被打扰了无数次", "事情进行得不顺利", "环境太嘈杂了"]
        case "疲惫": return ["连续加班好几天了", "昨晚没睡好", "身体被掏空"]
        case "委屈": return ["明明不是我的错", "感觉被误解了", "付出的努力没人看到"]
        default: return ["今天发生了一些事", "说不清为什么", "就是突然有这样的感觉"]
        }
    }
}
