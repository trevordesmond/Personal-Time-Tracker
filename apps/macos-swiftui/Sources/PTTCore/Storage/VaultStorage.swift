import CryptoKit
import Foundation

public struct VaultInitResult: Codable, Sendable {
    public let vault_path: String
    public let db_path: String
    public let attachments_dir: String
    public let schema_version: Int
    public let categories: [CategoryRecord]
    public let unplanned_subtypes: [UnplannedSubtypeRecord]
}

public struct VaultBackupResult: Codable, Sendable {
    public let backup_json_path: String
    public let attachments_copied: Int
}

public struct VaultRestoreResult: Codable, Sendable {
    public let restored_counts: [String: Int]
    public let verified_attachments: Int
}

public struct VaultCSVExportResult: Codable, Sendable {
    public let files: [String: String]
}

public struct PortableVaultBackupV1: Codable, Sendable {
    public let schema_version: String
    public let exported_at: String
    public let performance_cycles: [[String: String?]]
    public let categories: [CategoryRecord]
    public let unplanned_subtypes: [UnplannedSubtypeRecord]
    public let goals: [[String: String?]]
    public let goal_revisions: [[String: String?]]
    public let goal_milestones: [[String: String?]]
    public let work_entries: [[String: String?]]
    public let goal_evidence_links: [[String: String]]
    public let challenges: [[String: String?]]
    public let challenge_links: [[String: String]]
    public let feedback_entries: [[String: String?]]
    public let feedback_links: [[String: String]]
    public let attachments: [AttachmentRecord]
    public let reflection_checkins: [[String: String?]]
    public let ai_draft_suggestions: [[String: String?]]
    public let vault_settings: [String: String]
}

public final class VaultStorage: @unchecked Sendable {
    public static let currentSchemaVersion = 1
    public static let backupFormatVersion = "ptt-vault-backup-v1"

    public let vaultURL: URL
    public let dbURL: URL
    public let attachmentsURL: URL
    public let db: SQLiteDatabase

    public init(vaultURL: URL) throws {
        self.vaultURL = vaultURL
        self.dbURL = vaultURL.appendingPathComponent("ptt-vault.sqlite")
        self.attachmentsURL = vaultURL.appendingPathComponent("attachments")
        try FileManager.default.createDirectory(at: vaultURL, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: attachmentsURL, withIntermediateDirectories: true)
        self.db = try SQLiteDatabase(dbURL: dbURL)
        try migrateAndSeedIfNeeded()
    }

    @discardableResult
    public func initializeVault() throws -> VaultInitResult {
        try migrateAndSeedIfNeeded()
        return VaultInitResult(
            vault_path: vaultURL.path,
            db_path: dbURL.path,
            attachments_dir: attachmentsURL.path,
            schema_version: Self.currentSchemaVersion,
            categories: try listCategories(includeArchived: true),
            unplanned_subtypes: try listUnplannedSubtypes(includeArchived: true)
        )
    }

