import SwiftUI

// MARK: - 趋势

struct TrendView: View {
    @EnvironmentObject var store: Store
    @State private var days = 7
    @State private var metric = 0

    private let metricNames = ["健康分", "步数", "饮水", "睡眠"]

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    Picker("", selection: $days) {
                        Text("近 7 天").tag(7)
                        Text("近 30 天").tag(30)
                    }
                    .pickerStyle(.segmented)

                    Picker("", selection: $metric) {
                        ForEach(0..<metricNames.count, id: \.self) { i in
                            Text(metricNames[i]).tag(i)
                        }
                    }
                    .pickerStyle(.segmented)

                    chartCard
                    summaryCard
                    listCard
                }
                .padding(.horizontal, 14)
                .padding(.top, 6)
                .padding(.bottom, 30)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("趋势")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }

    // MARK: 取值

    private func value(of date: String) -> Double {
        let d = store.dayData(date)
        switch metric {
        case 1: return Double(d.steps)
        case 2: return Double(d.water)
        case 3: return d.sleep ?? 0
        default: return Double(healthScore(d, store.profile).score ?? 0)
        }
    }

    private func unitText(_ v: Double) -> String {
        switch metric {
        case 1: return "\(Int(v)) 步"
        case 2: return "\(Int(v)) ml"
        case 3: return String(format: "%.1f h", v)
        default: return "\(Int(v)) 分"
        }
    }

    private var baseline: Double {
        switch metric {
        case 1: return Double(store.profile.stepGoal)
        case 2: return Double(store.profile.waterGoal)
        case 3: return 10
        default: return 100
        }
    }

    // MARK: 柱状图

    private var chartCard: some View {
        let dates = DateUtil.back(days)
        let values = dates.map { value(of: $0) }
        let peak = max(values.max() ?? 0, baseline)
        let average = values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)

        return Card(metricNames[metric] + " · 近 \(days) 天") {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(unitText(average))
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(Theme.ink)
                    Text("日均").font(.system(size: 11)).foregroundColor(Theme.sub)
                    Spacer()
                }

                HStack(alignment: .bottom, spacing: days > 7 ? 3 : 7) {
                    ForEach(Array(dates.enumerated()), id: \.offset) { index, d in
                        let v = values[index]
                        VStack(spacing: 4) {
                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color.clear)
                                    .frame(height: 110)
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(v > 0 ? Theme.brand.opacity(0.8) : Theme.line)
                                    .frame(height: max(3, CGFloat(v / peak) * 110))
                            }
                            Text(axisLabel(d, index))
                                .font(.system(size: days > 7 ? 6 : 8))
                                .foregroundColor(Theme.sub.opacity(0.85))
                                .lineLimit(1)
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                Text(days > 7 ? "30 天的柱子较窄，点下方列表看具体数值" : "柱子越高代表当天数值越大")
                    .font(.system(size: 10.5))
                    .foregroundColor(Theme.sub.opacity(0.8))
            }
        }
    }

    private func axisLabel(_ date: String, _ index: Int) -> String {
        let parts = date.split(separator: "-")
        guard parts.count == 3 else { return "" }
        if days > 7 {
            if index % 5 == 0 { return "\(Int(parts[2]) ?? 0)" }
            return ""
        }
        return "\(Int(parts[1]) ?? 0)/\(Int(parts[2]) ?? 0)"
    }

    // MARK: 汇总

    private var summaryCard: some View {
        let dates = DateUtil.back(days)
        var total = 0.0
        var best = 0.0
        var bestDate = ""
        var daysWithData = 0

        for d in dates {
            let v = value(of: d)
            total += v
            if v > best {
                best = v
                bestDate = d
            }
            if v > 0 { daysWithData += 1 }
        }

        return Card("概览") {
            VStack(spacing: 0) {
                reportRow("有数据的天数", "\(daysWithData) / \(days)")
                reportRow("合计", unitText(total))
                reportRow("最高", bestDate.isEmpty ? "--" : unitText(best) + "（\(DateUtil.short(bestDate))）")
                reportRow("日均", unitText(daysWithData > 0 ? total / Double(daysWithData) : 0))
            }
        }
    }

    private func reportRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 12.5)).foregroundColor(Theme.sub)
            Spacer()
            Text(v).font(.system(size: 12.5, weight: .semibold)).foregroundColor(Theme.ink)
        }
        .padding(.vertical, 9)
    }

    // MARK: 明细

    private var listCard: some View {
        let dates = DateUtil.back(days).reversed()

        return Card("逐日明细") {
            VStack(spacing: 0) {
                ForEach(Array(dates.enumerated()), id: \.offset) { index, d in
                    let v = value(of: d)
                    HStack {
                        Text(DateUtil.short(d))
                            .font(.system(size: 12))
                            .foregroundColor(Theme.ink)
                        Text(DateUtil.weekday(d))
                            .font(.system(size: 10))
                            .foregroundColor(Theme.sub.opacity(0.8))
                        Spacer()
                        Text(v > 0 ? unitText(v) : "—")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(v > 0 ? Theme.ink : Theme.sub.opacity(0.5))
                    }
                    .padding(.vertical, 8)
                    if index != days - 1 {
                        Divider().background(Theme.line)
                    }
                }
            }
        }
    }
}

// MARK: - 周报

