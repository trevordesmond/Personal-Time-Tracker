import Foundation
import PTTCore
import UserNotifications

public enum NotificationScheduleMode: String, Codable, CaseIterable, Sendable, Identifiable {
    case disabledSilent = "DISABLED_SILENT"
    case scheduledDailyLog = "SCHEDULED_DAILY_LOG"
    case scheduledWeeklyReflection = "SCHEDULED_WEEKLY_REFLECTION"

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .disabledSilent:
            return "Disabled (Completely Silent)"
        case .scheduledDailyLog:
            return "Daily End-of-Day Log Reminder"
        case .scheduledWeeklyReflection:
            return "Weekly Reflection Reminder"
        }
    }
}

public struct NotificationScheduleSettings: Codable, Sendable, Equatable {
    public var mode: NotificationScheduleMode
    public var reminderHour: Int
    public var reminderMinute: Int
    public var weeklyWeekday: Int

    public init(
        mode: NotificationScheduleMode = .disabledSilent,
        reminderHour: Int = 17,
        reminderMinute: Int = 0,
        weeklyWeekday: Int = 6
    ) {
        self.mode = mode
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.weeklyWeekday = weeklyWeekday
    }
}

public final class NotificationScheduler: @unchecked Sendable {
    private static let settingsKey = "notification_schedule_settings"
    private let container: PTTContainer

    public init(container: PTTContainer) {
        self.container = container
    }

    public func loadSettings() -> NotificationScheduleSettings {
        guard let rows = try? container.storage.db.query(
            "SELECT value_json FROM vault_settings WHERE key = ?;",
            [.text(Self.settingsKey)]
        ),
              let jsonStr = rows.first?["value_json"]?.stringValue,
              let decoded = try? JSONDecoder().decode(NotificationScheduleSettings.self, from: Data(jsonStr.utf8))
        else {
            return NotificationScheduleSettings()
        }
        return decoded
    }

    public func saveSettings(_ settings: NotificationScheduleSettings) throws {
        let jsonStr = String(data: try JSONEncoder().encode(settings), encoding: .utf8) ?? "{}"
        try container.storage.db.execute(
            """
            INSERT INTO vault_settings (key, value_json) VALUES (?, ?)
            ON CONFLICT(key) DO UPDATE SET value_json = excluded.value_json;
            """,
            [.text(Self.settingsKey), .text(jsonStr)]
        )
        syncSystemNotificationsIfBundled(settings: settings)
    }

    public func shouldDeliverReminder(
        for date: Date,
        cycleID: String?,
        weekStartYMD: String,
        weekEndYMD: String
    ) -> Bool {
        let settings = loadSettings()
        switch settings.mode {
        case .disabledSilent:
            return false
        case .scheduledDailyLog:
            let today = PTTDateCodec.todayYMD(from: date)
            let todaysEntries = (try? container.workLedger.listWork(startDate: today, endDate: today)) ?? []
            return todaysEntries.isEmpty
        case .scheduledWeeklyReflection:
            guard let cycleID else { return true }
            let existing = try? container.reports.getReflection(
                cycleID: cycleID,
                horizon: "weekly",
                periodStart: weekStartYMD,
                periodEnd: weekEndYMD
            )
            if let existing,
               existing.prompts_and_responses.contains(where: { !$0.response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                return false
            }
            return true
        }
    }

    private func syncSystemNotificationsIfBundled(settings: NotificationScheduleSettings) {
        guard Bundle.main.bundleIdentifier != nil,
              Bundle.main.bundlePath.hasSuffix(".app")
        else {
            return
        }
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard settings.mode != .disabledSilent else { return }

        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            var dateComps = DateComponents()
            dateComps.hour = settings.reminderHour
            dateComps.minute = settings.reminderMinute

            switch settings.mode {
            case .disabledSilent:
                return
            case .scheduledDailyLog:
                content.title = "Personal Time Tracker — Quick Log Check-In"
                content.body = "Capture today's key work evidence or challenges in seconds."
            case .scheduledWeeklyReflection:
                dateComps.weekday = settings.weeklyWeekday
                content.title = "Personal Time Tracker — Weekly Reflection"
                content.body = "Review where your time went this week and note key takeaways."
            }

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComps, repeats: true)
            let request = UNNotificationRequest(identifier: "ptt.habit.\(settings.mode.rawValue)", content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request)
        }
    }
}
