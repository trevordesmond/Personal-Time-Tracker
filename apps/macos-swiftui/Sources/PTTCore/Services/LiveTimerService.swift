import Foundation

public final class LiveTimerService: @unchecked Sendable {
    public static let defaultIdleThresholdSeconds = 900

    private let storage: VaultStorage
    private let workLedger: WorkLedgerService

    public init(storage: VaultStorage, workLedger: WorkLedgerService) {
        self.storage = storage
        self.workLedger = workLedger
    }

    public func status() throws -> ActiveTimerStateRecord {
        let rows = try storage.db.query("SELECT * FROM active_timer_state WHERE singleton_id = 1;")
        guard let row = rows.first else {
            return .idle
        }
        let goalsJSON = row["goal_ids_json"]?.stringValue ?? "[]"
        let goalIDs = (try? JSONDecoder().decode([String].self, from: Data(goalsJSON.utf8))) ?? []
        return ActiveTimerStateRecord(
            state: row["state"]?.stringValue ?? "IDLE",
            title: row["title"]?.stringValue,
            primary_category_id: row["primary_category_id"]?.stringValue,
            goal_ids: goalIDs,
            started_at: row["started_at"]?.stringValue,
            accumulated_active_seconds: row["accumulated_active_seconds"]?.intValue ?? 0,
            idle_started_at: row["idle_started_at"]?.stringValue,
            detected_idle_seconds: row["detected_idle_seconds"]?.intValue ?? 0
        )
    }

