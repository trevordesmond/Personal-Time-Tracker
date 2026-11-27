import Foundation

public protocol ClockProviding: Sendable {
    func now() -> Date
}

public struct SystemClockProvider: ClockProviding {
    public init() {}
    public func now() -> Date { Date() }
}

public struct FixedClockProvider: ClockProviding {
    public let fixedDate: Date
    public init(fixedDate: Date) {
        self.fixedDate = fixedDate
    }
    public func now() -> Date { fixedDate }
}

public enum PTTDateCodec {
    public static func parseISO8601UTC(_ string: String) throws -> Date {
        let frac = ISO8601DateFormatter()
        frac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = frac.date(from: string) {
            return d
        }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        if let d = plain.date(from: string) {
            return d
        }
        throw PTTError.validation("Invalid ISO-8601 UTC timestamp '\(string)'.")
    }

    public static func formatISO8601UTC(_ date: Date) -> String {
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime]
        fmt.timeZone = TimeZone(secondsFromGMT: 0)
        return fmt.string(from: date)
    }

    public static func validateYMD(_ ymd: String, fieldName: String = "date") throws {
        let parts = ymd.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4,
              parts[1].count == 2,
              parts[2].count == 2,
              let year = Int(parts[0]), year >= 1970 && year <= 9999,
              let month = Int(parts[1]), (1...12).contains(month),
              let day = Int(parts[2]), (1...31).contains(day)
        else {
            throw PTTError.validation("Field '\(fieldName)' must be a valid YYYY-MM-DD date; got '\(ymd)'.")
        }
        var comps = DateComponents()
        comps.calendar = utcCalendar()
        comps.timeZone = TimeZone(secondsFromGMT: 0)
        comps.year = year
        comps.month = month
        comps.day = day
        guard let constructed = comps.date else {
            throw PTTError.validation("Field '\(fieldName)' is not a valid calendar date: '\(ymd)'.")
        }
        let check = utcCalendar().dateComponents(in: TimeZone(secondsFromGMT: 0)!, from: constructed)
        guard check.year == year && check.month == month && check.day == day else {
            throw PTTError.validation("Field '\(fieldName)' overflows month day bounds: '\(ymd)'.")
        }
    }

    public static func formatYMD(year: Int, month: Int, day: Int) -> String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func todayYMD(from date: Date) -> String {
        let cal = utcCalendar()
        let comps = cal.dateComponents(in: TimeZone(secondsFromGMT: 0)!, from: date)
        return formatYMD(year: comps.year ?? 2026, month: comps.month ?? 1, day: comps.day ?? 1)
    }

    public static func daysInMonth(year: Int, month: Int) -> Int {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = 1
        let cal = utcCalendar()
        guard let date = cal.date(from: comps),
              let range = cal.range(of: .day, in: .month, for: date)
        else {
            return 30
        }
        return range.count
    }

    public static func utcCalendar() -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }
}