    private func migrateAndSeedIfNeeded() throws {
        try db.inTransaction {
            try db.executeScript("""
                CREATE TABLE IF NOT EXISTS schema_migrations (
                    version INTEGER PRIMARY KEY,
                    applied_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS vault_settings (
                    key TEXT PRIMARY KEY,
                    value_json TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS performance_cycles (
                    id TEXT PRIMARY KEY,
                    label TEXT NOT NULL,
                    start_year INTEGER NOT NULL,
                    start_month INTEGER NOT NULL CHECK(start_month BETWEEN 1 AND 12),
                    start_date TEXT NOT NULL,
                    end_date TEXT NOT NULL,
                    is_active INTEGER NOT NULL DEFAULT 0
                );

                CREATE TABLE IF NOT EXISTS categories (
                    id TEXT PRIMARY KEY,
                    name TEXT NOT NULL,
                    slug TEXT NOT NULL UNIQUE,
                    is_default INTEGER NOT NULL DEFAULT 0,
                    is_archived INTEGER NOT NULL DEFAULT 0,
                    sort_order INTEGER NOT NULL DEFAULT 0
                );

                CREATE TABLE IF NOT EXISTS unplanned_subtypes (
                    id TEXT PRIMARY KEY,
                    name TEXT NOT NULL,
                    slug TEXT NOT NULL UNIQUE,
                    is_default INTEGER NOT NULL DEFAULT 0,
                    is_archived INTEGER NOT NULL DEFAULT 0
                );

                CREATE TABLE IF NOT EXISTS goals (
                    id TEXT PRIMARY KEY,
                    cycle_id TEXT NOT NULL REFERENCES performance_cycles(id) ON DELETE CASCADE,
                    title TEXT NOT NULL,
                    description TEXT NOT NULL DEFAULT '',
                    goal_kind TEXT NOT NULL CHECK(goal_kind IN ('assigned', 'personal_growth')),
                    health_status TEXT NOT NULL CHECK(health_status IN ('on_track', 'at_risk', 'blocked', 'completed', 'retired')),
                    priority INTEGER NOT NULL DEFAULT 1,
                    origin_challenge_id TEXT NULL,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS goal_revisions (
                    id TEXT PRIMARY KEY,
                    goal_id TEXT NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
                    revision_number INTEGER NOT NULL,
                    previous_snapshot_json TEXT NOT NULL,
                    change_summary TEXT NOT NULL,
                    changed_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS goal_milestones (
                    id TEXT PRIMARY KEY,
                    goal_id TEXT NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
                    title TEXT NOT NULL,
                    is_completed INTEGER NOT NULL DEFAULT 0,
                    completed_at TEXT NULL
                );

                CREATE TABLE IF NOT EXISTS work_entries (
                    id TEXT PRIMARY KEY,
                    title TEXT NOT NULL CHECK(length(trim(title)) > 0),
                    notes_md TEXT NOT NULL DEFAULT '',
                    capture_mode TEXT NOT NULL CHECK(capture_mode IN ('quick_log', 'detailed_entry', 'live_timer')),
                    primary_category_id TEXT NOT NULL REFERENCES categories(id),
                    unplanned_subtype_id TEXT NULL REFERENCES unplanned_subtypes(id),
                    duration_minutes INTEGER NOT NULL CHECK(duration_minutes BETWEEN 1 AND 1440),
                    occurred_date TEXT NOT NULL,
                    started_at TEXT NULL,
                    ended_at TEXT NULL,
                    external_urls_json TEXT NOT NULL DEFAULT '[]',
                    exclude_from_export INTEGER NOT NULL DEFAULT 0,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS goal_evidence_links (
                    work_entry_id TEXT NOT NULL REFERENCES work_entries(id) ON DELETE CASCADE,
                    goal_id TEXT NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
                    PRIMARY KEY (work_entry_id, goal_id)
                );

                CREATE TABLE IF NOT EXISTS active_timer_state (
                    singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
                    title TEXT NULL,
                    primary_category_id TEXT NULL REFERENCES categories(id),
                    goal_ids_json TEXT NOT NULL DEFAULT '[]',
                    state TEXT NOT NULL CHECK(state IN ('IDLE', 'RUNNING', 'SLEEP_IDLE_RECOVERY_PENDING', 'STOPPED_SAVED', 'DISCARDED')),
                    started_at TEXT NULL,
                    accumulated_active_seconds INTEGER NOT NULL DEFAULT 0,
                    idle_started_at TEXT NULL,
                    detected_idle_seconds INTEGER NOT NULL DEFAULT 0
                );

                CREATE TABLE IF NOT EXISTS challenges (
                    id TEXT PRIMARY KEY,
                    title TEXT NOT NULL CHECK(length(trim(title)) > 0),
                    dimension TEXT NOT NULL CHECK(dimension IN ('technical', 'educational', 'communication', 'custom')),
                    custom_tag TEXT NULL,
                    notes_md TEXT NOT NULL DEFAULT '',
                    blocked_minutes INTEGER NULL CHECK(blocked_minutes IS NULL OR blocked_minutes >= 0),
                    severity TEXT NULL CHECK(severity IS NULL OR severity IN ('low', 'medium', 'high', 'critical')),
                    recurrence_key TEXT NULL,
                    occurred_date TEXT NOT NULL,
                    work_entry_id TEXT NULL REFERENCES work_entries(id) ON DELETE SET NULL,
                    exclude_from_export INTEGER NOT NULL DEFAULT 0,
                    created_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS challenge_links (
                    challenge_id TEXT NOT NULL REFERENCES challenges(id) ON DELETE CASCADE,
                    goal_id TEXT NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
                    PRIMARY KEY (challenge_id, goal_id)
                );

                CREATE TABLE IF NOT EXISTS feedback_entries (
                    id TEXT PRIMARY KEY,
                    source_name TEXT NOT NULL CHECK(length(trim(source_name)) > 0),
                    source_role TEXT NOT NULL CHECK(source_role IN ('peer', 'manager', 'stakeholder', 'self_other')),
                    received_date TEXT NOT NULL,
                    notes_md TEXT NOT NULL CHECK(length(trim(notes_md)) > 0),
                    external_urls_json TEXT NOT NULL DEFAULT '[]',
                    exclude_from_export INTEGER NOT NULL DEFAULT 0,
                    created_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS feedback_links (
                    id TEXT PRIMARY KEY,
                    feedback_id TEXT NOT NULL REFERENCES feedback_entries(id) ON DELETE CASCADE,
                    target_type TEXT NOT NULL CHECK(target_type IN ('goal', 'work_entry', 'challenge')),
                    target_id TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS attachments (
                    id TEXT PRIMARY KEY,
                    owner_type TEXT NOT NULL CHECK(owner_type IN ('work_entry', 'feedback', 'challenge')),
                    owner_id TEXT NOT NULL,
                    original_filename TEXT NOT NULL,
                    vault_rel_path TEXT NOT NULL,
                    mime_type TEXT NOT NULL,
                    byte_size INTEGER NOT NULL,
                    sha256_hex TEXT NOT NULL,
                    created_at TEXT NOT NULL
                );

                CREATE TABLE IF NOT EXISTS reflection_checkins (
                    id TEXT PRIMARY KEY,
                    cycle_id TEXT NOT NULL REFERENCES performance_cycles(id) ON DELETE CASCADE,
                    horizon TEXT NOT NULL CHECK(horizon IN ('weekly', 'monthly', 'quarterly', 'year_end')),
                    period_start TEXT NOT NULL,
                    period_end TEXT NOT NULL,
                    prompts_and_responses_json TEXT NOT NULL,
                    updated_at TEXT NOT NULL,
                    UNIQUE(cycle_id, horizon, period_start, period_end)
                );

                CREATE TABLE IF NOT EXISTS ai_draft_suggestions (
                    id TEXT PRIMARY KEY,
                    horizon TEXT NOT NULL,
                    period_start TEXT NOT NULL,
                    period_end TEXT NOT NULL,
                    audience_scope TEXT NOT NULL CHECK(audience_scope IN ('personal_coaching', 'redacted_export')),
                    provider_id TEXT NOT NULL,
                    model_name TEXT NOT NULL,
                    draft_markdown TEXT NOT NULL,
                    created_at TEXT NOT NULL
                );

                CREATE INDEX IF NOT EXISTS idx_work_entries_occurred_date ON work_entries(occurred_date);
                CREATE INDEX IF NOT EXISTS idx_work_entries_primary_category ON work_entries(primary_category_id);
                CREATE INDEX IF NOT EXISTS idx_goal_evidence_links_goal ON goal_evidence_links(goal_id);
                CREATE INDEX IF NOT EXISTS idx_attachments_owner ON attachments(owner_type, owner_id);
                CREATE INDEX IF NOT EXISTS idx_challenges_occurred_date ON challenges(occurred_date);
                CREATE INDEX IF NOT EXISTS idx_feedback_received_date ON feedback_entries(received_date);
                CREATE INDEX IF NOT EXISTS idx_feedback_links_target ON feedback_links(target_type, target_id);
                """)

            let nowStr = PTTDateCodec.formatISO8601UTC(Date())
            try db.execute(
                "INSERT OR IGNORE INTO schema_migrations (version, applied_at) VALUES (?, ?);",
                [.integer(Int64(Self.currentSchemaVersion)), .text(nowStr)]
            )

            try db.execute(
                "INSERT OR IGNORE INTO active_timer_state (singleton_id, state, goal_ids_json, accumulated_active_seconds, detected_idle_seconds) VALUES (1, 'IDLE', '[]', 0, 0);"
            )

            let defaultCategories: [(String, String, String, Int)] = [
                ("cat_meetings", "Meetings", "meetings", 1),
                ("cat_project_specific", "Project-Specific", "project-specific", 2),
                ("cat_technical", "Technical", "technical", 3),
                ("cat_social_community", "Social/Community", "social-community", 4),
            ]
            for (cid, name, slug, order) in defaultCategories {
                try db.execute(
                    "INSERT OR IGNORE INTO categories (id, name, slug, is_default, is_archived, sort_order) VALUES (?, ?, ?, 1, 0, ?);",
                    [.text(cid), .text(name), .text(slug), .integer(Int64(order))]
                )
            }

            let defaultUnplanned: [(String, String, String)] = [
                ("unp_operational_ktlo", "Operational/KTLO", "operational-ktlo"),
                ("unp_mentoring_citizenship", "Mentoring/Citizenship", "mentoring-citizenship"),
                ("unp_adhoc_interruption", "Ad-Hoc Interruption", "ad-hoc-interruption"),
                ("unp_administrative_overhead", "Administrative Overhead", "administrative-overhead"),
            ]
            for (uid, name, slug) in defaultUnplanned {
                try db.execute(
                    "INSERT OR IGNORE INTO unplanned_subtypes (id, name, slug, is_default, is_archived) VALUES (?, ?, ?, 1, 0);",
                    [.text(uid), .text(name), .text(slug)]
                )
            }
        }
    }

