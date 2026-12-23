import Foundation

// MARK: - 记录类型

enum LogType: String, Codable, CaseIterable {
    case water, weight, exercise, sleep, symptom, vitals

    var title: String {
        switch self {
        case .water: return "饮水"
        case .weight: return "体重"
        case .exercise: return "运动"
        case .sleep: return "睡眠"
        case .symptom: return "不适"
        case .vitals: return "心率"
        }
    }

    var icon: String {
        switch self {
        case .water: return "drop.fill"
        case .weight: return "scalemass.fill"
        case .exercise: return "figure.run"
        case .sleep: return "moon.fill"
        case .symptom: return "stethoscope"
        case .vitals: return "heart.fill"
        }
    }
}

// MARK: - 一条记录

extension LogType: Identifiable {
    var id: String { return rawValue }
}

struct HealthLog: Identifiable, Codable {
    var id: String = UUID().uuidString
    var type: LogType = .water
    var date: String = ""
    var time: String = ""
    var value: Double = 0
    var ml: Int = 0
    var minutes: Int = 0
    var steps: Int = 0
    var kcal: Int = 0
    var hr: Int = 0
    var sbp: Int = 0
    var dbp: Int = 0
    var quality: String = ""
    var kind: String = ""
    var name: String = ""
    var level: String = ""
    var note: String = ""
    var src: String = "manual"

    init(type: LogType, date: String, time: String) {
        self.type = type
        self.date = date
        self.time = time
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        type = (try? c.decode(LogType.self, forKey: .type)) ?? .water
        date = (try? c.decode(String.self, forKey: .date)) ?? ""
        time = (try? c.decode(String.self, forKey: .time)) ?? ""
        value = (try? c.decode(Double.self, forKey: .value)) ?? 0
        ml = (try? c.decode(Int.self, forKey: .ml)) ?? 0
        minutes = (try? c.decode(Int.self, forKey: .minutes)) ?? 0
        steps = (try? c.decode(Int.self, forKey: .steps)) ?? 0
        kcal = (try? c.decode(Int.self, forKey: .kcal)) ?? 0
        hr = (try? c.decode(Int.self, forKey: .hr)) ?? 0
        sbp = (try? c.decode(Int.self, forKey: .sbp)) ?? 0
        dbp = (try? c.decode(Int.self, forKey: .dbp)) ?? 0
        quality = (try? c.decode(String.self, forKey: .quality)) ?? ""
        kind = (try? c.decode(String.self, forKey: .kind)) ?? ""
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        level = (try? c.decode(String.self, forKey: .level)) ?? ""
        note = (try? c.decode(String.self, forKey: .note)) ?? ""
        src = (try? c.decode(String.self, forKey: .src)) ?? "manual"
    }

    var desc: String {
        switch type {
        case .water:
            return "饮水 \(ml) ml"
        case .weight:
            return String(format: "%.1f kg", value)
        case .exercise:
            var s = (kind.isEmpty ? "运动" : kind) + " · \(minutes) 分钟"
            if steps > 0 { s += " · \(steps) 步" }
            return s
        case .sleep:
            var s = String(format: "%.1f 小时", value)
            if !quality.isEmpty { s += " · 质量\(quality)" }
            return s
        case .vitals:
            return "心率 \(hr) bpm"
        case .symptom:
            return name + " · " + level + (note.isEmpty ? "" : " · " + note)
        }
    }
}

// MARK: - 个人档案

struct Profile: Codable {
    var name: String = ""
    var height: Double = 170
    var goalWeight: Double = 65
    var stepGoal: Int = 8000
    var waterGoal: Int = 1800
    var sleepGoal: Double = 7.5

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        height = (try? c.decode(Double.self, forKey: .height)) ?? 170
        goalWeight = (try? c.decode(Double.self, forKey: .goalWeight)) ?? 65
        stepGoal = (try? c.decode(Int.self, forKey: .stepGoal)) ?? 8000
        waterGoal = (try? c.decode(Int.self, forKey: .waterGoal)) ?? 1800
        sleepGoal = (try? c.decode(Double.self, forKey: .sleepGoal)) ?? 7.5
    }
}

