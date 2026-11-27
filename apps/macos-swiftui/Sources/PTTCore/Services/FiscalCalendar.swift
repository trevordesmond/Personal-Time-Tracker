import Foundation

public enum FiscalCalendar {
    public static func computeCycleWindow(
        startYear: Int,
        startMonth: Int
    ) throws -> (startDate: String, endDate: String, quarters: [QuarterWindow]) {
        guard (1970...9999).contains(startYear) else {
            throw PTTError.validation("start_year must be between 1970 and 9999; got \(startYear).")
        }
        guard (1...12).contains(startMonth) else {
            throw PTTError.validation("start_month must be between 1 and 12; got \(startMonth).")
        }

        var quarters: [QuarterWindow] = []
        quarters.reserveCapacity(4)

        for qIdx in 0..<4 {
            let startOffset = qIdx * 3
            let endOffset = startOffset + 2

            let (qStartYear, qStartMonth) = addMonths(year: startYear, month: startMonth, delta: startOffset)
            let (qEndYear, qEndMonth) = addMonths(year: startYear, month: startMonth, delta: endOffset)
            let qEndDay = PTTDateCodec.daysInMonth(year: qEndYear, month: qEndMonth)

            let qStart = PTTDateCodec.formatYMD(year: qStartYear, month: qStartMonth, day: 1)
            let qEnd = PTTDateCodec.formatYMD(year: qEndYear, month: qEndMonth, day: qEndDay)
            quarters.append(
                QuarterWindow(
                    quarter: qIdx + 1,
                    label: "Q\(qIdx + 1)",
                    start_date: qStart,
                    end_date: qEnd
                )
            )
        }

        return (quarters[0].start_date, quarters[3].end_date, quarters)
    }

    public static func addMonths(year: Int, month: Int, delta: Int) -> (Int, Int) {
        let zeroBased = (year * 12) + (month - 1) + delta
        let outYear = zeroBased / 12
        let outMonth = (zeroBased % 12) + 1
        return (outYear, outMonth)
    }
}