    public static func slugify(_ name: String) -> String {
        let lower = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let allowed = lower.unicodeScalars.map { scalar -> Character in
            if CharacterSet.alphanumerics.contains(scalar) {
                return Character(scalar)
            }
            return "-"
        }
        let collapsed = String(allowed)
            .split(separator: "-", omittingEmptySubsequences: true)
            .joined(separator: "-")
        return collapsed.isEmpty ? "bucket-\(UUID().uuidString.prefix(8).lowercased())" : collapsed
    }

    public func listCategories(includeArchived: Bool = false) throws -> [CategoryRecord] {
        let sql = includeArchived
            ? "SELECT id, name, slug, is_default, is_archived, sort_order FROM categories ORDER BY sort_order ASC, name ASC;"
            : "SELECT id, name, slug, is_default, is_archived, sort_order FROM categories WHERE is_archived = 0 ORDER BY sort_order ASC, name ASC;"
        return try db.query(sql).map { row in
            CategoryRecord(
                id: row["id"]?.stringValue ?? "",
                name: row["name"]?.stringValue ?? "",
                slug: row["slug"]?.stringValue ?? "",
                is_default: row["is_default"]?.boolValue ?? false,
                is_archived: row["is_archived"]?.boolValue ?? false,
                sort_order: row["sort_order"]?.intValue ?? 0
            )
        }
    }

