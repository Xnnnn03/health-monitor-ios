import Foundation
import UserNotifications

// MARK: - 久坐提醒

enum Reminders {

    static let idPrefix = "sit."

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// 在工作时段内按固定间隔每天重复
    static func schedule(on: Bool, start: Int, end: Int, gap: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: allIDs())
        guard on else { return }

        let startMin = max(0, min(23, start)) * 60
        let endMin = max(1, min(24, end)) * 60
        let step = max(15, min(240, gap))

        var minuteOfDay = startMin
        var index = 0
        while minuteOfDay < endMin && index < 40 {
            let content = UNMutableNotificationContent()
            content.title = "该起来动一动了"
            content.body = "已经坐了 \(step) 分钟，站起来走两分钟，顺便喝口水"
            content.sound = .default

            var comps = DateComponents()
            comps.hour = minuteOfDay / 60
            comps.minute = minuteOfDay % 60

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let request = UNNotificationRequest(identifier: idPrefix + "\(index)",
                                                content: content,
                                                trigger: trigger)
            center.add(request, withCompletionHandler: nil)

            index += 1
            minuteOfDay += step
        }
    }

    static func allIDs() -> [String] {
        var ids: [String] = []
        for i in 0..<48 {
            ids.append(idPrefix + "\(i)")
        }
        return ids
    }
}