struct ReportView: View {
    @EnvironmentObject var store: Store
    @State private var copied = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                heroCard
                detailCard
                tipCard
                copyButton
                Text("统计口径：最近 7 天（含今天）\n步数来自手机计步器，与手记不重复计算")
                    .font(.system(size: 10.5))
                    .foregroundColor(Theme.sub.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 30)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("本周周报")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var heroCard: some View {
        let rep = store.weekReport()
        let c = rep.c
        let p = rep.p
        let range = DateUtil.short(rep.cur.first ?? "") + " – " + DateUtil.short(rep.cur.last ?? "")

        var cmp = ""
        if let a = c.avg, let b = p.avg {
            let diff = a - b
            if diff == 0 {
                cmp = "与上周持平"
            } else if diff > 0 {
                cmp = "比上周 +\(diff) 分，在进步"
            } else {
                cmp = "比上周 \(diff) 分，这周松了一些"
            }
        } else if c.avg != nil {
            cmp = "上周记录太少，没有对比基准"
        } else {
            cmp = "本周还没有记录，先记两天就能出分"
        }

        return VStack(alignment: .leading, spacing: 8) {
            Text(range + " · 本周")
                .font(.system(size: 11.5))
                .foregroundColor(.white.opacity(0.7))

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(c.avg == nil ? "--" : "\(c.avg!)")
                    .font(.system(size: 46, weight: .bold))
                    .foregroundColor(.white)
                Text("平均健康分")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.7))
            }

            Text(cmp)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [Theme.heroTop, Theme.heroMid],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .cornerRadius(22)
    }

    private var detailCard: some View {
        let c = store.weekReport().c

        var weightText = "--"
        var weightNote = ""
        if let last = c.weightLast {
            weightText = String(format: "%.1f kg", last)
            if let first = c.weightFirst, c.weightCount >= 2 {
                let diff = last - first
                if abs(diff) < 0.05 {
                    weightNote = "基本没变"
                } else {
                    weightNote = String(format: "%+.1f kg", diff)
                }
            } else {
                weightNote = "仅 1 次记录"
            }
        }

        let avgSteps = c.stepsDay > 0 ? c.steps / c.stepsDay : 0
        let sleepText = c.sleep == nil ? "--" : String(format: "%.1f 小时", c.sleep!)

        return Card("本周数据") {
            VStack(spacing: 0) {
                reportRow("体重", weightText, weightNote)
                reportRow("日均步数", avgSteps > 0 ? "\(avgSteps) 步" : "--",
                          c.stepsDay > 0 ? "\(c.stepsDay) 天有数据" : "")
                reportRow("总步数", c.steps > 0 ? "\(c.steps) 步" : "--", "")
                reportRow("运动时长", c.mins > 0 ? "\(c.mins) 分钟" : "--",
                          c.mins >= 150 ? "已达标" : "目标 150 分钟")
                reportRow("平均睡眠", sleepText,
                          c.sleepMin == nil ? "" : String(format: "最少 %.1f 小时", c.sleepMin!))
                reportRow("饮水达标", "\(c.waterOk) / 7 天", "")
                reportRow("有记录天数", "\(c.logDays) / 7 天", "")
            }
        }
    }

    private func reportRow(_ k: String, _ v: String, _ note: String) -> some View {
        HStack(spacing: 6) {
            Text(k).font(.system(size: 12.5)).foregroundColor(Theme.sub)
            Spacer()
            Text(v).font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.ink)
            if !note.isEmpty {
                Text(note).font(.system(size: 10)).foregroundColor(Theme.sub.opacity(0.8))
            }
        }
        .padding(.vertical, 10)
    }

    private var tipCard: some View {
        let rep = store.weekReport()
        let c = rep.c
        let p = store.profile
        var tips: [(String, String)] = []

        let avgSteps = c.stepsDay > 0 ? c.steps / c.stepsDay : 0
        if avgSteps > 0 && Double(avgSteps) < Double(p.stepGoal) * 0.7 {
            tips.append(("👟", "日均 \(avgSteps) 步偏低，下周每天多走 1500 步就够"))
        }
        if let s = c.sleep, s < 7 {
            tips.append(("🌙", String(format: "平均只睡 %.1f 小时，把入睡时间提前半小时", s)))
        }
        if c.waterOk < 5 {
            tips.append(("💧", "饮水只有 \(c.waterOk) 天达标，桌上放个杯子更容易想起来"))
        }
        if c.mins < 150 {
            tips.append(("🏃", "本周运动 \(c.mins) 分钟，再补 \(max(0, 150 - c.mins)) 分钟就到推荐量"))
        }
        if c.logDays < 5 {
            tips.append(("📝", "只有 \(c.logDays) 天有记录，坚持记满一周趋势才准"))
        }
        if tips.isEmpty {
            tips.append(("✨", "各项都还不错，下周把运动强度提一点试试"))
        }

        return Card("下周建议") {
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

    private var copyButton: some View {
        Button {
            UIPasteboard.general.string = store.exportText()
            copied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                copied = false
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                    .font(.system(size: 12))
                Text(copied ? "已复制到剪贴板" : "复制文字摘要")
                    .font(.system(size: 13, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(copied ? Theme.soft : Theme.brand)
            .foregroundColor(copied ? Theme.brand : .white)
            .cornerRadius(14)
        }
        .buttonStyle(.plain)
    }
}
