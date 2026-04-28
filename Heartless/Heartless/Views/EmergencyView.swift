import SwiftUI

struct EmergencyView: View {
    @Binding var isPresented: Bool
    @State private var selectedResource: ComfortResult?
    @State private var breathingActive = false
    @State private var breathingPhase = ""
    @State private var breathingSeconds = 0
    @State private var breathingTimer: Timer?

    @State private var resources: [ComfortResult] = []

    private func loadResources() {
        resources = ComfortEngine.shared.getEmergencyResources(context: PersistenceController.shared)
    }

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "FFF5F5"), Color(hex: "FFF0E8")],
                    startPoint: .top,
                    endPoint: .bottom
                ).ignoresSafeArea()

                if let resource = selectedResource {
                    emergencyDetailView(resource)
                } else {
                    emergencyListView
                }
            }
            .navigationTitle("情绪急救箱")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if selectedResource != nil {
                        Button(action: { selectedResource = nil }) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text("返回")
                            }
                            .foregroundColor(Color(hex: "FF6B6B"))
                        }
                    } else {
                        Button("关闭") { isPresented = false }
                            .foregroundColor(Color(hex: "9999AA"))
                    }
                }
            }
        }
        .onAppear { loadResources() }
        .onDisappear { stopBreathing() }
    }

    private var emergencyListView: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Emergency header
                VStack(spacing: 12) {
                    Image(systemName: "heart.circle.fill")
                        .font(.system(size: 56))
                        .foregroundColor(Color(hex: "FF6B6B"))
                        .padding(.top, 20)

                    Text("需要立刻缓解情绪吗？")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(Color(hex: "2D224A"))

                    Text("选择以下任一方式，我会陪你度过")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "9999AA"))
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 8)

                // Resource cards
                ForEach(resources) { resource in
                    Button(action: { selectedResource = resource }) {
                        EmergencyResourceCard(resource: resource)
                    }
                }

                // Hotline info
                hotlineCard

                // Quick check-in
                VStack(spacing: 12) {
                    Text("或是你想记录一下此刻的感受？")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "9999AA"))
                    Button(action: { isPresented = false }) {
                        Text("去情绪打卡")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Color(hex: "7B6CD5"))
                            .padding(.horizontal, 24)
                            .padding(.vertical, 10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color(hex: "7B6CD5"), lineWidth: 1)
                            )
                    }
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
    }

    private func emergencyDetailView(_ resource: ComfortResult) -> some View {
        ScrollView {
            VStack(spacing: 28) {
                // Type badge
                HStack {
                    Image(systemName: typeIcon(resource.type))
                        .foregroundColor(Color(hex: "FF6B6B"))
                    Text(typeName(resource.type))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(hex: "FF6B6B"))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color(hex: "FF6B6B").opacity(0.1))
                        .clipShape(Capsule())
                }
                .padding(.top, 12)

                Text(resource.title)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color(hex: "2D224A"))
                    .multilineTextAlignment(.center)

                // Breathing animation
                if resource.type == .breathing {
                    breathingView
                }

                // Content
                Text(resource.body)
                    .font(.system(size: 16)).lineSpacing(8)
                    .foregroundColor(Color(hex: "555577"))
                    .padding(.horizontal, 8)

                if let steps = resource.steps {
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
                            }
                            .padding(.horizontal, 8)
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.white)
                    )
                }
            }
            .padding(24)
        }
    }

    private var breathingView: some View {
        ZStack {
            Circle()
                .stroke(Color(hex: "FF6B6B").opacity(0.15), lineWidth: 3)
                .frame(width: 160, height: 160)

            Circle()
                .fill(Color(hex: "FF6B6B").opacity(breathingActive ? 0.25 : 0.08))
                .frame(width: breathingActive ? 120 : 70, height: breathingActive ? 120 : 70)
                .animation(.easeInOut(duration: 4), value: breathingActive)

            VStack(spacing: 4) {
                Text(breathingPhase.isEmpty ? "准备开始" : breathingPhase)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(Color(hex: "2D224A"))
                if breathingSeconds > 0 {
                    Text("\(breathingSeconds)")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(Color(hex: "FF6B6B"))
                }
            }
        }
        .onTapGesture {
            breathingActive ? stopBreathing() : startEmergencyBreathing()
        }
        .overlay(
            Text(breathingActive ? "点击停止" : "点击开始")
                .font(.system(size: 11))
                .foregroundColor(Color(hex: "9999AA"))
                .offset(y: 95)
        )
    }

    private var hotlineCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "phone.fill")
                    .foregroundColor(Color(hex: "FF6B6B"))
                Text("全国心理援助热线")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(hex: "2D224A"))
            }

            Text(ComfortEngine.nationalHotline)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(Color(hex: "FF6B6B"))

            Text("24小时 · 免费 · 保密")
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "9999AA"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.white)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    // MARK: - Breathing

    private func startEmergencyBreathing() {
        breathingActive = true
        let times = [4, 4, 4, 4]
        var cycleIndex = 0

        func runCycle() {
            guard breathingActive, cycleIndex < 5 else {
                stopBreathing()
                return
            }

            breathingPhase = "吸气"
            breathingSeconds = times[0]
            countdown(from: times[0]) {
                guard breathingActive else { return }
                breathingPhase = "屏息"
                breathingSeconds = times[1]
                countdown(from: times[1]) {
                    guard breathingActive else { return }
                    breathingPhase = "呼气"
                    breathingSeconds = times[2]
                    countdown(from: times[2]) {
                        guard breathingActive else { return }
                        breathingPhase = "屏息"
                        breathingSeconds = times[3]
                        countdown(from: times[3]) {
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

    private func typeIcon(_ type: ComfortResult.ComfortType) -> String {
        switch type {
        case .breathing: return "wind"
        case .grounding: return "hand.point.up.left.fill"
        case .action: return "figure.walk"
        default: return "heart.text.square.fill"
        }
    }

    private func typeName(_ type: ComfortResult.ComfortType) -> String {
        switch type {
        case .breathing: return "呼吸引导"
        case .grounding: return "接地技巧"
        case .action: return "身体放松"
        default: return "情绪急救"
        }
    }
}

// MARK: - Emergency Resource Card

struct EmergencyResourceCard: View {
    let resource: ComfortResult

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(typeColor.opacity(0.15))
                    .frame(width: 48, height: 48)
                Image(systemName: typeIcon)
                    .font(.system(size: 20))
                    .foregroundColor(typeColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(resource.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color(hex: "2D224A"))
                Text(typeDescription)
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "9999AA"))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color(hex: "CCCCDD"))
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.white)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }

    private var typeColor: Color {
        switch resource.type {
        case .breathing: return Color(hex: "4ECDC4")
        case .grounding: return Color(hex: "FF6B6B")
        case .action: return Color(hex: "FFB84D")
        default: return Color(hex: "7B6CD5")
        }
    }

    private var typeIcon: String {
        switch resource.type {
        case .breathing: return "wind"
        case .grounding: return "hand.point.up.left.fill"
        case .action: return "figure.walk"
        default: return "heart.text.square.fill"
        }
    }

    private var typeDescription: String {
        switch resource.type {
        case .breathing: return "呼吸引导练习"
        case .grounding: return "感官接地法"
        case .action: return "身体放松练习"
        default: return "阅读安抚文字"
        }
    }
}