    public func listUnplannedSubtypes(includeArchived: Bool = false) throws -> [UnplannedSubtypeRecord] {
        let sql = includeArchived
            ? "SELECT id, name, slug, is_default, is_archived FROM unplanned_subtypes ORDER BY name ASC;"
            : "SELECT id, name, slug, is_default, is_archived FROM unplanned_subtypes WHERE is_archived = 0 ORDER BY name ASC;"
        return try db.query(sql).map { row in
            UnplannedSubtypeRecord(
                id: row["id"]?.stringValue ?? "",
                name: row["name"]?.stringValue ?? "",
                slug: row["slug"]?.stringValue ?? "",
                is_default: row["is_default"]?.boolValue ?? false,
                is_archived: row["is_archived"]?.boolValue ?? false
            )
        }
    }

    /// Runs an atomic DB + attachment transaction that cleans up any newly copied files if the transaction fails.
    public func runWithAttachmentStaging<T>(_ operation: (_ stageFile: (String, String, String, Date) throws -> AttachmentRecord) throws -> T) throws -> T {
        var newlyWrittenFiles: [URL] = []
        do {
            return try db.inTransaction {
                try operation { sourcePath, ownerType, ownerID, now in
                    let srcURL = URL(fileURLWithPath: sourcePath)
                    guard FileManager.default.fileExists(atPath: srcURL.path) else {
                        throw PTTError.notFound("Attachment source file not found at '\(sourcePath)'.")
                    }
                    let data: Data
                    do {
                        data = try Data(contentsOf: srcURL)
                    } catch {
                        throw PTTError.io("Failed reading attachment '\(sourcePath)': \(error.localizedDescription)")
                    }
                    let digest = SHA256.hash(data: data)
                    let hex = digest.map { String(format: "%02x", $0) }.joined()
                    let prefix16 = String(hex.prefix(16))
                    let originalName = srcURL.lastPathComponent
                    let sanitized = originalName.unicodeScalars.map { scalar -> Character in
                        if CharacterSet.alphanumerics.contains(scalar) || scalar == "." || scalar == "_" || scalar == "-" {
                            return Character(scalar)
                        }
                        return "_"
                    }
                    let destFilename = "\(prefix16)-\(String(sanitized))"
                    let relPath = "attachments/\(destFilename)"
                    let destURL = vaultURL.appendingPathComponent(relPath)

                    if !FileManager.default.fileExists(atPath: destURL.path) {
                        do {
                            try data.write(to: destURL, options: .atomic)
                            newlyWrittenFiles.append(destURL)
                        } catch {
                            throw PTTError.io("Failed writing managed attachment '\(destURL.path)': \(error.localizedDescription)")
                        }
                    }

                    let mime = Self.inferMIMEType(for: srcURL.pathExtension)
                    let attID = "att_\(UUID().uuidString.lowercased())"
                    let createdAt = PTTDateCodec.formatISO8601UTC(now)
                    try db.execute(
                        """
                        INSERT INTO attachments (id, owner_type, owner_id, original_filename, vault_rel_path, mime_type, byte_size, sha256_hex, created_at)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
                        """,
                        [
                            .text(attID),
                            .text(ownerType),
                            .text(ownerID),
                            .text(originalName),
                            .text(relPath),
                            .text(mime),
                            .integer(Int64(data.count)),
                            .text(hex),
                            .text(createdAt),
                        ]
                    )
                    return AttachmentRecord(
                        id: attID,
                        owner_type: ownerType,
                        owner_id: ownerID,
                        original_filename: originalName,
                        vault_rel_path: relPath,
                        mime_type: mime,
                        byte_size: data.count,
                        sha256_hex: hex,
                        created_at: createdAt
                    )
                }
            }
        } catch {
            for staged in newlyWrittenFiles {
                try? FileManager.default.removeItem(at: staged)
            }
            throw error
        }
    }

    public func listAttachments(ownerType: String, ownerID: String) throws -> [AttachmentRecord] {
        let rows = try db.query(
            "SELECT * FROM attachments WHERE owner_type = ? AND owner_id = ? ORDER BY created_at ASC;",
            [.text(ownerType), .text(ownerID)]
        )
        return rows.map(Self.mapAttachmentRow)
    }

    public func listAttachmentsByOwner(ownerType: String) throws -> [String: [AttachmentRecord]] {
        let rows = try db.query(
            "SELECT * FROM attachments WHERE owner_type = ? ORDER BY created_at ASC;",
            [.text(ownerType)]
        )
        var map: [String: [AttachmentRecord]] = [:]
        for row in rows {
            let rec = Self.mapAttachmentRow(row)
            map[rec.owner_id, default: []].append(rec)
        }
        return map
    }

