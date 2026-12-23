import SwiftUI

// MARK: - 记录页

struct LogView: View {
    @EnvironmentObject var store: Store
    @State private var type: LogType = .water
    @State private var savedTip = ""

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    typeChips

                    LogForm(type: type, stepHint: store.steps(DateUtil.today())) { log in
                        store.add(log)
                        savedTip = "已记录：" + log.type.title + " " + log.desc
                        let snapshot = savedTip
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                            if savedTip == snapshot { savedTip = "" }
                        }
                    }
                    .id(type)

                    if !savedTip.isEmpty {
                        Text(savedTip)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Theme.brand)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Theme.soft)
                            .cornerRadius(12)
                    }

                    recentCard
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 30)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("记录")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }

    private var typeChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LogType.allCases) { t in
                    Button {
                        type = t
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: t.icon).font(.system(size: 11))
                            Text(t.title).font(.system(size: 12.5, weight: type == t ? .semibold : .regular))
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background(type == t ? Theme.brand : Color.white)
                        .foregroundColor(type == t ? .white : Theme.sub)
                        .cornerRadius(14)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var recentCard: some View {
        let list = Array(store.sortedLogs.prefix(12))

        return Card("最近记录") {
            if list.isEmpty {
                Text("还没有记录")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.sub)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 0) {
                    ForEach(list) { l in
                        HStack(spacing: 9) {
                            Image(systemName: l.type.icon)
                                .font(.system(size: 11))
                                .foregroundColor(Theme.brand)
                                .frame(width: 18)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l.desc)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(Theme.ink)
                                Text(DateUtil.short(l.date) + " " + l.time)
                                    .font(.system(size: 10))
                                    .foregroundColor(Theme.sub.opacity(0.7))
                            }
                            Spacer()
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                        .contextMenu {
                            Button(role: .destructive) {
                                store.remove(l)
                            } label: {
                                Label("删除这条记录", systemImage: "trash")
                            }
                        }
                        if l.id != (list.last?.id ?? "") {
                            Divider().background(Theme.line)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 表单

struct LogForm: View {
    var type: LogType
    var stepHint: Int
    var onSave: (HealthLog) -> Void

    init(type: LogType, stepHint: Int = 0, onSave: @escaping (HealthLog) -> Void) {
        self.type = type
        self.stepHint = stepHint
        self.onSave = onSave
    }

    @State private var day = Date()
    @State private var clock = Date()

    @State private var waterML = "300"
    @State private var weight = ""
    @State private var exKind = "快走"
    @State private var exMinutes = "30"
    @State private var exSteps = ""
    @State private var sleepHours = "7.5"
    @State private var sleepQuality = "好"
    @State private var symName = ""
    @State private var symLevel = "轻微"
    @State private var symNote = ""
    @State private var hrText = ""
    @State private var sbpText = ""
    @State private var dbpText = ""
    @State private var hint = ""

    private let exerciseKinds = ["快走", "跑步", "骑行", "力量训练", "游泳", "球类", "瑜伽", "其他"]
    private let qualityOptions = ["好", "一般", "差"]
    private let levelOptions = ["轻微", "中等", "严重"]

    var body: some View {
        VStack(spacing: 12) {
            Card("时间") {
                HStack(spacing: 12) {
                    DatePicker("", selection: $day, displayedComponents: .date)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                    DatePicker("", selection: $clock, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                }
            }

            Card("内容") {
                contentFields
            }

            Button {
                submit()
            } label: {
                Text("保存记录")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Theme.brand)
                    .foregroundColor(.white)
                    .cornerRadius(14)
            }
            .buttonStyle(.plain)

            if !hint.isEmpty {
                Text(hint)
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.warn)
            }
        }
    }

    // MARK: 各类型字段

    @ViewBuilder
    private var contentFields: some View {
        switch type {
        case .water:
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    ForEach(["200", "300", "500"], id: \.self) { v in
                        Button {
                            waterML = v
                        } label: {
                            Text(v + " ml")
                                .font(.system(size: 12, weight: waterML == v ? .semibold : .regular))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(waterML == v ? Theme.brand : Theme.line.opacity(0.6))
                                .foregroundColor(waterML == v ? .white : Theme.sub)
                                .cornerRadius(11)
                        }
                        .buttonStyle(.plain)
                    }
                }
                fieldRow(label: "自定义（ml）") {
                    TextField("300", text: $waterML).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
            }

        case .weight:
            fieldRow(label: "体重（kg）") {
                TextField("70.0", text: $weight).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
            }

        case .exercise:
            VStack(spacing: 10) {
                HStack {
                    Text("运动类型").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    Picker("", selection: $exKind) {
                        ForEach(exerciseKinds, id: \.self) { k in
                            Text(k).tag(k)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                }
                fieldRow(label: "时长（分钟）") {
                    TextField("30", text: $exMinutes).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                fieldRow(label: "步数（可选）") {
                    TextField(todayStepsHint(), text: $exSteps)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                }
            }

        case .sleep:
            VStack(spacing: 10) {
                fieldRow(label: "睡眠时长（小时）") {
                    TextField("7.5", text: $sleepHours).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                }
                HStack {
                    Text("睡眠质量").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    Picker("", selection: $sleepQuality) {
                        ForEach(qualityOptions, id: \.self) { q in
                            Text(q).tag(q)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                    .labelsHidden()
                }
            }

        case .symptom:
            VStack(spacing: 10) {
                fieldRow(label: "症状") {
                    TextField("头痛 / 乏力…", text: $symName).multilineTextAlignment(.trailing)
                }
                HStack {
                    Text("程度").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    Picker("", selection: $symLevel) {
                        ForEach(levelOptions, id: \.self) { l in
                            Text(l).tag(l)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 180)
                    .labelsHidden()
                }
                fieldRow(label: "备注") {
                    TextField("可选", text: $symNote).multilineTextAlignment(.trailing)
                }
            }

        case .vitals:
            VStack(spacing: 10) {
                fieldRow(label: "心率（bpm）") {
                    TextField("72", text: $hrText).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                fieldRow(label: "收缩压（mmHg）") {
                    TextField("120", text: $sbpText).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                fieldRow(label: "舒张压（mmHg）") {
                    TextField("80", text: $dbpText).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                }
                Text("三项都是可选的，填哪个记哪个")
                    .font(.system(size: 10.5))
                    .foregroundColor(Theme.sub.opacity(0.8))
            }
        }
    }

    private func fieldRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(label).font(.system(size: 13)).foregroundColor(Theme.sub)
            Spacer()
            content().frame(maxWidth: 160)
        }
    }

    private func todayStepsHint() -> String {
        return stepHint > 0 ? "\(stepHint)" : "可选"
    }

    // MARK: 保存

    private func timeString(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }

    private func submit() {
        hint = ""
        var log = HealthLog(type: type, date: DateUtil.str(day), time: timeString(clock))

        switch type {
        case .water:
            guard let ml = Int(waterML), ml > 0, ml <= 5000 else {
                hint = "饮水量填 1–5000 之间的数字"
                return
            }
            log.ml = ml

        case .weight:
            guard let v = Double(weight), v > 20, v < 300 else {
                hint = "体重填 20–300 之间的数字"
                return
            }
            log.value = v

        case .exercise:
            guard let m = Int(exMinutes), m > 0, m <= 600 else {
                hint = "时长填 1–600 分钟"
                return
            }
            log.kind = exKind
            log.minutes = m
            log.steps = Int(exSteps) ?? 0

        case .sleep:
            guard let h = Double(sleepHours), h > 0, h <= 24 else {
                hint = "睡眠时长填 0–24 之间"
                return
            }
            log.value = h
            log.quality = sleepQuality

        case .symptom:
            let name = symName.trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else {
                hint = "写一下是什么不适"
                return
            }
            log.name = name
            log.level = symLevel
            log.note = symNote

        case .vitals:
            let h = Int(hrText) ?? 0
            let s = Int(sbpText) ?? 0
            let d = Int(dbpText) ?? 0
            guard h > 0 || s > 0 || d > 0 else {
                hint = "至少填一项"
                return
            }
            log.hr = h
            log.sbp = s
            log.dbp = d
        }

        onSave(log)
    }
}
