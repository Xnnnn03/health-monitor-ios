import SwiftUI

@main
struct HealthMonitorApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onAppear {
                    Reminders.requestPermission()
                }
        }
    }
}

// MARK: - 主框架

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("今天", systemImage: "heart.text.square.fill") }
                .tag(0)
            LogView()
                .tabItem { Label("记录", systemImage: "square.and.pencil") }
                .tag(1)
            TrendView()
                .tabItem { Label("趋势", systemImage: "chart.bar.fill") }
                .tag(2)
            MeView()
                .tabItem { Label("我的", systemImage: "person.crop.circle.fill") }
                .tag(3)
        }
        .accentColor(Theme.brand)
        .onAppear {
            Pedometer.shared.refreshToday(store)
            Pedometer.shared.backfill(store)
        }
    }
}

// MARK: - 首页

enum HomeSheet: Identifiable {
    case heart
    case log(LogType)

    var id: String {
        switch self {
        case .heart: return "heart"
        case .log(let t): return "log-" + t.rawValue
        }
    }
}

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var sheet: HomeSheet? = nil

    private var today: String { DateUtil.today() }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    hero
                    metricGrid
                    reportLink
                    quickRow
                    weightCard
                    heartCard
                    adviceCard
                    todayCard
                    Text("数据只保存在这台设备\n本工具用于日常自我记录，不构成医疗建议")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.sub.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 30)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("健康监测")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.ink)
                }
            }
        }
        .navigationViewStyle(.stack)
        .sheet(item: $sheet) { item in
            switch item {
            case .heart:
                HeartRateView()
                    .environmentObject(store)
            case .log(let t):
                NavigationView {
                    ScrollView {
                        LogForm(type: t, stepHint: store.steps(DateUtil.today())) { log in
                            store.add(log)
                            sheet = nil
                        }
                        .padding(16)
                    }
                    .background(Theme.bg.ignoresSafeArea())
                    .navigationTitle(t.title)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("关闭") { sheet = nil }
                        }
                    }
                }
                .navigationViewStyle(.stack)
                .environmentObject(store)
            }
        }
        .onAppear {
            Pedometer.shared.refreshToday(store)
        }
    }

    // MARK: 顶部

    private var hero: some View {
        let data = store.dayData(today)
        let sc = healthScore(data, store.profile)
        let name = store.profile.name

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(DateUtil.short(today)) · \(DateUtil.weekday(today))")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.7))
                    Text(name.isEmpty ? "今日健康概览" : "你好，\(name)")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                }
                Spacer()
            }
            .padding(.bottom, 18)

            HStack(spacing: 18) {
                ZStack {
                    ScoreRing(value: Double(sc.score ?? 0) / 100.0)
                    VStack(spacing: 1) {
                        Text(sc.score == nil ? "--" : "\(sc.score!)")
                            .font(.system(size: 33, weight: .bold))
                            .foregroundColor(.white)
                        Text("健康分")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.6))
                    }
                }

                VStack(alignment: .leading, spacing: 7) {
                    Text(sc.tip)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(sc.sub)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(20)
        .background(
            LinearGradient(colors: [Theme.heroTop, Theme.heroMid],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .cornerRadius(22)
    }

    // MARK: 四个指标

    private var metricGrid: some View {
        let d = store.dayData(today)
        let p = store.profile
        let stepPercent = Double(d.steps) / Double(max(p.stepGoal, 1))
        let sleepPercent = (d.sleep ?? 0) / max(p.sleepGoal, 1)

        return LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 12),
            GridItem(.flexible(), spacing: 12)
        ], spacing: 12) {
            MetricTile(icon: "drop.fill", tint: Theme.blue, name: "饮水",
                       text: "\(d.water)", unit: "ml", percent: Double(d.water) / Double(max(p.waterGoal, 1)))

            MetricTile(icon: "figure.walk", tint: Theme.amber, name: "步数",
                       text: "\(d.steps)", unit: "步", percent: stepPercent,
                       note: d.autoSteps > 0 && d.autoSteps >= d.steps ? "手机计步" : nil)

            MetricTile(icon: "moon.fill", tint: Theme.purple, name: "睡眠",
                       text: d.sleep == nil ? "--" : String(format: "%.1f", d.sleep!),
                       unit: "h", percent: sleepPercent)

            MetricTile(icon: "heart.fill", tint: Theme.red, name: "心率",
                       text: d.hr == nil ? "--" : "\(d.hr!)", unit: "bpm",
                       percent: 0, note: "点下面卡片测量")
        }
    }

    // MARK: 周报入口

    private var reportLink: some View {
        NavigationLink(destination: ReportView()) {
            HStack {
                Text("📊 本周周报")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.ink)
                Spacer()
                Text("查看 ›")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.brand)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .background(Color.white)
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }

    // MARK: 快捷记录

    private var quickRow: some View {
        HStack(spacing: 10) {
            quickButton("💧", "喝水", .water)
            quickButton("⚖️", "体重", .weight)
            quickButton("🏃", "运动", .exercise)
            quickButton("🩺", "不适", .symptom)
        }
    }

    private func quickButton(_ emoji: String, _ label: String, _ type: LogType) -> some View {
        Button {
            sheet = .log(type)
        } label: {
            VStack(spacing: 5) {
                Text(emoji).font(.system(size: 18))
                Text(label).font(.system(size: 11)).foregroundColor(Theme.ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.white)
            .cornerRadius(14)
        }
        .buttonStyle(.plain)
    }

    // MARK: 体重卡

    private var weightCard: some View {
        let lw = store.latestWeight()
        let p = store.profile
        let bmi: Double? = lw.map { $0.value / pow(p.height / 100.0, 2) }
        let goal = p.goalWeight
        let diff: Double = lw.map { $0.value - goal } ?? 0

        return Card("体重") {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("当前体重")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.sub)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(lw == nil ? "--" : String(format: "%.1f", lw!.value))
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(Theme.ink)
                        Text("kg").font(.system(size: 11)).foregroundColor(Theme.sub)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 5) {
                    Text(bmi == nil ? "BMI --" : String(format: "BMI %.1f", bmi!))
                        .font(.system(size: 12))
                        .foregroundColor(Theme.sub)
                    Text(String(format: "目标 %.1f kg", goal))
                        .font(.system(size: 12))
                        .foregroundColor(Theme.sub)
                }
            }

            if lw != nil {
                Text(abs(diff) < 0.2
                     ? "已经达到目标体重，很稳"
                     : (diff > 0
                        ? String(format: "距目标还需减少 %.1f kg", diff)
                        : String(format: "距目标还需增加 %.1f kg", -diff)))
                    .font(.system(size: 11))
                    .foregroundColor(Theme.sub)
            } else {
                Text("还没有体重记录，去「记录」里加一条")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.sub)
            }
        }
    }

    // MARK: 心率卡

    private var heartCard: some View {
        let last = store.latestHeartRate()

        return Card("心率") {
            HStack(alignment: .center, spacing: 14) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(last == nil ? "--" : "\(last!.hr)")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(Theme.ink)
                    Text("bpm").font(.system(size: 11)).foregroundColor(Theme.sub)
                }
                VStack(alignment: .leading, spacing: 3) {
                    if let l = last {
                        Text("最近一次 · \(DateUtil.short(l.date)) \(l.time)")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.sub)
                    } else {
                        Text("还没有心率数据")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.sub)
                    }
                    Text(last?.src == "camera" ? "摄像头测量" : "手动记录")
                        .font(.system(size: 10))
                        .foregroundColor(Theme.sub.opacity(0.7))
                }
                Spacer()
            }

            Button {
                sheet = .heart
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "camera.fill").font(.system(size: 12))
                    Text("摄像头测心率").font(.system(size: 13, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(Theme.brand)
                .foregroundColor(.white)
                .cornerRadius(13)
            }
            .buttonStyle(.plain)

            Text("指尖盖住后置镜头和闪光灯，静置 20 秒左右。测完自动记一条。")
                .font(.system(size: 10.5))
                .foregroundColor(Theme.sub)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: 建议

    private var adviceCard: some View {
        let d = store.dayData(today)
        let p = store.profile
        let hour = Calendar.current.component(.hour, from: Date())
        var tips: [(String, String)] = []

        if !d.symptoms.isEmpty {
            tips.append(("🩺", "今天记录了 \(d.symptoms.count) 条不适，注意观察变化，持续加重请及时就医"))
        }
        if let s = d.sleep, s < 7 {
            tips.append(("🌙", String(format: "昨晚只睡了 %.1f 小时，今天尽量早点休息", s)))
        }
        if hour >= 11 && Double(d.water) < Double(p.waterGoal) * 0.5 {
            tips.append(("💧", "饮水还差 \(max(0, p.waterGoal - d.water)) ml，先喝一杯再继续"))
        }
        if hour >= 16 && Double(d.steps) < Double(p.stepGoal) * 0.6 {
            tips.append(("👟", "步数还差 \(max(0, p.stepGoal - d.steps)) 步，晚饭后散步 20 分钟刚好"))
        }
        if d.sleep == nil {
            tips.append(("🌙", "补记昨晚的睡眠，能更准确评估今天的恢复情况"))
        }
        if d.water == 0 && hour < 11 {
            tips.append(("💧", "起床后先喝一杯温水，再开始记录"))
        }
        if tips.isEmpty {
            tips.append(("✨", "今天的记录挺完整，保持这个节奏就好"))
        }

        return Card("今日建议") {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(tips.prefix(3).enumerated()), id: \.offset) { _, t in
                    HStack(alignment: .top, spacing: 9) {
                        Text(t.0).font(.system(size: 15))
                        Text(t.1)
                            .font(.system(size: 12.5))
                            .foregroundColor(Theme.ink.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    // MARK: 今日记录

    private var todayCard: some View {
        let list = store.logs(on: today)

        return Card("今日记录") {
            if list.isEmpty {
                VStack(spacing: 4) {
                    Text("今天还没有任何记录")
                        .font(.system(size: 12.5))
                        .foregroundColor(Theme.sub)
                    Text("记录一次，健康分就有了依据")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.sub.opacity(0.7))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            } else {
                VStack(spacing: 0) {
                    ForEach(list) { l in
                        HStack(spacing: 10) {
                            Circle()
                                .fill(Theme.brand.opacity(0.12))
                                .frame(width: 7, height: 7)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l.type.title + " · " + l.desc)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(Theme.ink)
                                Text(l.time)
                                    .font(.system(size: 10))
                                    .foregroundColor(Theme.sub.opacity(0.7))
                            }
                            Spacer()
                        }
                        .padding(.vertical, 9)
                        if l.id != (list.last?.id ?? "") {
                            Divider().background(Theme.line)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 指标小卡

struct MetricTile: View {
    var icon: String
    var tint: Color
    var name: String
    var text: String
    var unit: String
    var percent: Double
    var note: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                ZStack {
                    Circle().fill(tint.opacity(0.12)).frame(width: 24, height: 24)
                    Image(systemName: icon)
                        .font(.system(size: 11))
                        .foregroundColor(tint)
                }
                Text(name).font(.system(size: 12)).foregroundColor(Theme.sub)
                Spacer(minLength: 0)
            }

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(text)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(Theme.ink)
                Text(unit)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.sub)
            }

            if let n = note {
                Text(n)
                    .font(.system(size: 10))
                    .foregroundColor(Theme.sub.opacity(0.8))
                    .lineLimit(1)
            } else {
                ThinBar(percent: percent, color: tint)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(16)
    }
}
