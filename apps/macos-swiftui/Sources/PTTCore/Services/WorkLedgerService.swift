import Foundation

public struct WorkBatchItemInput: Codable, Sendable {
    public let title: String
    public let capture_mode: String?
    public let primary_category_id: String
    public let unplanned_subtype_id: String?
    public let duration_minutes: Int
    public let occurred_date: String
    public let goal_ids: [String]?
    public let notes_md: String?
    public let exclude_from_export: Bool?

    public init(
        title: String,
        capture_mode: String? = nil,
        primary_category_id: String,
        unplanned_subtype_id: String? = nil,
        duration_minutes: Int,
        occurred_date: String,
        goal_ids: [String]? = nil,
        notes_md: String? = nil,
        exclude_from_export: Bool? = nil
    ) {
        self.title = title
        self.capture_mode = capture_mode
        self.primary_category_id = primary_category_id
        self.unplanned_subtype_id = unplanned_subtype_id
        self.duration_minutes = duration_minutes
        self.occurred_date = occurred_date
        self.goal_ids = goal_ids
        self.notes_md = notes_md
        self.exclude_from_export = exclude_from_export
    }
}

public final class WorkLedgerService: @unchecked Sendable {
    private static let allowedModes: Set<String> = ["quick_log", "detailed_entry", "live_timer"]

    private let storage: VaultStorage

    public init(storage: VaultStorage) {
        self.storage = storage
    }

    // MARK: - Custom Category Lifecycle

    public func createCategory(name: String, sortOrder: Int? = nil) throws -> CategoryRecord {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw PTTError.validation("Category name must not be empty.")
        }
        let activeCats = try storage.listCategories(includeArchived: false)
        if activeCats.contains(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            throw PTTError.conflict("Active category '\(trimmed)' already exists.")
        }
        let allCats = try storage.listCategories(includeArchived: true)
        let baseSlug = VaultStorage.slugify(trimmed)
        let slug = allCats.contains(where: { $0.slug == baseSlug })
            ? "\(baseSlug)-\(UUID().uuidString.prefix(6).lowercased())"
            : baseSlug
        let nextOrder = sortOrder ?? ((allCats.map(\.sort_order).max() ?? 0) + 1)
        let cid = "cat_\(UUID().uuidString.lowercased())"