    public static func mapAttachmentRow(_ row: [String: SQLValue]) -> AttachmentRecord {
        AttachmentRecord(
            id: row["id"]?.stringValue ?? "",
            owner_type: row["owner_type"]?.stringValue ?? "",
            owner_id: row["owner_id"]?.stringValue ?? "",
            original_filename: row["original_filename"]?.stringValue ?? "",
            vault_rel_path: row["vault_rel_path"]?.stringValue ?? "",
            mime_type: row["mime_type"]?.stringValue ?? "application/octet-stream",
            byte_size: row["byte_size"]?.intValue ?? 0,
            sha256_hex: row["sha256_hex"]?.stringValue ?? "",
            created_at: row["created_at"]?.stringValue ?? ""
        )
    }

    public static func inferMIMEType(for ext: String) -> String {
        switch ext.lowercased() {
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "gif": return "image/gif"
        case "pdf": return "application/pdf"
        case "md", "markdown": return "text/markdown"
        case "txt", "log": return "text/plain"
        case "json": return "application/json"
        case "csv": return "text/csv"
        default: return "application/octet-stream"
        }
    }

    // MARK: - Portable JSON Backup & Restore (SYR-PTT-CORE-DATA-001-AC04)

    public func exportBackup(to outputDir: URL, now: Date = Date()) throws -> VaultBackupResult {
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)
        let backupAttachDir = outputDir.appendingPathComponent("attachments")
        try FileManager.default.createDirectory(at: backupAttachDir, withIntermediateDirectories: true)

