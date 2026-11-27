import Foundation

public final class GoalService: @unchecked Sendable {
    private static let allowedKinds: Set<String> = ["assigned", "personal_growth"]
    private static let allowedHealth: Set<String> = ["on_track", "at_risk", "blocked", "completed", "retired"]

    private let storage: VaultStorage

    public init(storage: VaultStorage) {
        self.storage = storage
    }

    // MARK: - Performance Cycles

    public func upsertCycle(
        id: String? = nil,
        label: String,
        startYear: Int,
        startMonth: Int = 1,
        isActive: Bool = true
    ) throws -> PerformanceCycleRecord {
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLabel.isEmpty else {
            throw PTTError.validation("Cycle label must not be empty.")
        }
        let window = try FiscalCalendar.computeCycleWindow(startYear: startYear, startMonth: startMonth)
        let cycleID = id ?? "cyc_\(UUID().uuidString.lowercased())"

        try storage.db.inTransaction {
            if isActive {
                try storage.db.execute("UPDATE performance_cycles SET is_active = 0;")
            }
            try storage.db.execute(
                """
                INSERT INTO performance_cycles (id, label, start_year, start_month, start_date, end_date, is_active)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(id) DO UPDATE SET
                    label = excluded.label,
                    start_year = excluded.start_year,
                    start_month = excluded.start_month,
                    start_date = excluded.start_date,
                    end_date = excluded.end_date,
                    is_active = excluded.is_active;
                """,
                [
                    .text(cycleID),
                    .text(trimmedLabel),
                    .integer(Int64(startYear)),
                    .integer(Int64(startMonth)),
                    .text(window.startDate),
                    .text(window.endDate),
                    .integer(isActive ? 1 : 0),
                ]
            )
        }

        return PerformanceCycleRecord(
            id: cycleID,
            label: trimmedLabel,
            start_year: startYear,
            start_month: startMonth,
            start_date: window.startDate,
            end_date: window.endDate,
            is_active: isActive,
            quarters: window.quarters
        )
    }

    public func listCycles() throws -> [PerformanceCycleRecord] {
        let rows = try storage.db.query(
            "SELECT * FROM performance_cycles ORDER BY start_date DESC, id ASC;"
        )
        return try rows.map(Self.mapCycleRow)
    }

    public func getCycle(id: String) throws -> PerformanceCycleRecord {
        let rows = try storage.db.query("SELECT * FROM performance_cycles WHERE id = ?;", [.text(id)])
        guard let row = rows.first else {
            throw PTTError.notFound("Performance cycle '\(id)' not found.")
        }
        return try Self.mapCycleRow(row)
    }

    private static func mapCycleRow(_ row: [String: SQLValue]) throws -> PerformanceCycleRecord {
        let sYear = row["start_year"]?.intValue ?? 2026
        let sMonth = row["start_month"]?.intValue ?? 1
        let window = try FiscalCalendar.computeCycleWindow(startYear: sYear, startMonth: sMonth)
        return PerformanceCycleRecord(
            id: row["id"]?.stringValue ?? "",
            label: row["label"]?.stringValue ?? "",
            start_year: sYear,
            start_month: sMonth,
            start_date: row["start_date"]?.stringValue ?? window.startDate,
            end_date: row["end_date"]?.stringValue ?? window.endDate,
            is_active: row["is_active"]?.boolValue ?? false,
            quarters: window.quarters
        )
    }

    // MARK: - Goals, Revisions & Milestones

    public func createGoal(
        cycleID: String,
        title: String,
        description: String = "",
        goalKind: String,
        healthStatus: String = "on_track",
        priority: Int = 1,
        originChallengeID: String? = nil,
        now: Date = Date()
    ) throws -> GoalRecord {
        _ = try getCycle(id: cycleID)
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw PTTError.validation("Goal title must not be empty.")
        }
        guard Self.allowedKinds.contains(goalKind) else {
            throw PTTError.validation("Invalid goal_kind '\(goalKind)'. Expected assigned or personal_growth.")
        }
        guard Self.allowedHealth.contains(healthStatus) else {
            throw PTTError.validation("Invalid health_status '\(healthStatus)'.")
        }