    public func start(
        title: String,
        primaryCategoryID: String,
        goalIDs: [String] = [],
        now: Date = Date()
    ) throws -> (timerState: ActiveTimerStateRecord, autoSavedEntry: WorkEntryRecord?) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw PTTError.validation("Timer title must not be empty.")
        }
        let catRows = try storage.db.query("SELECT id, is_archived FROM categories WHERE id = ?;", [.text(primaryCategoryID)])
        guard let catRow = catRows.first, catRow["is_archived"]?.boolValue == false else {
            throw PTTError.validation("Invalid or archived primary_category_id '\(primaryCategoryID)'.")
        }

        let dedupGoals = WorkLedgerService.deduplicatePreservingOrder(goalIDs)
        let nowISO = PTTDateCodec.formatISO8601UTC(now)
        let goalsJSON = String(data: try JSONEncoder().encode(dedupGoals), encoding: .utf8) ?? "[]"

        return try storage.db.inTransaction {
            let current = try status()
            var autoSaved: WorkEntryRecord?
            if current.state == "RUNNING" {
                autoSaved = try commitTimerEntry(from: current, effectiveIdleTrimSeconds: 0, notesMD: "", endedAtDate: now)
            } else if current.state == "SLEEP_IDLE_RECOVERY_PENDING" {
                throw PTTError.conflict("Active timer is awaiting sleep/idle recovery resolution before starting a new timer.")
            }

            try storage.db.execute(
                """
                UPDATE active_timer_state
                SET title = ?, primary_category_id = ?, goal_ids_json = ?, state = 'RUNNING', started_at = ?, accumulated_active_seconds = 0, idle_started_at = NULL, detected_idle_seconds = 0
                WHERE singleton_id = 1;
                """,
                [.text(trimmed), .text(primaryCategoryID), .text(goalsJSON), .text(nowISO)]
            )

            return (try status(), autoSaved)
        }
    }

    public func simulateIdleWake(
        idleSeconds: Int,
        idleThresholdSeconds: Int = LiveTimerService.defaultIdleThresholdSeconds,
        now: Date = Date()
    ) throws -> ActiveTimerStateRecord {
        guard idleSeconds >= 0 else {
            throw PTTError.validation("idle_seconds must be >= 0.")
        }
        let current = try status()
        guard current.state == "RUNNING" else {
            throw PTTError.validation("Timer must be in RUNNING state to enter sleep/idle recovery; current state is '\(current.state)'.")
        }
        if idleSeconds >= idleThresholdSeconds {
            let nowISO = PTTDateCodec.formatISO8601UTC(now)
            try storage.db.execute(
                """
                UPDATE active_timer_state
                SET state = 'SLEEP_IDLE_RECOVERY_PENDING', idle_started_at = ?, detected_idle_seconds = ?
                WHERE singleton_id = 1;
                """,
                [.text(nowISO), .integer(Int64(idleSeconds))]
            )
        }
        return try status()
    }

    public func resolveIdle(
        action: String,
        notesMD: String = "",
        now: Date = Date()
    ) throws -> (timerState: ActiveTimerStateRecord, savedEntry: WorkEntryRecord?) {
        let current = try status()
        guard current.state == "SLEEP_IDLE_RECOVERY_PENDING" else {
            throw PTTError.validation("Timer is not in SLEEP_IDLE_RECOVERY_PENDING state; current state is '\(current.state)'.")
        }

        return try storage.db.inTransaction {
            var saved: WorkEntryRecord?
            switch action {
            case "KEEP_ALL":
                saved = try commitTimerEntry(from: current, effectiveIdleTrimSeconds: 0, notesMD: notesMD, endedAtDate: now)
            case "TRIM_IDLE":
                let totalSecs = try totalElapsedSeconds(for: current, at: now)
                let activeSecs = totalSecs - current.detected_idle_seconds
                if activeSecs > 0 {
                    saved = try commitTimerEntry(
                        from: current,
                        effectiveIdleTrimSeconds: current.detected_idle_seconds,
                        notesMD: notesMD,
                        endedAtDate: now
                    )
                }
            case "DISCARD":
                saved = nil
            default:
                throw PTTError.validation("Invalid idle resolution action '\(action)'. Expected KEEP_ALL, TRIM_IDLE, or DISCARD.")
            }

            try resetToIdle()
            return (try status(), saved)
        }
    }

    public func stop(
        notesMD: String = "",
        now: Date = Date()
    ) throws -> (timerState: ActiveTimerStateRecord, savedEntry: WorkEntryRecord) {
        let current = try status()
        guard current.state == "RUNNING" else {
            throw PTTError.validation("Cannot stop timer when state is '\(current.state)'.")
        }
        return try storage.db.inTransaction {
            let saved = try commitTimerEntry(from: current, effectiveIdleTrimSeconds: 0, notesMD: notesMD, endedAtDate: now)
            try resetToIdle()
            return (try status(), saved)
        }
    }

    private func totalElapsedSeconds(for timer: ActiveTimerStateRecord, at endDate: Date) throws -> Int {
        guard let startedStr = timer.started_at else {
            return timer.accumulated_active_seconds
        }
        let startDate = try PTTDateCodec.parseISO8601UTC(startedStr)
        let delta = max(0, Int(endDate.timeIntervalSince(startDate).rounded()))
        return delta + timer.accumulated_active_seconds
    }

    private func commitTimerEntry(
        from timer: ActiveTimerStateRecord,
        effectiveIdleTrimSeconds: Int,
        notesMD: String,
        endedAtDate: Date
    ) throws -> WorkEntryRecord {
        let totalSecs = try totalElapsedSeconds(for: timer, at: endedAtDate)
        let netSecs = max(1, totalSecs - effectiveIdleTrimSeconds)
        let minutes = min(1440, max(1, Int((Double(netSecs) / 60.0).rounded())))

        let startedISO = timer.started_at ?? PTTDateCodec.formatISO8601UTC(endedAtDate)
        let startDate = (try? PTTDateCodec.parseISO8601UTC(startedISO)) ?? endedAtDate
        let occurredDate = PTTDateCodec.todayYMD(from: startDate)
        let endedISO = PTTDateCodec.formatISO8601UTC(endedAtDate)

        let (entry, _) = try workLedger.logWork(
            title: timer.title ?? "Focused Work",
            captureMode: "live_timer",
            primaryCategoryID: timer.primary_category_id ?? "cat_technical",
            durationMinutes: minutes,
            occurredDate: occurredDate,
            startedAt: startedISO,
            endedAt: endedISO,
            goalIDs: timer.goal_ids,
            notesMD: notesMD,
            now: endedAtDate
        )
        return entry
    }

    private func resetToIdle() throws {
        try storage.db.execute(
            """
            UPDATE active_timer_state
            SET title = NULL, primary_category_id = NULL, goal_ids_json = '[]', state = 'IDLE', started_at = NULL, accumulated_active_seconds = 0, idle_started_at = NULL, detected_idle_seconds = 0
            WHERE singleton_id = 1;
            """
        )
    }
}
