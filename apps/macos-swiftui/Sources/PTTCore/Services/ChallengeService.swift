import Foundation

public struct ChallengePromotionResult: Codable, Sendable {
    public let promoted_kind: String
    public let goal: GoalRecord?
    public let milestone: GoalMilestoneRecord?

    public init(promoted_kind: String, goal: GoalRecord? = nil, milestone: GoalMilestoneRecord? = nil) {
        self.promoted_kind = promoted_kind
        self.goal = goal
        self.milestone = milestone
    }
}

public final class ChallengeService: @unchecked Sendable {
    private static let allowedDimensions: Set<String> = ["technical", "educational", "communication", "custom"]
    private static let allowedSeverities: Set<String> = ["low", "medium", "high", "critical"]

    private let storage: VaultStorage
    private let goalService: GoalService

    public init(storage: VaultStorage, goalService: GoalService) {
        self.storage = storage
        self.goalService = goalService
    }

    public func logChallenge(
        title: String,
        dimension: String,
        occurredDate: String,
        customTag: String? = nil,
        notesMD: String = "",
        blockedMinutes: Int? = nil,
        severity: String? = nil,
        recurrenceKey: String? = nil,
        workEntryID: String? = nil,
        goalIDs: [String] = [],
        attachmentPaths: [String] = [],
        excludeFromExport: Bool = false,
        now: Date = Date()
    ) throws -> ChallengeRecord {
        let chalID = "chal_\(UUID().uuidString.lowercased())"
        return try storage.runWithAttachmentStaging { stageFile in
            var stagedAttachments: [AttachmentRecord] = []
            for path in attachmentPaths {
                stagedAttachments.append(try stageFile(path, "challenge", chalID, now))
            }

            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                throw PTTError.validation("Challenge title must not be empty.")
            }
            guard Self.allowedDimensions.contains(dimension) else {
                throw PTTError.validation("Invalid challenge dimension '\(dimension)'.")
            }
            try PTTDateCodec.validateYMD(occurredDate, fieldName: "occurred_date")

            if let blockedMinutes, blockedMinutes < 0 {
                throw PTTError.validation("blocked_minutes must be >= 0.")
            }
            if let severity, !Self.allowedSeverities.contains(severity) {
                throw PTTError.validation("Invalid challenge severity '\(severity)'.")
            }
            if let workEntryID {
                let wRows = try storage.db.query("SELECT id FROM work_entries WHERE id = ?;", [.text(workEntryID)])
                if wRows.isEmpty {
                    throw PTTError.notFound("Work entry '\(workEntryID)' not found.")
                }
            }

            let dedupGoals = WorkLedgerService.deduplicatePreservingOrder(goalIDs)
            for gid in dedupGoals {
                let gRows = try storage.db.query("SELECT id FROM goals WHERE id = ?;", [.text(gid)])
                if gRows.isEmpty {
                    throw PTTError.notFound("Goal '\(gid)' not found.")
                }
            }

            let normRecurrence = recurrenceKey?.trimmingCharacters(in: .whitespacesAndNewlines)
            let finalRecurrence = (normRecurrence?.isEmpty == false) ? normRecurrence : nil
            let nowISO = PTTDateCodec.formatISO8601UTC(now)

            try storage.db.execute(
                """
                INSERT INTO challenges (id, title, dimension, custom_tag, notes_md, blocked_minutes, severity, recurrence_key, occurred_date, work_entry_id, exclude_from_export, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
                """,
                [
                    .text(chalID),
                    .text(trimmed),
                    .text(dimension),
                    customTag.map { .text($0) } ?? .null,
                    .text(notesMD),
                    blockedMinutes.map { .integer(Int64($0)) } ?? .null,
                    severity.map { .text($0) } ?? .null,
                    finalRecurrence.map { .text($0) } ?? .null,
                    .text(occurredDate),
                    workEntryID.map { .text($0) } ?? .null,
                    .integer(excludeFromExport ? 1 : 0),
                    .text(nowISO),
                ]
            )

            for gid in dedupGoals {
                try storage.db.execute(
                    "INSERT OR IGNORE INTO challenge_links (challenge_id, goal_id) VALUES (?, ?);",
                    [.text(chalID), .text(gid)]
                )
            }

            return ChallengeRecord(
                id: chalID,
                title: trimmed,
                dimension: dimension,
                custom_tag: customTag,
                notes_md: notesMD,
                blocked_minutes: blockedMinutes,
                severity: severity,
                recurrence_key: finalRecurrence,
                occurred_date: occurredDate,
                work_entry_id: workEntryID,
                goal_ids: dedupGoals,
                attachments: stagedAttachments,
                exclude_from_export: excludeFromExport,
                created_at: nowISO
            )
        }
    }

    public func promoteToGoal(
        challengeID: String,
        cycleID: String? = nil,
        targetGoalID: String? = nil,
        title: String? = nil,
        now: Date = Date()
    ) throws -> ChallengePromotionResult {
        let rows = try storage.db.query("SELECT * FROM challenges WHERE id = ?;", [.text(challengeID)])
        guard let chalRow = rows.first else {
            throw PTTError.notFound("Challenge '\(challengeID)' not found.")
        }
        let defaultTitle = chalRow["title"]?.stringValue ?? "Growth Action"
        let resolvedTitle = (title?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? defaultTitle

        return try storage.db.inTransaction {
            if let targetGoalID {
                let milestone = try goalService.addMilestone(goalID: targetGoalID, title: resolvedTitle)
                try storage.db.execute(
                    "INSERT OR IGNORE INTO challenge_links (challenge_id, goal_id) VALUES (?, ?);",
                    [.text(challengeID), .text(targetGoalID)]
                )
                return ChallengePromotionResult(promoted_kind: "goal_milestone", milestone: milestone)
            } else {
                guard let cycleID else {
                    throw PTTError.validation("Either target_goal_id or cycle_id is required to promote a challenge.")
                }
                let createdGoal = try goalService.createGoal(
                    cycleID: cycleID,
                    title: resolvedTitle,
                    description: chalRow["notes_md"]?.stringValue ?? "",
                    goalKind: "personal_growth",
                    healthStatus: "on_track",
                    priority: 2,
                    originChallengeID: challengeID,
                    now: now
                )
                try storage.db.execute(
                    "INSERT OR IGNORE INTO challenge_links (challenge_id, goal_id) VALUES (?, ?);",
                    [.text(challengeID), .text(createdGoal.id)]
                )
                return ChallengePromotionResult(promoted_kind: "personal_growth_goal", goal: createdGoal)
            }
        }
    }

    public func listChallenges(
        startDate: String? = nil,
        endDate: String? = nil,
        includePrivate: Bool = true
    ) throws -> (challenges: [ChallengeRecord], recurrenceGroups: [ChallengeRecurrenceGroup]) {
        var clauses: [String] = []
        var params: [SQLValue] = []
        if let startDate {
            clauses.append("occurred_date >= ?")
            params.append(.text(startDate))
        }
        if let endDate {
            clauses.append("occurred_date <= ?")
            params.append(.text(endDate))
        }
        if !includePrivate {
            clauses.append("exclude_from_export = 0")
        }
        let whereSQL = clauses.isEmpty ? "" : "WHERE " + clauses.joined(separator: " AND ")
        let rows = try storage.db.query(
            "SELECT * FROM challenges \(whereSQL) ORDER BY occurred_date ASC, created_at ASC, id ASC;",
            params
        )

        let linkRows = try storage.db.query("SELECT challenge_id, goal_id FROM challenge_links;")
        var goalsByChal: [String: [String]] = [:]
        for lr in linkRows {
            if let cid = lr["challenge_id"]?.stringValue, let gid = lr["goal_id"]?.stringValue {
                goalsByChal[cid, default: []].append(gid)
            }
        }
        let attByChal = try storage.listAttachmentsByOwner(ownerType: "challenge")

        let challenges: [ChallengeRecord] = rows.map { row in
            let cid = row["id"]?.stringValue ?? ""
            return ChallengeRecord(
                id: cid,
                title: row["title"]?.stringValue ?? "",
                dimension: row["dimension"]?.stringValue ?? "technical",
                custom_tag: row["custom_tag"]?.stringValue,
                notes_md: row["notes_md"]?.stringValue ?? "",
                blocked_minutes: row["blocked_minutes"]?.intValue,
                severity: row["severity"]?.stringValue,
                recurrence_key: row["recurrence_key"]?.stringValue,
                occurred_date: row["occurred_date"]?.stringValue ?? "",
                work_entry_id: row["work_entry_id"]?.stringValue,
                goal_ids: goalsByChal[cid] ?? [],
                attachments: attByChal[cid] ?? [],
                exclude_from_export: row["exclude_from_export"]?.boolValue ?? false,
                created_at: row["created_at"]?.stringValue ?? ""
            )
        }

        // Compute recurrence groups across all challenges in date window (blocked minutes still reconcile even when private notes are redacted)
        var allDateClauses: [String] = []
        var allDateParams: [SQLValue] = []
        if let startDate {
            allDateClauses.append("occurred_date >= ?")
            allDateParams.append(.text(startDate))
        }
        if let endDate {
            allDateClauses.append("occurred_date <= ?")
            allDateParams.append(.text(endDate))
        }
        let recWhere = allDateClauses.isEmpty ? "" : "WHERE " + allDateClauses.joined(separator: " AND ")
        let recSourceRows = includePrivate ? rows : try storage.db.query("SELECT id, recurrence_key, blocked_minutes, exclude_from_export FROM challenges \(recWhere) ORDER BY id ASC;", allDateParams)

        var grouped: [String: (count: Int, blocked: Int, ids: [String])] = [:]
        for r in recSourceRows {
            guard let rKey = r["recurrence_key"]?.stringValue, !rKey.isEmpty else { continue }
            if !includePrivate && (r["exclude_from_export"]?.boolValue ?? false) {
                continue
            }
            let cid = r["id"]?.stringValue ?? ""
            let bm = r["blocked_minutes"]?.intValue ?? 0
            var cur = grouped[rKey] ?? (0, 0, [])
            cur.count += 1
            cur.blocked += bm
            cur.ids.append(cid)
            grouped[rKey] = cur
        }

        let recurrenceGroups = grouped.keys.sorted().map { key in
            let item = grouped[key]!
            return ChallengeRecurrenceGroup(
                recurrence_key: key,
                count: item.count,
                total_blocked_minutes: item.blocked,
                challenge_ids: item.ids
            )
        }

        return (challenges, recurrenceGroups)
    }
}