        let goalID = "goal_\(UUID().uuidString.lowercased())"
        let nowISO = PTTDateCodec.formatISO8601UTC(now)

        try storage.db.execute(
            """
            INSERT INTO goals (id, cycle_id, title, description, goal_kind, health_status, priority, origin_challenge_id, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
            """,
            [
                .text(goalID),
                .text(cycleID),
                .text(trimmedTitle),
                .text(description),
                .text(goalKind),
                .text(healthStatus),
                .integer(Int64(priority)),
                originChallengeID.map { .text($0) } ?? .null,
                .text(nowISO),
                .text(nowISO),
            ]
        )

        return try getGoal(id: goalID)
    }

    public func reviseGoal(
        id: String,
        title: String? = nil,
        description: String? = nil,
        healthStatus: String? = nil,
        priority: Int? = nil,
        changeSummary: String,
        now: Date = Date()
    ) throws -> (goal: GoalRecord, revision: GoalRevisionRecord) {
        let trimmedSummary = changeSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSummary.isEmpty else {
            throw PTTError.validation("change_summary must not be empty when revising a goal.")
        }
        let existing = try getGoal(id: id)
        let nextTitle = (title ?? existing.title).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nextTitle.isEmpty else {
            throw PTTError.validation("Goal title must not be empty.")
        }
        let nextDesc = description ?? existing.description
        let nextHealth = healthStatus ?? existing.health_status
        guard Self.allowedHealth.contains(nextHealth) else {
            throw PTTError.validation("Invalid health_status '\(nextHealth)'.")
        }
        let nextPriority = priority ?? existing.priority
        let nowISO = PTTDateCodec.formatISO8601UTC(now)

        let snapshot = GoalSnapshot(
            title: existing.title,
            description: existing.description,
            goal_kind: existing.goal_kind,
            health_status: existing.health_status,
            priority: existing.priority
        )
        let snapshotJSON = String(data: try JSONEncoder().encode(snapshot), encoding: .utf8) ?? "{}"
        let revNum = existing.revisions.count + 1
        let revID = "grev_\(UUID().uuidString.lowercased())"

        try storage.db.inTransaction {
            try storage.db.execute(
                """
                INSERT INTO goal_revisions (id, goal_id, revision_number, previous_snapshot_json, change_summary, changed_at)
                VALUES (?, ?, ?, ?, ?, ?);
                """,
                [
                    .text(revID),
                    .text(id),
                    .integer(Int64(revNum)),
                    .text(snapshotJSON),
                    .text(trimmedSummary),
                    .text(nowISO),
                ]
            )
            try storage.db.execute(
                """
                UPDATE goals
                SET title = ?, description = ?, health_status = ?, priority = ?, updated_at = ?
                WHERE id = ?;
                """,
                [
                    .text(nextTitle),
                    .text(nextDesc),
                    .text(nextHealth),
                    .integer(Int64(nextPriority)),
                    .text(nowISO),
                    .text(id),
                ]
            )
        }

        let updated = try getGoal(id: id)
        let revRecord = GoalRevisionRecord(
            id: revID,
            goal_id: id,
            revision_number: revNum,
            previous_snapshot: snapshot,
            change_summary: trimmedSummary,
            changed_at: nowISO
        )
        return (updated, revRecord)
    }

    public func addMilestone(goalID: String, title: String) throws -> GoalMilestoneRecord {
        _ = try getGoal(id: goalID)
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw PTTError.validation("Milestone title must not be empty.")
        }
        let msID = "gms_\(UUID().uuidString.lowercased())"
        try storage.db.execute(
            "INSERT INTO goal_milestones (id, goal_id, title, is_completed, completed_at) VALUES (?, ?, ?, 0, NULL);",
            [.text(msID), .text(goalID), .text(trimmed)]
        )
        return GoalMilestoneRecord(id: msID, goal_id: goalID, title: trimmed, is_completed: false, completed_at: nil)
    }

    public func toggleMilestone(milestoneID: String, isCompleted: Bool, now: Date = Date()) throws -> GoalMilestoneRecord {
        let rows = try storage.db.query("SELECT * FROM goal_milestones WHERE id = ?;", [.text(milestoneID)])
        guard let existing = rows.first else {
            throw PTTError.notFound("Milestone '\(milestoneID)' not found.")
        }
        let completedAt = isCompleted ? PTTDateCodec.formatISO8601UTC(now) : nil
        try storage.db.execute(
            "UPDATE goal_milestones SET is_completed = ?, completed_at = ? WHERE id = ?;",
            [.integer(isCompleted ? 1 : 0), completedAt.map { .text($0) } ?? .null, .text(milestoneID)]
        )
        return GoalMilestoneRecord(
            id: milestoneID,
            goal_id: existing["goal_id"]?.stringValue ?? "",
            title: existing["title"]?.stringValue ?? "",
            is_completed: isCompleted,
            completed_at: completedAt
        )
    }

    public func getGoal(id: String) throws -> GoalRecord {
        let rows = try storage.db.query("SELECT * FROM goals WHERE id = ?;", [.text(id)])
        guard let row = rows.first else {
            throw PTTError.notFound("Goal '\(id)' not found.")
        }
        return try hydrateGoals([row]).first!
    }

    public func listGoals(cycleID: String? = nil) throws -> [GoalRecord] {
        let rows: [[String: SQLValue]]
        if let cycleID {
            rows = try storage.db.query(
                "SELECT * FROM goals WHERE cycle_id = ? ORDER BY priority ASC, created_at ASC;",
                [.text(cycleID)]
            )
        } else {
            rows = try storage.db.query("SELECT * FROM goals ORDER BY priority ASC, created_at ASC;")
        }
        return try hydrateGoals(rows)
    }

    private func hydrateGoals(_ rows: [[String: SQLValue]]) throws -> [GoalRecord] {
        guard !rows.isEmpty else { return [] }
        let revRows = try storage.db.query(
            "SELECT * FROM goal_revisions ORDER BY revision_number ASC;"
        )
        var revsByGoal: [String: [GoalRevisionRecord]] = [:]
        for rr in revRows {
            let gid = rr["goal_id"]?.stringValue ?? ""
            let snapStr = rr["previous_snapshot_json"]?.stringValue ?? "{}"
            let snap = (try? JSONDecoder().decode(GoalSnapshot.self, from: Data(snapStr.utf8)))
                ?? GoalSnapshot(title: "", description: "", goal_kind: "assigned", health_status: "on_track", priority: 1)
            revsByGoal[gid, default: []].append(
                GoalRevisionRecord(
                    id: rr["id"]?.stringValue ?? "",
                    goal_id: gid,
                    revision_number: rr["revision_number"]?.intValue ?? 1,
                    previous_snapshot: snap,
                    change_summary: rr["change_summary"]?.stringValue ?? "",
                    changed_at: rr["changed_at"]?.stringValue ?? ""
                )
            )
        }

        let msRows = try storage.db.query("SELECT * FROM goal_milestones ORDER BY id ASC;")
        var msByGoal: [String: [GoalMilestoneRecord]] = [:]
        for mr in msRows {
            let gid = mr["goal_id"]?.stringValue ?? ""
            msByGoal[gid, default: []].append(
                GoalMilestoneRecord(
                    id: mr["id"]?.stringValue ?? "",
                    goal_id: gid,
                    title: mr["title"]?.stringValue ?? "",
                    is_completed: mr["is_completed"]?.boolValue ?? false,
                    completed_at: mr["completed_at"]?.stringValue
                )
            )
        }

        return rows.map { row in
            let gid = row["id"]?.stringValue ?? ""
            return GoalRecord(
                id: gid,
                cycle_id: row["cycle_id"]?.stringValue ?? "",
                title: row["title"]?.stringValue ?? "",
                description: row["description"]?.stringValue ?? "",
                goal_kind: row["goal_kind"]?.stringValue ?? "assigned",
                health_status: row["health_status"]?.stringValue ?? "on_track",
                priority: row["priority"]?.intValue ?? 1,
                origin_challenge_id: row["origin_challenge_id"]?.stringValue,
                created_at: row["created_at"]?.stringValue ?? "",
                updated_at: row["updated_at"]?.stringValue ?? "",
                revisions: revsByGoal[gid] ?? [],
                milestones: msByGoal[gid] ?? []
            )
        }
    }

    // MARK: - Unplanned Subtypes

    public func createUnplannedSubtype(name: String) throws -> UnplannedSubtypeRecord {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw PTTError.validation("Unplanned subtype name must not be empty.")
        }
        let existingActive = try storage.listUnplannedSubtypes(includeArchived: false)
        if existingActive.contains(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            throw PTTError.conflict("Active unplanned subtype '\(trimmed)' already exists.")
        }
        let baseSlug = VaultStorage.slugify(trimmed)
        let allExisting = try storage.listUnplannedSubtypes(includeArchived: true)
        let slug = allExisting.contains(where: { $0.slug == baseSlug })
            ? "\(baseSlug)-\(UUID().uuidString.prefix(6).lowercased())"
            : baseSlug
        let uid = "unp_\(UUID().uuidString.lowercased())"

        try storage.db.execute(
            "INSERT INTO unplanned_subtypes (id, name, slug, is_default, is_archived) VALUES (?, ?, ?, 0, 0);",
            [.text(uid), .text(trimmed), .text(slug)]
        )
        return UnplannedSubtypeRecord(id: uid, name: trimmed, slug: slug, is_default: false, is_archived: false)
    }

    public func updateUnplannedSubtype(id: String, name: String) throws -> UnplannedSubtypeRecord {
        let rows = try storage.db.query("SELECT * FROM unplanned_subtypes WHERE id = ?;", [.text(id)])
        guard let row = rows.first else {
            throw PTTError.notFound("Unplanned subtype '\(id)' not found.")
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw PTTError.validation("Unplanned subtype name must not be empty.")
        }
        try storage.db.execute("UPDATE unplanned_subtypes SET name = ? WHERE id = ?;", [.text(trimmed), .text(id)])
        return UnplannedSubtypeRecord(
            id: id,
            name: trimmed,
            slug: row["slug"]?.stringValue ?? "",
            is_default: row["is_default"]?.boolValue ?? false,
            is_archived: row["is_archived"]?.boolValue ?? false
        )
    }

    public func archiveUnplannedSubtype(id: String) throws -> UnplannedSubtypeRecord {
        let rows = try storage.db.query("SELECT * FROM unplanned_subtypes WHERE id = ?;", [.text(id)])
        guard let row = rows.first else {
            throw PTTError.notFound("Unplanned subtype '\(id)' not found.")
        }
        try storage.db.execute("UPDATE unplanned_subtypes SET is_archived = 1 WHERE id = ?;", [.text(id)])
        return UnplannedSubtypeRecord(
            id: id,
            name: row["name"]?.stringValue ?? "",
            slug: row["slug"]?.stringValue ?? "",
            is_default: row["is_default"]?.boolValue ?? false,
            is_archived: true
        )
    }

    public func listUnplannedSubtypes(includeArchived: Bool = false) throws -> [UnplannedSubtypeRecord] {
        try storage.listUnplannedSubtypes(includeArchived: includeArchived)
    }
}