        try storage.db.execute(
            "INSERT INTO categories (id, name, slug, is_default, is_archived, sort_order) VALUES (?, ?, ?, 0, 0, ?);",
            [.text(cid), .text(trimmed), .text(slug), .integer(Int64(nextOrder))]
        )
        return CategoryRecord(
            id: cid,
            name: trimmed,
            slug: slug,
            is_default: false,
            is_archived: false,
            sort_order: nextOrder
        )
    }

    public func updateCategory(id: String, name: String? = nil, sortOrder: Int? = nil) throws -> CategoryRecord {
        let rows = try storage.db.query("SELECT * FROM categories WHERE id = ?;", [.text(id)])
        guard let row = rows.first else {
            throw PTTError.notFound("Category '\(id)' not found.")
        }
        let nextName = (name ?? (row["name"]?.stringValue ?? "")).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nextName.isEmpty else {
            throw PTTError.validation("Category name must not be empty.")
        }
        if let name {
            let activeCats = try storage.listCategories(includeArchived: false)
            if activeCats.contains(where: { $0.id != id && $0.name.caseInsensitiveCompare(name.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame }) {
                throw PTTError.conflict("Another active category with name '\(nextName)' already exists.")
            }
        }
        let nextOrder = sortOrder ?? (row["sort_order"]?.intValue ?? 0)
        try storage.db.execute(
            "UPDATE categories SET name = ?, sort_order = ? WHERE id = ?;",
            [.text(nextName), .integer(Int64(nextOrder)), .text(id)]
        )
        return CategoryRecord(
            id: id,
            name: nextName,
            slug: row["slug"]?.stringValue ?? "",
            is_default: row["is_default"]?.boolValue ?? false,
            is_archived: row["is_archived"]?.boolValue ?? false,
            sort_order: nextOrder
        )
    }

    public func archiveCategory(id: String) throws -> CategoryRecord {
        let rows = try storage.db.query("SELECT * FROM categories WHERE id = ?;", [.text(id)])
        guard let row = rows.first else {
            throw PTTError.notFound("Category '\(id)' not found.")
        }
        try storage.db.execute("UPDATE categories SET is_archived = 1 WHERE id = ?;", [.text(id)])
        return CategoryRecord(
            id: id,
            name: row["name"]?.stringValue ?? "",
            slug: row["slug"]?.stringValue ?? "",
            is_default: row["is_default"]?.boolValue ?? false,
            is_archived: true,
            sort_order: row["sort_order"]?.intValue ?? 0
        )
    }

    public func listCategories(includeArchived: Bool = false) throws -> [CategoryRecord] {
        try storage.listCategories(includeArchived: includeArchived)
    }

    // MARK: - Work Entry CRUD & Batch Ingestion

    public func logWork(
        title: String,
        captureMode: String = "quick_log",
        primaryCategoryID: String,
        unplannedSubtypeID: String? = nil,
        durationMinutes: Int,
        occurredDate: String,
        startedAt: String? = nil,
        endedAt: String? = nil,
        goalIDs: [String] = [],
        notesMD: String = "",
        externalURLs: [String] = [],
        attachmentPaths: [String] = [],
        excludeFromExport: Bool = false,
        now: Date = Date()
    ) throws -> (workEntry: WorkEntryRecord, elapsedMs: Double) {
        let startTick = DispatchTime.now().uptimeNanoseconds

        let entryID = "wrk_\(UUID().uuidString.lowercased())"
        let createdRecord = try storage.runWithAttachmentStaging { stageFile in
            var stagedAttachments: [AttachmentRecord] = []
            for path in attachmentPaths {
                let att = try stageFile(path, "work_entry", entryID, now)
                stagedAttachments.append(att)
            }

            let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedTitle.isEmpty else {
                throw PTTError.validation("Work entry title must not be empty.")
            }
            guard Self.allowedModes.contains(captureMode) else {
                throw PTTError.validation("Invalid capture_mode '\(captureMode)'.")
            }
            guard (1...1440).contains(durationMinutes) else {
                throw PTTError.validation("duration_minutes must be between 1 and 1440; got \(durationMinutes).")
            }
            try PTTDateCodec.validateYMD(occurredDate, fieldName: "occurred_date")
            try Self.validateURLs(externalURLs)

            // Validate active primary category
            let catRows = try storage.db.query("SELECT id, is_archived FROM categories WHERE id = ?;", [.text(primaryCategoryID)])
            guard let catRow = catRows.first else {
                throw PTTError.validation("Unknown primary_category_id '\(primaryCategoryID)'.")
            }
            if catRow["is_archived"]?.boolValue == true {
                throw PTTError.validation("Cannot log new work entry against archived category '\(primaryCategoryID)'.")
            }

            let dedupGoals = Self.deduplicatePreservingOrder(goalIDs)
            if !dedupGoals.isEmpty && unplannedSubtypeID != nil {
                throw PTTError.validation("Conflicting classification: work entry cannot specify both goal_ids and unplanned_subtype_id.")
            }

            if let unplannedSubtypeID {
                let subRows = try storage.db.query("SELECT id, is_archived FROM unplanned_subtypes WHERE id = ?;", [.text(unplannedSubtypeID)])
                guard let subRow = subRows.first, subRow["is_archived"]?.boolValue == false else {
                    throw PTTError.validation("Invalid or archived unplanned_subtype_id '\(unplannedSubtypeID)'.")
                }
            }

            for gid in dedupGoals {
                let gRows = try storage.db.query("SELECT id FROM goals WHERE id = ?;", [.text(gid)])
                if gRows.isEmpty {
                    throw PTTError.notFound("Referenced goal '\(gid)' does not exist.")
                }
            }

            let nowISO = PTTDateCodec.formatISO8601UTC(now)
            let urlsJSON = String(data: try JSONEncoder().encode(externalURLs), encoding: .utf8) ?? "[]"

            try storage.db.execute(
                """
                INSERT INTO work_entries (id, title, notes_md, capture_mode, primary_category_id, unplanned_subtype_id, duration_minutes, occurred_date, started_at, ended_at, external_urls_json, exclude_from_export, created_at, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
                """,
                [
                    .text(entryID),
                    .text(trimmedTitle),
                    .text(notesMD),
                    .text(captureMode),
                    .text(primaryCategoryID),
                    unplannedSubtypeID.map { .text($0) } ?? .null,
                    .integer(Int64(durationMinutes)),
                    .text(occurredDate),
                    startedAt.map { .text($0) } ?? .null,
                    endedAt.map { .text($0) } ?? .null,
                    .text(urlsJSON),
                    .integer(excludeFromExport ? 1 : 0),
                    .text(nowISO),
                    .text(nowISO),
                ]
            )

            for gid in dedupGoals {
                try storage.db.execute(
                    "INSERT OR IGNORE INTO goal_evidence_links (work_entry_id, goal_id) VALUES (?, ?);",
                    [.text(entryID), .text(gid)]
                )
            }

            return WorkEntryRecord(
                id: entryID,
                title: trimmedTitle,
                notes_md: notesMD,
                capture_mode: captureMode,
                primary_category_id: primaryCategoryID,
                unplanned_subtype_id: unplannedSubtypeID,
                duration_minutes: durationMinutes,
                occurred_date: occurredDate,
                started_at: startedAt,
                ended_at: endedAt,
                external_urls: externalURLs,
                goal_ids: dedupGoals,
                attachments: stagedAttachments,
                exclude_from_export: excludeFromExport,
                created_at: nowISO,
                updated_at: nowISO
            )
        }

        let elapsedMs = Double(DispatchTime.now().uptimeNanoseconds - startTick) / 1_000_000.0
        return (createdRecord, elapsedMs)
    }

    public func batchLogWork(entries: [WorkBatchItemInput], now: Date = Date()) throws -> Int {
        let nowISO = PTTDateCodec.formatISO8601UTC(now)
        try storage.db.inTransaction {
            for item in entries {
                let entryID = "wrk_\(UUID().uuidString.lowercased())"
                let mode = item.capture_mode ?? "quick_log"
                let trimmed = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty, (1...1440).contains(item.duration_minutes) else {
                    throw PTTError.validation("Invalid batch work entry '\(item.title)'.")
                }
                let dedupGoals = Self.deduplicatePreservingOrder(item.goal_ids ?? [])
                if !dedupGoals.isEmpty && item.unplanned_subtype_id != nil {
                    throw PTTError.validation("Batch work entry cannot specify both goal_ids and unplanned_subtype_id.")
                }
                try storage.db.execute(
                    """
                    INSERT INTO work_entries (id, title, notes_md, capture_mode, primary_category_id, unplanned_subtype_id, duration_minutes, occurred_date, started_at, ended_at, external_urls_json, exclude_from_export, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL, '[]', ?, ?, ?);
                    """,
                    [
                        .text(entryID),
                        .text(trimmed),
                        .text(item.notes_md ?? ""),
                        .text(mode),
                        .text(item.primary_category_id),
                        item.unplanned_subtype_id.map { .text($0) } ?? .null,
                        .integer(Int64(item.duration_minutes)),
                        .text(item.occurred_date),
                        .integer((item.exclude_from_export ?? false) ? 1 : 0),
                        .text(nowISO),
                        .text(nowISO),
                    ]
                )
                for gid in dedupGoals {
                    try storage.db.execute(
                        "INSERT OR IGNORE INTO goal_evidence_links (work_entry_id, goal_id) VALUES (?, ?);",
                        [.text(entryID), .text(gid)]
                    )
                }
            }
        }
        return entries.count
    }

    public func updateWork(
        id: String,
        title: String? = nil,
        primaryCategoryID: String? = nil,
        unplannedSubtypeID: String?? = nil,
        durationMinutes: Int? = nil,
        occurredDate: String? = nil,
        goalIDs: [String]? = nil,
        notesMD: String? = nil,
        externalURLs: [String]? = nil,
        excludeFromExport: Bool? = nil,
        now: Date = Date()
    ) throws -> WorkEntryRecord {
        let existing = try getWork(id: id)
        let nextTitle = (title ?? existing.title).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nextTitle.isEmpty else {
            throw PTTError.validation("Work entry title must not be empty.")
        }
        let nextDuration = durationMinutes ?? existing.duration_minutes
        guard (1...1440).contains(nextDuration) else {
            throw PTTError.validation("duration_minutes must be between 1 and 1440.")
        }
        let nextDate = occurredDate ?? existing.occurred_date
        try PTTDateCodec.validateYMD(nextDate, fieldName: "occurred_date")

        let nextCategory = primaryCategoryID ?? existing.primary_category_id
        if nextCategory != existing.primary_category_id {
            let catRows = try storage.db.query("SELECT id, is_archived FROM categories WHERE id = ?;", [.text(nextCategory)])
            guard let row = catRows.first, row["is_archived"]?.boolValue == false else {
                throw PTTError.validation("Cannot assign archived or unknown primary_category_id '\(nextCategory)'.")
            }
        }

        let nextGoals = goalIDs.map(Self.deduplicatePreservingOrder) ?? existing.goal_ids
        var nextUnplanned: String?
        if let explicitUnplanned = unplannedSubtypeID {
            nextUnplanned = explicitUnplanned
        } else {
            nextUnplanned = nextGoals.isEmpty ? existing.unplanned_subtype_id : nil
        }
        if !nextGoals.isEmpty && nextUnplanned != nil {
            throw PTTError.validation("Work entry cannot have both goal_ids and unplanned_subtype_id.")
        }

        let nextURLs = externalURLs ?? existing.external_urls
        try Self.validateURLs(nextURLs)
        let urlsJSON = String(data: try JSONEncoder().encode(nextURLs), encoding: .utf8) ?? "[]"
        let nextNotes = notesMD ?? existing.notes_md
        let nextExclude = excludeFromExport ?? existing.exclude_from_export
        let nowISO = PTTDateCodec.formatISO8601UTC(now)

        try storage.db.inTransaction {
            try storage.db.execute(
                """
                UPDATE work_entries
                SET title = ?, notes_md = ?, primary_category_id = ?, unplanned_subtype_id = ?, duration_minutes = ?, occurred_date = ?, external_urls_json = ?, exclude_from_export = ?, updated_at = ?
                WHERE id = ?;
                """,
                [
                    .text(nextTitle),
                    .text(nextNotes),
                    .text(nextCategory),
                    nextUnplanned.map { .text($0) } ?? .null,
                    .integer(Int64(nextDuration)),
                    .text(nextDate),
                    .text(urlsJSON),
                    .integer(nextExclude ? 1 : 0),
                    .text(nowISO),
                    .text(id),
                ]
            )
            if goalIDs != nil {
                try storage.db.execute("DELETE FROM goal_evidence_links WHERE work_entry_id = ?;", [.text(id)])
                for gid in nextGoals {
                    try storage.db.execute(
                        "INSERT OR IGNORE INTO goal_evidence_links (work_entry_id, goal_id) VALUES (?, ?);",
                        [.text(id), .text(gid)]
                    )
                }
            }
        }

        return try getWork(id: id)
    }

    public func getWork(id: String) throws -> WorkEntryRecord {
        let rows = try storage.db.query("SELECT * FROM work_entries WHERE id = ?;", [.text(id)])
        guard let row = rows.first else {
            throw PTTError.notFound("Work entry '\(id)' not found.")
        }
        return try hydrateWorkEntries([row]).first!
    }

    public func listWork(startDate: String? = nil, endDate: String? = nil) throws -> [WorkEntryRecord] {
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
        let whereSQL = clauses.isEmpty ? "" : "WHERE " + clauses.joined(separator: " AND ")
        let rows = try storage.db.query(
            "SELECT * FROM work_entries \(whereSQL) ORDER BY occurred_date ASC, created_at ASC, id ASC;",
            params
        )
        return try hydrateWorkEntries(rows)
    }

    private func hydrateWorkEntries(_ rows: [[String: SQLValue]]) throws -> [WorkEntryRecord] {
        guard !rows.isEmpty else { return [] }
        let linkRows = try storage.db.query("SELECT work_entry_id, goal_id FROM goal_evidence_links;")
        var goalsByWork: [String: [String]] = [:]
        for lr in linkRows {
            if let wid = lr["work_entry_id"]?.stringValue, let gid = lr["goal_id"]?.stringValue {
                goalsByWork[wid, default: []].append(gid)
            }
        }
        let attByWork = try storage.listAttachmentsByOwner(ownerType: "work_entry")

        return rows.map { row in
            let wid = row["id"]?.stringValue ?? ""
            let urlsStr = row["external_urls_json"]?.stringValue ?? "[]"
            let urls = (try? JSONDecoder().decode([String].self, from: Data(urlsStr.utf8))) ?? []
            return WorkEntryRecord(
                id: wid,
                title: row["title"]?.stringValue ?? "",
                notes_md: row["notes_md"]?.stringValue ?? "",
                capture_mode: row["capture_mode"]?.stringValue ?? "quick_log",
                primary_category_id: row["primary_category_id"]?.stringValue ?? "",
                unplanned_subtype_id: row["unplanned_subtype_id"]?.stringValue,
                duration_minutes: row["duration_minutes"]?.intValue ?? 0,
                occurred_date: row["occurred_date"]?.stringValue ?? "",
                started_at: row["started_at"]?.stringValue,
                ended_at: row["ended_at"]?.stringValue,
                external_urls: urls,
                goal_ids: goalsByWork[wid] ?? [],
                attachments: attByWork[wid] ?? [],
                exclude_from_export: row["exclude_from_export"]?.boolValue ?? false,
                created_at: row["created_at"]?.stringValue ?? "",
                updated_at: row["updated_at"]?.stringValue ?? ""
            )
        }
    }

    public static func deduplicatePreservingOrder(_ items: [String]) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for item in items {
            if seen.insert(item).inserted {
                out.append(item)
            }
        }
        return out
    }

    private static func validateURLs(_ urls: [String]) throws {
        for raw in urls {
            guard let parsed = URL(string: raw), let scheme = parsed.scheme, !scheme.isEmpty else {
                throw PTTError.validation("Invalid external URL '\(raw)'.")
            }
        }
    }
}