        let allAttachments = try db.query("SELECT * FROM attachments ORDER BY id ASC;").map(Self.mapAttachmentRow)
        var copiedCount = 0
        for att in allAttachments {
            let src = vaultURL.appendingPathComponent(att.vault_rel_path)
            let dst = outputDir.appendingPathComponent(att.vault_rel_path)
            if FileManager.default.fileExists(atPath: src.path) {
                try FileManager.default.createDirectory(at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
                if FileManager.default.fileExists(atPath: dst.path) {
                    try FileManager.default.removeItem(at: dst)
                }
                try FileManager.default.copyItem(at: src, to: dst)
                copiedCount += 1
            }
        }

        let settingsRows = try db.query("SELECT key, value_json FROM vault_settings;")
        var settingsMap: [String: String] = [:]
        for r in settingsRows {
            if let k = r["key"]?.stringValue, let v = r["value_json"]?.stringValue {
                settingsMap[k] = v
            }
        }

        let backup = PortableVaultBackupV1(
            schema_version: Self.backupFormatVersion,
            exported_at: PTTDateCodec.formatISO8601UTC(now),
            performance_cycles: try dumpStringRows("SELECT * FROM performance_cycles ORDER BY id ASC;"),
            categories: try listCategories(includeArchived: true),
            unplanned_subtypes: try listUnplannedSubtypes(includeArchived: true),
            goals: try dumpStringRows("SELECT * FROM goals ORDER BY id ASC;"),
            goal_revisions: try dumpStringRows("SELECT * FROM goal_revisions ORDER BY id ASC;"),
            goal_milestones: try dumpStringRows("SELECT * FROM goal_milestones ORDER BY id ASC;"),
            work_entries: try dumpStringRows("SELECT * FROM work_entries ORDER BY id ASC;"),
            goal_evidence_links: try dumpRequiredStringRows("SELECT work_entry_id, goal_id FROM goal_evidence_links ORDER BY work_entry_id, goal_id;"),
            challenges: try dumpStringRows("SELECT * FROM challenges ORDER BY id ASC;"),
            challenge_links: try dumpRequiredStringRows("SELECT challenge_id, goal_id FROM challenge_links ORDER BY challenge_id, goal_id;"),
            feedback_entries: try dumpStringRows("SELECT * FROM feedback_entries ORDER BY id ASC;"),
            feedback_links: try dumpRequiredStringRows("SELECT id, feedback_id, target_type, target_id FROM feedback_links ORDER BY id;"),
            attachments: allAttachments,
            reflection_checkins: try dumpStringRows("SELECT * FROM reflection_checkins ORDER BY id ASC;"),
            ai_draft_suggestions: try dumpStringRows("SELECT * FROM ai_draft_suggestions ORDER BY id ASC;"),
            vault_settings: settingsMap
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let jsonData = try encoder.encode(backup)
        let jsonURL = outputDir.appendingPathComponent("ptt-vault-backup-v1.json")
        try jsonData.write(to: jsonURL, options: .atomic)

        return VaultBackupResult(backup_json_path: jsonURL.path, attachments_copied: copiedCount)
    }

    public func restoreBackup(from inputDir: URL) throws -> VaultRestoreResult {
        let jsonURL = inputDir.appendingPathComponent("ptt-vault-backup-v1.json")
        guard FileManager.default.fileExists(atPath: jsonURL.path) else {
            throw PTTError.notFound("Backup manifest not found at '\(jsonURL.path)'.")
        }
        let data = try Data(contentsOf: jsonURL)
        let backup: PortableVaultBackupV1
        do {
            backup = try JSONDecoder().decode(PortableVaultBackupV1.self, from: data)
        } catch {
            throw PTTError.validation("Invalid backup JSON schema: \(error.localizedDescription)")
        }
        guard backup.schema_version == Self.backupFormatVersion else {
            throw PTTError.validation("Unsupported backup schema_version '\(backup.schema_version)'.")
        }

        // Verify SHA-256 integrity of every attachment before mutating database
        var verifiedAttachments = 0
        for att in backup.attachments {
            let src = inputDir.appendingPathComponent(att.vault_rel_path)
            guard FileManager.default.fileExists(atPath: src.path) else {
                throw PTTError.validation("Backup missing attachment file '\(att.vault_rel_path)'.")
            }
            let bytes = try Data(contentsOf: src)
            let hex = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
            guard hex == att.sha256_hex else {
                throw PTTError.validation("SHA-256 integrity mismatch on attachment '\(att.vault_rel_path)'.")
            }
        }

        try db.inTransaction {
            try db.executeScript("""
                DELETE FROM feedback_links;
                DELETE FROM feedback_entries;
                DELETE FROM challenge_links;
                DELETE FROM challenges;
                DELETE FROM goal_evidence_links;
                DELETE FROM work_entries;
                DELETE FROM goal_milestones;
                DELETE FROM goal_revisions;
                DELETE FROM goals;
                DELETE FROM reflection_checkins;
                DELETE FROM ai_draft_suggestions;
                DELETE FROM attachments;
                DELETE FROM performance_cycles;
                DELETE FROM categories;
                DELETE FROM unplanned_subtypes;
                DELETE FROM vault_settings;
                """)

            for cat in backup.categories {
                try db.execute(
                    "INSERT INTO categories (id, name, slug, is_default, is_archived, sort_order) VALUES (?, ?, ?, ?, ?, ?);",
                    [
                        .text(cat.id), .text(cat.name), .text(cat.slug),
                        .integer(cat.is_default ? 1 : 0), .integer(cat.is_archived ? 1 : 0), .integer(Int64(cat.sort_order)),
                    ]
                )
            }
            for sub in backup.unplanned_subtypes {
                try db.execute(
                    "INSERT INTO unplanned_subtypes (id, name, slug, is_default, is_archived) VALUES (?, ?, ?, ?, ?);",
                    [
                        .text(sub.id), .text(sub.name), .text(sub.slug),
                        .integer(sub.is_default ? 1 : 0), .integer(sub.is_archived ? 1 : 0),
                    ]
                )
            }
            for cyc in backup.performance_cycles {
                try db.execute(
                    "INSERT INTO performance_cycles (id, label, start_year, start_month, start_date, end_date, is_active) VALUES (?, ?, ?, ?, ?, ?, ?);",
                    [
                        sqlText(cyc["id"]), sqlText(cyc["label"]), sqlInt(cyc["start_year"]),
                        sqlInt(cyc["start_month"]), sqlText(cyc["start_date"]), sqlText(cyc["end_date"]), sqlInt(cyc["is_active"]),
                    ]
                )
            }
            for g in backup.goals {
                try db.execute(
                    "INSERT INTO goals (id, cycle_id, title, description, goal_kind, health_status, priority, origin_challenge_id, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);",
                    [
                        sqlText(g["id"]), sqlText(g["cycle_id"]), sqlText(g["title"]), sqlText(g["description"]),
                        sqlText(g["goal_kind"]), sqlText(g["health_status"]), sqlInt(g["priority"]),
                        sqlNullableText(g["origin_challenge_id"]), sqlText(g["created_at"]), sqlText(g["updated_at"]),
                    ]
                )
            }
            for rev in backup.goal_revisions {
                try db.execute(
                    "INSERT INTO goal_revisions (id, goal_id, revision_number, previous_snapshot_json, change_summary, changed_at) VALUES (?, ?, ?, ?, ?, ?);",
                    [
                        sqlText(rev["id"]), sqlText(rev["goal_id"]), sqlInt(rev["revision_number"]),
                        sqlText(rev["previous_snapshot_json"]), sqlText(rev["change_summary"]), sqlText(rev["changed_at"]),
                    ]
                )
            }
            for ms in backup.goal_milestones {
                try db.execute(
                    "INSERT INTO goal_milestones (id, goal_id, title, is_completed, completed_at) VALUES (?, ?, ?, ?, ?);",
                    [
                        sqlText(ms["id"]), sqlText(ms["goal_id"]), sqlText(ms["title"]),
                        sqlInt(ms["is_completed"]), sqlNullableText(ms["completed_at"]),
                    ]
                )
            }
            for w in backup.work_entries {
                try db.execute(
                    """
                    INSERT INTO work_entries (id, title, notes_md, capture_mode, primary_category_id, unplanned_subtype_id, duration_minutes, occurred_date, started_at, ended_at, external_urls_json, exclude_from_export, created_at, updated_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
                    """,
                    [
                        sqlText(w["id"]), sqlText(w["title"]), sqlText(w["notes_md"]), sqlText(w["capture_mode"]),
                        sqlText(w["primary_category_id"]), sqlNullableText(w["unplanned_subtype_id"]),
                        sqlInt(w["duration_minutes"]), sqlText(w["occurred_date"]),
                        sqlNullableText(w["started_at"]), sqlNullableText(w["ended_at"]),
                        sqlText(w["external_urls_json"]), sqlInt(w["exclude_from_export"]),
                        sqlText(w["created_at"]), sqlText(w["updated_at"]),
                    ]
                )
            }
            for link in backup.goal_evidence_links {
                try db.execute(
                    "INSERT INTO goal_evidence_links (work_entry_id, goal_id) VALUES (?, ?);",
                    [.text(link["work_entry_id"] ?? ""), .text(link["goal_id"] ?? "")]
                )
            }
            for c in backup.challenges {
                try db.execute(
                    """
                    INSERT INTO challenges (id, title, dimension, custom_tag, notes_md, blocked_minutes, severity, recurrence_key, occurred_date, work_entry_id, exclude_from_export, created_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
                    """,
                    [
                        sqlText(c["id"]), sqlText(c["title"]), sqlText(c["dimension"]),
                        sqlNullableText(c["custom_tag"]), sqlText(c["notes_md"]),
                        sqlNullableInt(c["blocked_minutes"]), sqlNullableText(c["severity"]),
                        sqlNullableText(c["recurrence_key"]), sqlText(c["occurred_date"]),
                        sqlNullableText(c["work_entry_id"]), sqlInt(c["exclude_from_export"]), sqlText(c["created_at"]),
                    ]
                )
            }
            for cl in backup.challenge_links {
                try db.execute(
                    "INSERT INTO challenge_links (challenge_id, goal_id) VALUES (?, ?);",
                    [.text(cl["challenge_id"] ?? ""), .text(cl["goal_id"] ?? "")]
                )
            }
            for fb in backup.feedback_entries {
                try db.execute(
                    "INSERT INTO feedback_entries (id, source_name, source_role, received_date, notes_md, external_urls_json, exclude_from_export, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?);",
                    [
                        sqlText(fb["id"]), sqlText(fb["source_name"]), sqlText(fb["source_role"]),
                        sqlText(fb["received_date"]), sqlText(fb["notes_md"]),
                        sqlText(fb["external_urls_json"]), sqlInt(fb["exclude_from_export"]), sqlText(fb["created_at"]),
                    ]
                )
            }
            for fl in backup.feedback_links {
                try db.execute(
                    "INSERT INTO feedback_links (id, feedback_id, target_type, target_id) VALUES (?, ?, ?, ?);",
                    [
                        .text(fl["id"] ?? ""), .text(fl["feedback_id"] ?? ""),
                        .text(fl["target_type"] ?? ""), .text(fl["target_id"] ?? ""),
                    ]
                )
            }
            for att in backup.attachments {
                try db.execute(
                    "INSERT INTO attachments (id, owner_type, owner_id, original_filename, vault_rel_path, mime_type, byte_size, sha256_hex, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);",
                    [
                        .text(att.id), .text(att.owner_type), .text(att.owner_id), .text(att.original_filename),
                        .text(att.vault_rel_path), .text(att.mime_type), .integer(Int64(att.byte_size)),
                        .text(att.sha256_hex), .text(att.created_at),
                    ]
                )
            }
            for rc in backup.reflection_checkins {
                try db.execute(
                    "INSERT INTO reflection_checkins (id, cycle_id, horizon, period_start, period_end, prompts_and_responses_json, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?);",
                    [
                        sqlText(rc["id"]), sqlText(rc["cycle_id"]), sqlText(rc["horizon"]),
                        sqlText(rc["period_start"]), sqlText(rc["period_end"]),
                        sqlText(rc["prompts_and_responses_json"]), sqlText(rc["updated_at"]),
                    ]
                )
            }
            for ai in backup.ai_draft_suggestions {
                try db.execute(
                    "INSERT INTO ai_draft_suggestions (id, horizon, period_start, period_end, audience_scope, provider_id, model_name, draft_markdown, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);",
                    [
                        sqlText(ai["id"]), sqlText(ai["horizon"]), sqlText(ai["period_start"]), sqlText(ai["period_end"]),
                        sqlText(ai["audience_scope"]), sqlText(ai["provider_id"]), sqlText(ai["model_name"]),
                        sqlText(ai["draft_markdown"]), sqlText(ai["created_at"]),
                    ]
                )
            }
            for (k, v) in backup.vault_settings {
                try db.execute(
                    "INSERT INTO vault_settings (key, value_json) VALUES (?, ?);",
                    [.text(k), .text(v)]
                )
            }
        }

        for att in backup.attachments {
            let src = inputDir.appendingPathComponent(att.vault_rel_path)
            let dst = vaultURL.appendingPathComponent(att.vault_rel_path)
            try FileManager.default.createDirectory(at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: dst.path) {
                try FileManager.default.removeItem(at: dst)
            }
            try FileManager.default.copyItem(at: src, to: dst)
            verifiedAttachments += 1
        }

        return VaultRestoreResult(
            restored_counts: [
                "performance_cycles": backup.performance_cycles.count,
                "goals": backup.goals.count,
                "work_entries": backup.work_entries.count,
                "challenges": backup.challenges.count,
                "feedback_entries": backup.feedback_entries.count,
            ],
            verified_attachments: verifiedAttachments
        )
    }

    // MARK: - RFC-4180 CSV Export (SYR-PTT-CORE-DATA-001-AC04)

    public func exportCSV(to outputDir: URL) throws -> VaultCSVExportResult {
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let tablesToColumns: [(String, String, [String])] = [
            (
                "work_entries",
                "SELECT id, title, capture_mode, primary_category_id, unplanned_subtype_id, duration_minutes, occurred_date, exclude_from_export, notes_md, created_at FROM work_entries ORDER BY occurred_date ASC, id ASC;",
                ["id", "title", "capture_mode", "primary_category_id", "unplanned_subtype_id", "duration_minutes", "occurred_date", "exclude_from_export", "notes_md", "created_at"]
            ),
            (
                "goals",
                "SELECT id, cycle_id, title, goal_kind, health_status, priority, origin_challenge_id, created_at, updated_at FROM goals ORDER BY priority ASC, id ASC;",
                ["id", "cycle_id", "title", "goal_kind", "health_status", "priority", "origin_challenge_id", "created_at", "updated_at"]
            ),
            (
                "challenges",
                "SELECT id, title, dimension, custom_tag, blocked_minutes, severity, recurrence_key, occurred_date, exclude_from_export, notes_md, created_at FROM challenges ORDER BY occurred_date ASC, id ASC;",
                ["id", "title", "dimension", "custom_tag", "blocked_minutes", "severity", "recurrence_key", "occurred_date", "exclude_from_export", "notes_md", "created_at"]
            ),
            (
                "feedback_entries",
                "SELECT id, source_name, source_role, received_date, exclude_from_export, notes_md, created_at FROM feedback_entries ORDER BY received_date ASC, id ASC;",
                ["id", "source_name", "source_role", "received_date", "exclude_from_export", "notes_md", "created_at"]
            ),
        ]

        var filesMap: [String: String] = [:]
        for (key, sql, cols) in tablesToColumns {
            let rows = try db.query(sql)
            var lines: [String] = [cols.joined(separator: ",")]
            for row in rows {
                let encodedCols = cols.map { col -> String in
                    let raw = Self.scalarToString(row[col] ?? .null) ?? ""
                    return Self.escapeRFC4180(raw)
                }
                lines.append(encodedCols.joined(separator: ","))
            }
            let csvContent = lines.joined(separator: "\r\n") + "\r\n"
            let fileURL = outputDir.appendingPathComponent("\(key).csv")
            try csvContent.data(using: .utf8)?.write(to: fileURL, options: .atomic)
            filesMap[key] = fileURL.path
        }

        return VaultCSVExportResult(files: filesMap)
    }

    private static func escapeRFC4180(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r") {
            let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return value
    }

    private func dumpStringRows(_ sql: String) throws -> [[String: String?]] {
        try db.query(sql).map { row in
            var dict: [String: String?] = [:]
            for (k, v) in row {
                dict[k] = Self.scalarToString(v)
            }
            return dict
        }
    }

    private func dumpRequiredStringRows(_ sql: String) throws -> [[String: String]] {
        try db.query(sql).map { row in
            var dict: [String: String] = [:]
            for (k, v) in row {
                dict[k] = Self.scalarToString(v) ?? ""
            }
            return dict
        }
    }

    private static func scalarToString(_ val: SQLValue) -> String? {
        switch val {
        case .null: return nil
        case let .integer(i): return String(i)
        case let .real(r): return String(r)
        case let .text(s): return s
        }
    }

    private func sqlText(_ val: String??) -> SQLValue {
        if let outer = val, let inner = outer {
            return .text(inner)
        }
        return .text("")
    }

    private func sqlNullableText(_ val: String??) -> SQLValue {
        if let outer = val, let inner = outer {
            return .text(inner)
        }
        return .null
    }

    private func sqlInt(_ val: String??) -> SQLValue {
        if let outer = val, let inner = outer, let parsed = Int64(inner) {
            return .integer(parsed)
        }
        return .integer(0)
    }

    private func sqlNullableInt(_ val: String??) -> SQLValue {
        if let outer = val, let inner = outer, let parsed = Int64(inner) {
            return .integer(parsed)
        }
        return .null
    }
}
