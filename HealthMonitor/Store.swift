import Foundation

// MARK: - 磁盘结构

struct Persist: Codable {
    var logs: [HealthLog] = []
    var profile: Profile = Profile()
    var stepHistory: [String: Int] = [:]
    var lastSync: String = ""
}

// MARK: - 一周统计

struct WeekStat {
    var avg: Int? = nil
    var steps: Int = 0
    var stepsDay: Int = 0
    var mins: Int = 0
    var sleep: Double? = nil
    var sleepMin: Double? = nil
    var waterOk: Int = 0
    var logDays: Int = 0
    var weightFirst: Double? = nil
    var weightLast: Double? = nil
    var weightCount: Int = 0
}

// MARK: - 数据仓库

final class Store: ObservableObject {
    @Published var logs: [HealthLog] = []
    @Published var profile: Profile = Profile()
    @Published var stepHistory: [String: Int] = [:]
    @Published var lastSync: String = ""

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("health.json")
        load()
    }

    // MARK: 读写

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        guard let p = try? JSONDecoder().decode(Persist.self, from: data) else { return }
        logs = p.logs
        profile = p.profile
        stepHistory = p.stepHistory
        lastSync = p.lastSync
    }

    func save() {
        let p = Persist(logs: logs, profile: profile,
                        stepHistory: stepHistory, lastSync: lastSync)
        guard let data = try? JSONEncoder().encode(p) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: 记录

    func add(_ log: HealthLog) {
        logs.append(log)
        save()
    }

    func remove(_ log: HealthLog) {
        logs.removeAll { $0.id == log.id }
        save()
    }

    var sortedLogs: [HealthLog] {
        return logs.sorted { a, b in
            (a.date + " " + a.time) > (b.date + " " + b.time)
        }
    }

    func logs(on date: String) -> [HealthLog] {
        return logs.filter { $0.date == date }
            .sorted { $0.time > $1.time }
    }

    // MARK: 步数

    func setSteps(_ date: String, _ n: Int) {
        guard n >= 0 && n < 200000 else { return }
        stepHistory[date] = n
        if stepHistory.count > 400 {
            let keys = stepHistory.keys.sorted()
            for k in keys.prefix(keys.count - 400) {
                stepHistory.removeValue(forKey: k)
            }
        }
        save()
    }

    func steps(_ date: String) -> Int {
        return stepHistory[date] ?? 0
    }

    // MARK: 聚合

    func dayData(_ date: String) -> DayData {
        var out = DayData()
        for l in logs where l.date == date {
            out.count += 1
            switch l.type {
            case .exercise:
                out.steps += l.steps
                out.minutes += l.minutes
            case .water:
                out.water += l.ml
            case .sleep:
                out.sleep = (out.sleep ?? 0) + l.value
            case .vitals:
                if l.hr > 0 { out.hr = l.hr }
            case .weight:
                out.weight = l.value
            case .symptom:
                out.symptoms.append(l)
            }
        }
        let auto = stepHistory[date] ?? 0
        out.autoSteps = auto
        if auto > out.steps { out.steps = auto }
        return out
    }

    func score(_ date: String) -> ScoreResult {
        return healthScore(dayData(date), profile)
    }

    func latestWeight() -> HealthLog? {
        let w = logs.filter { $0.type == .weight }
            .sorted { ($0.date + " " + $0.time) < ($1.date + " " + $1.time) }
        return w.last
    }

    func latestHeartRate() -> HealthLog? {
        let h = logs.filter { $0.type == .vitals && $0.hr > 0 }
            .sorted { ($0.date + " " + $0.time) < ($1.date + " " + $1.time) }
        return h.last
    }

    // MARK: 周报

    func weekStat(dates: [String]) -> WeekStat {
        var r = WeekStat()
        var scoreSum = 0
        var scoreN = 0
        var sleepSum = 0.0
        var sleepN = 0

        for d in dates {
            let data = dayData(d)
            let sc = healthScore(data, profile)
            if let v = sc.score {
                scoreSum += v
                scoreN += 1
            }
            if data.steps > 0 {
                r.steps += data.steps
                r.stepsDay += 1
            }
            if data.minutes > 0 { r.mins += data.minutes }
            if let s = data.sleep {
                sleepSum += s
                sleepN += 1
                if r.sleepMin == nil || s < r.sleepMin! { r.sleepMin = s }
            }
            if data.water >= max(profile.waterGoal, 1) { r.waterOk += 1 }
            if data.count > 0 || data.steps > 0 { r.logDays += 1 }
        }

        r.avg = scoreN > 0 ? Int((Double(scoreSum) / Double(scoreN)).rounded()) : nil
        r.sleep = sleepN > 0 ? sleepSum / Double(sleepN) : nil

        // 体重区间
        guard let first = dates.first, let last = dates.last else { return r }
        let w = logs.filter { $0.type == .weight && $0.date >= first && $0.date <= last }
            .sorted { ($0.date + " " + $0.time) < ($1.date + " " + $1.time) }
        if let f = w.first, let l = w.last {
            r.weightFirst = f.value
            r.weightLast = l.value
            r.weightCount = w.count
        }
        return r
    }

    func weekReport() -> (cur: [String], prev: [String], c: WeekStat, p: WeekStat) {
        let cur = DateUtil.back(7)
        let prev = DateUtil.back(7, offset: 7)
        return (cur, prev, weekStat(dates: cur), weekStat(dates: prev))
    }

    // MARK: 导出

    func exportText() -> String {
        let rep = weekReport()
        var lines: [String] = []
        let range = DateUtil.short(rep.cur.first ?? "") + " – " + DateUtil.short(rep.cur.last ?? "")
        lines.append("【健康周报】" + range)
        lines.append("平均健康分：" + (rep.c.avg == nil ? "--" : "\(rep.c.avg!)"))
        if let lw = rep.c.weightLast {
            if let fw = rep.c.weightFirst, rep.c.weightCount >= 2 {
                lines.append(String(format: "体重：%.1f kg（本周 %+.1f kg）", lw, lw - fw))
            } else {
                lines.append(String(format: "体重：%.1f kg", lw))
            }
        }
        let avgSteps = rep.c.stepsDay > 0 ? rep.c.steps / rep.c.stepsDay : 0
        lines.append("步数：日均 \(avgSteps) 步，共 \(rep.c.steps) 步")
        lines.append("运动：\(rep.c.mins) 分钟")
        let sleepText = rep.c.sleep == nil ? "--" : String(format: "%.1f", rep.c.sleep!)
        lines.append("睡眠：平均 \(sleepText) 小时")
        lines.append("饮水达标：\(rep.c.waterOk)/7 天")
        lines.append("有记录：\(rep.c.logDays)/7 天")
        return lines.joined(separator: "\n")
    }

    func exportJSON() -> String {
        let p = Persist(logs: logs, profile: profile,
                        stepHistory: stepHistory, lastSync: lastSync)
        guard let data = try? JSONEncoder().encode(p),
              let s = String(data: data, encoding: .utf8) else { return "{}" }
        return s
    }
}
