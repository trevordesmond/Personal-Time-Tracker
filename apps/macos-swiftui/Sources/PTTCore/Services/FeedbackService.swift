import Foundation

public final class FeedbackService: @unchecked Sendable {
    private static let allowedRoles: Set<String> = ["peer", "manager", "stakeholder", "self_other"]
    private static let allowedTargets: Set<String> = ["goal", "work_entry", "challenge"]

    private let storage: VaultStorage

    public init(storage: VaultStorage) {
        self.storage = storage
    }

    public func logFeedback(
        sourceName: String,
        sourceRole: String,
        receivedDate: String,
        notesMD: String,
        links: [FeedbackLinkSpec] = [],
        externalURLs: [String] = [],
        attachmentPaths: [String] = [],
        excludeFromExport: Bool = false,
        now: Date = Date()
    ) throws -> FeedbackEntryRecord {
        let fbID = "fdbk_\(UUID().uuidString.lowercased())"
        return try storage.runWithAttachmentStaging { stageFile in
            var stagedAttachments: [AttachmentRecord] = []
            for path in attachmentPaths {
                stagedAttachments.append(try stageFile(path, "feedback", fbID, now))
            }

            let trimmedSource = sourceName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedSource.isEmpty else {
                throw PTTError.validation("source_name must not be empty.")
            }
            guard Self.allowedRoles.contains(sourceRole) else {
                throw PTTError.validation("Invalid source_role '\(sourceRole)'.")
            }
            try PTTDateCodec.validateYMD(receivedDate, fieldName: "received_date")
            let trimmedNotes = notesMD.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedNotes.isEmpty else {
                throw PTTError.validation("Feedback notes_md must not be empty.")
            }

            // Validate every cross-entity target exists (SYR-PTT-FDBK-FUNC-001-AC02)
            for link in links {
                guard Self.allowedTargets.contains(link.target_type) else {
                    throw PTTError.validation("Invalid feedback link target_type '\(link.target_type)'.")
                }
                let table: String
                switch link.target_type {
                case "goal": table = "goals"
                case "work_entry": table = "work_entries"
                case "challenge": table = "challenges"
                default: throw PTTError.validation("Unsupported target_type '\(link.target_type)'.")
                }
                let checkRows = try storage.db.query("SELECT id FROM \(table) WHERE id = ?;", [.text(link.target_id)])
                if checkRows.isEmpty {
                    throw PTTError.notFound("Feedback link target \(link.target_type) '\(link.target_id)' does not exist.")
                }
            }

            let urlsJSON = String(data: try JSONEncoder().encode(externalURLs), encoding: .utf8) ?? "[]"
            let nowISO = PTTDateCodec.formatISO8601UTC(now)

            try storage.db.execute(
                """
                INSERT INTO feedback_entries (id, source_name, source_role, received_date, notes_md, external_urls_json, exclude_from_export, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?);
                """,
                [
                    .text(fbID),
                    .text(trimmedSource),
                    .text(sourceRole),
                    .text(receivedDate),
                    .text(notesMD),
                    .text(urlsJSON),
                    .integer(excludeFromExport ? 1 : 0),
                    .text(nowISO),
                ]
            )

            for link in links {
                let linkID = "flnk_\(UUID().uuidString.lowercased())"
                try storage.db.execute(
                    "INSERT INTO feedback_links (id, feedback_id, target_type, target_id) VALUES (?, ?, ?, ?);",
                    [.text(linkID), .text(fbID), .text(link.target_type), .text(link.target_id)]
                )
            }

            return FeedbackEntryRecord(
                id: fbID,
                source_name: trimmedSource,
                source_role: sourceRole,
                received_date: receivedDate,
                notes_md: notesMD,
                links: links,
                external_urls: externalURLs,
                attachments: stagedAttachments,
                exclude_from_export: excludeFromExport,
                created_at: nowISO
            )
        }
    }

    public func listFeedback(
        startDate: String? = nil,
        endDate: String? = nil,
        includePrivate: Bool = true
    ) throws -> [FeedbackEntryRecord] {
        var clauses: [String] = []
        var params: [SQLValue] = []
        if let startDate {
            clauses.append("received_date >= ?")
            params.append(.text(startDate))
        }
        if let endDate {
            clauses.append("received_date <= ?")
            params.append(.text(endDate))
        }
        if !includePrivate {
            clauses.append("exclude_from_export = 0")
        }
        let whereSQL = clauses.isEmpty ? "" : "WHERE " + clauses.joined(separator: " AND ")
        let rows = try storage.db.query(
            "SELECT * FROM feedback_entries \(whereSQL) ORDER BY received_date ASC, created_at ASC, id ASC;",
            params
        )
        guard !rows.isEmpty else { return [] }

        let linkRows = try storage.db.query("SELECT feedback_id, target_type, target_id FROM feedback_links ORDER BY id ASC;")
        var linksByFB: [String: [FeedbackLinkSpec]] = [:]
        for lr in linkRows {
            if let fid = lr["feedback_id"]?.stringValue,
               let tType = lr["target_type"]?.stringValue,
               let tID = lr["target_id"]?.stringValue {
                linksByFB[fid, default: []].append(FeedbackLinkSpec(target_type: tType, target_id: tID))
            }
        }
        let attByFB = try storage.listAttachmentsByOwner(ownerType: "feedback")

        return rows.map { row in
            let fid = row["id"]?.stringValue ?? ""
            let urlsStr = row["external_urls_json"]?.stringValue ?? "[]"
            let urls = (try? JSONDecoder().decode([String].self, from: Data(urlsStr.utf8))) ?? []
            return FeedbackEntryRecord(
                id: fid,
                source_name: row["source_name"]?.stringValue ?? "",
                source_role: row["source_role"]?.stringValue ?? "peer",
                received_date: row["received_date"]?.stringValue ?? "",
                notes_md: row["notes_md"]?.stringValue ?? "",
                links: linksByFB[fid] ?? [],
                external_urls: urls,
                attachments: attByFB[fid] ?? [],
                exclude_from_export: row["exclude_from_export"]?.boolValue ?? false,
                created_at: row["created_at"]?.stringValue ?? ""
            )
        }
    }
}