// MARK: - 一天聚合

struct DayData {
    var steps: Int = 0
    var autoSteps: Int = 0
    var minutes: Int = 0
    var water: Int = 0
    var sleep: Double? = nil
    var hr: Int? = nil
    var weight: Double? = nil
    var symptoms: [HealthLog] = []
    var count: Int = 0
}

// MARK: - 健康分

struct ScoreResult {
    var score: Int?
    var tip: String
    var sub: String
    var items: Int
}

func sleepScore(_ h: Double) -> Double {
    if h >= 7 && h <= 9 { return 100 }
    if h < 7 { return max(35, 100 - (7 - h) * 26) }
    return max(70, 100 - (h - 9) * 18)
}

func healthScore(_ d: DayData, _ p: Profile) -> ScoreResult {
    var items: [(Double, Double)] = []
    if d.steps > 0 {
        items.append((0.28, min(100, Double(d.steps) / Double(max(p.stepGoal, 1)) * 100)))
    }
    if let s = d.sleep {
        items.append((0.26, sleepScore(s)))
    }
    if d.water > 0 {
        items.append((0.20, min(100, Double(d.water) / Double(max(p.waterGoal, 1)) * 100)))
    }
    if d.minutes > 0 {
        items.append((0.16, min(100, Double(d.minutes) / 30.0 * 100)))
    }
    if items.isEmpty {
        return ScoreResult(score: nil,
                           tip: "今天还没有记录",
                           sub: "从下面任意一项开始，健康分就会亮起来",
                           items: 0)
    }
    var weightSum = 0.0
    var acc = 0.0
    for it in items {
        weightSum += it.0
        acc += it.0 * it.1
    }
    var sc = acc / weightSum
    var penalty = 0.0
    for s in d.symptoms {
        if s.level == "严重" { penalty += 12 }
        else if s.level == "中等" { penalty += 7 }
        else { penalty += 3 }
    }
    sc = max(30, (sc - penalty).rounded())

    let tip: String
    if sc >= 85 { tip = "状态很棒，继续保持" }
    else if sc >= 70 { tip = "整体不错，还能再进一步" }
    else if sc >= 55 { tip = "今天有提升空间" }
    else { tip = "身体需要多一点照顾" }

    return ScoreResult(score: Int(sc), tip: tip,
                       sub: "已记录 \(items.count) 项指标", items: items.count)
}

// MARK: - 日期工具

enum DateUtil {
    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func today() -> String {
        return fmt.string(from: Date())
    }

    static func str(_ d: Date) -> String {
        return fmt.string(from: d)
    }

    static func date(_ s: String) -> Date {
        return fmt.date(from: s) ?? Date()
    }

    static func nowTime() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm"
        return f.string(from: Date())
    }

    /// 最近 n 天，含今天，按时间正序
    static func back(_ n: Int, offset: Int = 0) -> [String] {
        var out: [String] = []
        let cal = Calendar.current
        for i in stride(from: n - 1, through: 0, by: -1) {
            if let d = cal.date(byAdding: .day, value: -(i + offset), to: Date()) {
                out.append(fmt.string(from: d))
            }
        }
        return out
    }

    static func short(_ s: String) -> String {
        let parts = s.split(separator: "-")
        if parts.count == 3,
           let m = Int(parts[1]), let d = Int(parts[2]) {
            return "\(m)月\(d)日"
        }
        return s
    }

    static func weekday(_ s: String) -> String {
        let d = date(s)
        let cal = Calendar.current
        let idx = cal.component(.weekday, from: d)
        let names = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        return names[max(0, min(6, idx - 1))]
    }
}
