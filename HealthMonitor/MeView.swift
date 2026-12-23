import SwiftUI

// MARK: - 我的

struct MeView: View {
    @EnvironmentObject var store: Store

    @AppStorage("sit_on") private var sitOn = false
    @AppStorage("sit_start") private var sitStart = 9
    @AppStorage("sit_end") private var sitEnd = 18
    @AppStorage("sit_gap") private var sitGap = 60

    @State private var tip = ""

    private let gapOptions = [30, 45, 60, 90]

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    profileCard
                    goalCard
                    reminderCard
                    dataCard
                    aboutCard
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 30)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
        .onChange(of: sitOn) { _ in applyReminder() }
        .onChange(of: sitStart) { _ in applyReminder() }
        .onChange(of: sitEnd) { _ in applyReminder() }
        .onChange(of: sitGap) { _ in applyReminder() }
    }

    private func applyReminder() {
        Reminders.schedule(on: sitOn, start: sitStart, end: sitEnd, gap: sitGap)
        tip = sitOn ? "已开启，到点会收到通知" : "已关闭"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            tip = ""
        }
    }

    // MARK: 档案

    private var profileCard: some View {
        let bmi: Double? = store.latestWeight().map {
            $0.value / pow(store.profile.height / 100.0, 2)
        }

        return Card("个人档案") {
            VStack(spacing: 0) {
                HStack {
                    Text("昵称").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    TextField("未设置", text: $store.profile.name)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 13.5))
                        .frame(maxWidth: 180)
                        .onSubmit { store.save() }
                }
                .padding(.vertical, 10)

                Divider().background(Theme.line)

                HStack {
                    Text("身高（cm）").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    TextField("170", value: $store.profile.height, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 13.5))
                        .frame(maxWidth: 120)
                        .onSubmit { store.save() }
                }
                .padding(.vertical, 10)

                Divider().background(Theme.line)

                HStack {
                    Text("当前 BMI").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    Text(bmi == nil ? "--" : String(format: "%.1f", bmi!))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(Theme.ink)
                }
                .padding(.vertical, 10)
            }
        }
    }

    // MARK: 目标

    private var goalCard: some View {
        Card("目标设定") {
            VStack(spacing: 0) {
                numberRow("目标体重（kg）", value: $store.profile.goalWeight, isInt: false)
                Divider().background(Theme.line)
                intRow("每日步数", value: $store.profile.stepGoal)
                Divider().background(Theme.line)
                intRow("每日饮水（ml）", value: $store.profile.waterGoal)
                Divider().background(Theme.line)
                numberRow("每日睡眠（h）", value: $store.profile.sleepGoal, isInt: false)
            }
        }
    }

    private func numberRow(_ label: String, value: Binding<Double>, isInt: Bool) -> some View {
        HStack {
            Text(label).font(.system(size: 13)).foregroundColor(Theme.sub)
            Spacer()
            TextField("", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 13.5))
                .frame(maxWidth: 110)
                .onSubmit { store.save() }
        }
        .padding(.vertical, 10)
    }

    private func intRow(_ label: String, value: Binding<Int>) -> some View {
        HStack {
            Text(label).font(.system(size: 13)).foregroundColor(Theme.sub)
            Spacer()
            TextField("", value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 13.5))
                .frame(maxWidth: 110)
                .onSubmit { store.save() }
        }
        .padding(.vertical, 10)
    }

    // MARK: 久坐提醒

    private var reminderCard: some View {
        Card("久坐提醒") {
            VStack(spacing: 0) {
                HStack {
                    Text("开启提醒").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    Toggle("", isOn: $sitOn)
                        .labelsHidden()
                        .tint(Theme.brand)
                }
                .padding(.vertical, 8)

                Divider().background(Theme.line)

                HStack {
                    Text("工作时段").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    Picker("", selection: $sitStart) {
                        ForEach(0..<24, id: \.self) { h in
                            Text("\(h):00").tag(h)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()

                    Text("–").foregroundColor(Theme.sub)

                    Picker("", selection: $sitEnd) {
                        ForEach(1..<25, id: \.self) { h in
                            Text("\(h):00").tag(h)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                }
                .padding(.vertical, 6)

                Divider().background(Theme.line)

                HStack {
                    Text("提醒间隔").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    HStack(spacing: 6) {
                        ForEach(gapOptions, id: \.self) { g in
                            Button {
                                sitGap = g
                            } label: {
                                Text("\(g)")
                                    .font(.system(size: 11.5, weight: sitGap == g ? .semibold : .regular))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(sitGap == g ? Theme.brand : Theme.line.opacity(0.6))
                                    .foregroundColor(sitGap == g ? .white : Theme.sub)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                        Text("分").font(.system(size: 11)).foregroundColor(Theme.sub)
                    }
                }
                .padding(.vertical, 8)

                Text(sitOn
                     ? "已开启：\(sitStart):00–\(sitEnd):00 之间每 \(sitGap) 分钟提醒一次"
                     : "打开后，工作时段内会定时提醒你起身活动")
                    .font(.system(size: 10.5))
                    .foregroundColor(Theme.sub.opacity(0.85))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 4)

                if !tip.isEmpty {
                    Text(tip)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Theme.brand)
                        .padding(.top, 6)
                }
            }
        }
    }

    // MARK: 数据

    private var dataCard: some View {
        let total = store.logs.count
        var daySet = Set<String>()
        for l in store.logs { daySet.insert(l.date) }

        return Card("数据") {
            VStack(spacing: 0) {
                HStack {
                    Text("总记录").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    Text("\(total) 条").font(.system(size: 13.5, weight: .semibold)).foregroundColor(Theme.ink)
                }
                .padding(.vertical, 9)

                Divider().background(Theme.line)

                HStack {
                    Text("记录天数").font(.system(size: 13)).foregroundColor(Theme.sub)
                    Spacer()
                    Text("\(daySet.count) 天").font(.system(size: 13.5, weight: .semibold)).foregroundColor(Theme.ink)
                }
                .padding(.vertical, 9)

                Divider().background(Theme.line)

                HStack(spacing: 10) {
                    Button {
                        UIPasteboard.general.string = store.exportJSON()
                        tip = "数据已复制"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { tip = "" }
                    } label: {
                        Text("复制全部数据")
                            .font(.system(size: 12.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Theme.soft)
                            .foregroundColor(Theme.brand)
                            .cornerRadius(11)
                    }
                    .buttonStyle(.plain)

                    Button {
                        Pedometer.shared.refreshToday(store)
                        Pedometer.shared.backfill(store)
                        tip = "正在读取计步数据"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { tip = "" }
                    } label: {
                        Text("刷新步数")
                            .font(.system(size: 12.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Theme.soft)
                            .foregroundColor(Theme.brand)
                            .cornerRadius(11)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 10)
            }
        }
    }

    // MARK: 关于

    private var aboutCard: some View {
        Card("关于") {
            VStack(alignment: .leading, spacing: 8) {
                Text("健康监测 iOS 版 1.0")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(Theme.ink)
                Text("计步用系统计步器（CMPedometer），心率用摄像头 PPG，久坐提醒用本地通知。\n数据只存在这台设备，不上传任何服务器。")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.sub)
                    .fixedSize(horizontal: false, vertical: true)
                Text("本工具用于日常自我记录，不构成医疗建议。")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.sub.opacity(0.8))
            }
        }
    }
}
