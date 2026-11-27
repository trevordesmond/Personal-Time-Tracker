import CoreGraphics
import CoreText
import Foundation

public struct ReportExportResult: Codable, Sendable {
    public let output_path: String
    public let format: String
    public let byte_size: Int
    public let included_entry_count: Int
    public let redacted_entry_count: Int
}

public final class ReportAndExportService: @unchecked Sendable {
    public static let defaultReflectionPrompts: [String] = [
        "Where did my time match or drift from my top goals this period?",
        "Which unplanned commitments or challenges absorbed capacity, and what should change?",
        "What concrete accomplishment or learning should I carry forward?",
    ]

    private static let allowedHorizons: Set<String> = ["weekly", "monthly", "quarterly", "year_end"]
    private static let allowedViewModes: Set<String> = ["full_vault", "redacted_export"]
    private static let allowedFormats: Set<String> = ["markdown", "html", "pdf", "json"]

    private let storage: VaultStorage
    private let goalService: GoalService
    private let challengeService: ChallengeService
    private let feedbackService: FeedbackService

    public init(
        storage: VaultStorage,
        goalService: GoalService,
        challengeService: ChallengeService,
        feedbackService: FeedbackService
    ) {
        self.storage = storage
        self.goalService = goalService
        self.challengeService = challengeService
        self.feedbackService = feedbackService
    }

    // MARK: - Reflection Check-Ins

    public func saveReflection(
        cycleID: String,
        horizon: String,
        periodStart: String,
        periodEnd: String,
        promptsAndResponses: [PromptAndResponse],
        now: Date = Date()
    ) throws -> ReflectionCheckInRecord {
        _ = try goalService.getCycle(id: cycleID)
        guard Self.allowedHorizons.contains(horizon) else {
            throw PTTError.validation("Invalid reflection horizon '\(horizon)'.")
        }
        try PTTDateCodec.validateYMD(periodStart, fieldName: "period_start")
        try PTTDateCodec.validateYMD(periodEnd, fieldName: "period_end")

        let recID = "refl_\(UUID().uuidString.lowercased())"
        let jsonStr = String(data: try JSONEncoder().encode(promptsAndResponses), encoding: .utf8) ?? "[]"
        let nowISO = PTTDateCodec.formatISO8601UTC(now)

        try storage.db.execute(
            """
            INSERT INTO reflection_checkins (id, cycle_id, horizon, period_start, period_end, prompts_and_responses_json, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(cycle_id, horizon, period_start, period_end) DO UPDATE SET
                prompts_and_responses_json = excluded.prompts_and_responses_json,
                updated_at = excluded.updated_at;
            """,
            [
                .text(recID),
                .text(cycleID),
                .text(horizon),
                .text(periodStart),
                .text(periodEnd),
                .text(jsonStr),
                .text(nowISO),
            ]
        )

        guard let saved = try getReflection(cycleID: cycleID, horizon: horizon, periodStart: periodStart, periodEnd: periodEnd) else {
            throw PTTError.io("Failed retrieving saved reflection check-in.")
        }
        return saved
    }

    public func getReflection(
        cycleID: String,
        horizon: String,
        periodStart: String,
        periodEnd: String
    ) throws -> ReflectionCheckInRecord? {
        let rows = try storage.db.query(
            """
            SELECT * FROM reflection_checkins
            WHERE cycle_id = ? AND horizon = ? AND period_start = ? AND period_end = ?;
            """,
            [.text(cycleID), .text(horizon), .text(periodStart), .text(periodEnd)]
        )
        guard let row = rows.first else { return nil }
        let jsonStr = row["prompts_and_responses_json"]?.stringValue ?? "[]"
        let pairs = (try? JSONDecoder().decode([PromptAndResponse].self, from: Data(jsonStr.utf8))) ?? []
        return ReflectionCheckInRecord(
            id: row["id"]?.stringValue ?? "",
            cycle_id: cycleID,
            horizon: horizon,
            period_start: periodStart,
            period_end: periodEnd,
            prompts_and_responses: pairs,
            updated_at: row["updated_at"]?.stringValue ?? ""
        )
    }

    // MARK: - Multi-Horizon Summary & Redaction Reconciliation

    public func generateSummary(
        cycleID: String,
        horizon: String,
        periodStart: String? = nil,
        periodEnd: String? = nil,
        quarter: Int? = nil,
        viewMode: String = "full_vault",
        includeUnlistedReconciliationLine: Bool = true,
        comparePeriodStart: String? = nil,
        comparePeriodEnd: String? = nil
    ) throws -> (summary: ReportSummaryRecord, elapsedMs: Double) {
        let startTick = DispatchTime.now().uptimeNanoseconds

        let cycle = try goalService.getCycle(id: cycleID)
        guard Self.allowedHorizons.contains(horizon) else {
            throw PTTError.validation("Invalid report horizon '\(horizon)'.")
        }
        guard Self.allowedViewModes.contains(viewMode) else {
            throw PTTError.validation("Invalid view_mode '\(viewMode)'.")
        }

        let (resolvedStart, resolvedEnd) = try resolveWindow(
            cycle: cycle,
            horizon: horizon,
            periodStart: periodStart,
            periodEnd: periodEnd,
            quarter: quarter
        )

        let includePrivate = (viewMode == "full_vault")
        let categories = try storage.listCategories(includeArchived: true)
        let subtypes = try storage.listUnplannedSubtypes(includeArchived: true)
        let subtypeNames = Dictionary(uniqueKeysWithValues: subtypes.map { ($0.id, $0.name) })

        // Fast window-scoped query for work entries + links
        let entryRows = try storage.db.query(
            """
            SELECT * FROM work_entries
            WHERE occurred_date >= ? AND occurred_date <= ?
            ORDER BY occurred_date ASC, id ASC;
            """,
            [.text(resolvedStart), .text(resolvedEnd)]
        )

        let linkRows = try storage.db.query(
            """
            SELECT gel.work_entry_id, gel.goal_id
            FROM goal_evidence_links gel
            JOIN work_entries w ON w.id = gel.work_entry_id
            WHERE w.occurred_date >= ? AND w.occurred_date <= ?;
            """,
            [.text(resolvedStart), .text(resolvedEnd)]
        )
        var goalsByWork: [String: [String]] = [:]
        for lr in linkRows {
            if let wid = lr["work_entry_id"]?.stringValue, let gid = lr["goal_id"]?.stringValue {
                goalsByWork[wid, default: []].append(gid)
            }
        }

        let attRows = try storage.db.query(
            """
            SELECT a.*
            FROM attachments a
            JOIN work_entries w ON a.owner_type = 'work_entry' AND a.owner_id = w.id
            WHERE w.occurred_date >= ? AND w.occurred_date <= ?;
            """,
            [.text(resolvedStart), .text(resolvedEnd)]
        )
        var attByWork: [String: [AttachmentRecord]] = [:]
        for ar in attRows {
            let rec = VaultStorage.mapAttachmentRow(ar)
            attByWork[rec.owner_id, default: []].append(rec)
        }

        var totalLoggedMinutes = 0
        var goalAlignedMinutes = 0
        var unplannedMinutes = 0
        var privateMinutes = 0
        var includedCount = 0
        var redactedCount = 0

        var minutesByCategory: [String: Int] = [:]
        var minutesByUnplanned: [String?: Int] = [:]
        var goalEntryStats: [String: (count: Int, mins: Int, sharedCount: Int)] = [:]
        var visibleEntries: [WorkEntryRecord] = []
        visibleEntries.reserveCapacity(entryRows.count)

        for row in entryRows {
            let wid = row["id"]?.stringValue ?? ""
            let mins = row["duration_minutes"]?.intValue ?? 0
            let catID = row["primary_category_id"]?.stringValue ?? ""
            let unpID = row["unplanned_subtype_id"]?.stringValue
            let isPrivate = row["exclude_from_export"]?.boolValue ?? false
            let gIDs = goalsByWork[wid] ?? []

            totalLoggedMinutes += mins
            minutesByCategory[catID, default: 0] += mins

            if gIDs.isEmpty {
                unplannedMinutes += mins
                minutesByUnplanned[unpID, default: 0] += mins
            } else {
                goalAlignedMinutes += mins
                let isShared = gIDs.count > 1
                for gid in gIDs {
                    var st = goalEntryStats[gid] ?? (0, 0, 0)
                    st.count += 1
                    st.mins += mins
                    if isShared { st.sharedCount += 1 }
                    goalEntryStats[gid] = st
                }
            }

            if isPrivate {
                redactedCount += 1
                privateMinutes += mins
            } else {
                includedCount += 1
            }

            if includePrivate || !isPrivate {
                let urlsStr = row["external_urls_json"]?.stringValue ?? "[]"
                let urls = (try? JSONDecoder().decode([String].self, from: Data(urlsStr.utf8))) ?? []
                visibleEntries.append(
                    WorkEntryRecord(
                        id: wid,
                        title: row["title"]?.stringValue ?? "",
                        notes_md: row["notes_md"]?.stringValue ?? "",
                        capture_mode: row["capture_mode"]?.stringValue ?? "quick_log",
                        primary_category_id: catID,
                        unplanned_subtype_id: unpID,
                        duration_minutes: mins,
                        occurred_date: row["occurred_date"]?.stringValue ?? "",
                        started_at: row["started_at"]?.stringValue,
                        ended_at: row["ended_at"]?.stringValue,
                        external_urls: urls,
                        goal_ids: gIDs,
                        attachments: attByWork[wid] ?? [],
                        exclude_from_export: isPrivate,
                        created_at: row["created_at"]?.stringValue ?? "",
                        updated_at: row["updated_at"]?.stringValue ?? ""
                    )
                )
            }
        }

        let categoryTotals: [CategoryTotalItem] = categories
            .filter { !$0.is_archived || (minutesByCategory[$0.id] ?? 0) > 0 }
            .map { cat in
                let mins = minutesByCategory[cat.id] ?? 0
                let share = totalLoggedMinutes > 0
                    ? ((Double(mins) * 100.0 / Double(totalLoggedMinutes)) * 100.0).rounded() / 100.0
                    : 0.0
                return CategoryTotalItem(
                    category_id: cat.id,
                    category_name: cat.name,
                    minutes: mins,
                    share_pct: share
                )
            }

        let unplannedBreakdown: [UnplannedBreakdownItem] = minutesByUnplanned.keys
            .sorted { ($0 ?? "") < ($1 ?? "") }
            .map { key in
                let name = key.flatMap { subtypeNames[$0] } ?? "Unclassified Unplanned"
                return UnplannedBreakdownItem(
                    subtype_id: key,
                    subtype_name: name,
                    minutes: minutesByUnplanned[key] ?? 0
                )
            }

        let (challenges, recurrenceGroups) = try challengeService.listChallenges(
            startDate: resolvedStart,
            endDate: resolvedEnd,
            includePrivate: includePrivate
        )
        let allBlockedRows = try storage.db.query(
            "SELECT COALESCE(SUM(blocked_minutes), 0) AS total_blocked FROM challenges WHERE occurred_date >= ? AND occurred_date <= ?;",
            [.text(resolvedStart), .text(resolvedEnd)]
        )
        let totalBlockedMinutes = allBlockedRows.first?["total_blocked"]?.intValue ?? 0

        let feedbackEntries = try feedbackService.listFeedback(
            startDate: resolvedStart,
            endDate: resolvedEnd,
            includePrivate: includePrivate
        )

        var feedbackCountByGoal: [String: Int] = [:]
        for fb in feedbackEntries {
            for link in fb.links where link.target_type == "goal" {
                feedbackCountByGoal[link.target_id, default: 0] += 1
            }
        }
        var challengeCountByGoal: [String: Int] = [:]
        for ch in challenges {
            for gid in ch.goal_ids {
                challengeCountByGoal[gid, default: 0] += 1
            }
        }

        let cycleGoals = try goalService.listGoals(cycleID: cycleID)
        let goalRollups: [GoalAlignmentRollup] = cycleGoals.map { goal in
            let stats = goalEntryStats[goal.id] ?? (0, 0, 0)
            let completedMS = goal.milestones.filter(\.is_completed).count
            return GoalAlignmentRollup(
                goal_id: goal.id,
                title: goal.title,
                goal_kind: goal.goal_kind,
                health_status: goal.health_status,
                linked_entry_count: stats.count,
                supporting_evidence_minutes: stats.mins,
                shared_multi_goal_entry_count: stats.sharedCount,
                completed_milestones: completedMS,
                total_milestones: goal.milestones.count,
                revision_count: goal.revisions.count,
                linked_feedback_count: feedbackCountByGoal[goal.id] ?? 0,
                linked_challenge_count: challengeCountByGoal[goal.id] ?? 0
            )
        }

        let hoursVal = (Double(privateMinutes) / 60.0 * 100.0).rounded() / 100.0
        let hoursLabel = Self.formatHoursCompact(minutes: privateMinutes)
        let unlistedInfo: UnlistedReconciliationInfo? = (!includePrivate)
            ? UnlistedReconciliationInfo(
                included: includeUnlistedReconciliationLine && privateMinutes > 0,
                minutes: privateMinutes,
                hours: hoursVal,
                redacted_entry_count: redactedCount,
                label: "Private / Unlisted Work (\(hoursLabel)h)"
            )
            : nil

        let reflection = try getReflection(
            cycleID: cycleID,
            horizon: horizon,
            periodStart: resolvedStart,
            periodEnd: resolvedEnd
        )

        var comparisonDeltas: PeriodComparisonDeltas?
        if let compStart = comparePeriodStart, let compEnd = comparePeriodEnd {
            try PTTDateCodec.validateYMD(compStart, fieldName: "compare_period_start")
            try PTTDateCodec.validateYMD(compEnd, fieldName: "compare_period_end")
            comparisonDeltas = try computeComparisonDeltas(
                currentTotal: totalLoggedMinutes,
                currentUnplanned: unplannedMinutes,
                currentBlocked: totalBlockedMinutes,
                currentCategories: categoryTotals,
                compareStart: compStart,
                compareEnd: compEnd
            )
        }

        let summary = ReportSummaryRecord(
            cycle_id: cycleID,
            horizon: horizon,
            view_mode: viewMode,
            period_start: resolvedStart,
            period_end: resolvedEnd,
            total_logged_minutes: totalLoggedMinutes,
            goal_aligned_minutes: goalAlignedMinutes,
            unplanned_minutes: unplannedMinutes,
            total_blocked_minutes: totalBlockedMinutes,
            included_entry_count: includedCount,
            redacted_entry_count: redactedCount,
            category_totals: categoryTotals,
            unplanned_breakdown: unplannedBreakdown,
            goal_rollups: goalRollups,
            visible_entries: visibleEntries,
            unlisted_reconciliation: unlistedInfo,
            challenges: challenges,
            recurrence_groups: recurrenceGroups,
            feedback_entries: feedbackEntries,
            reflection_checkin: reflection,
            comparison_deltas: comparisonDeltas
        )

        let elapsedMs = Double(DispatchTime.now().uptimeNanoseconds - startTick) / 1_000_000.0
        return (summary, elapsedMs)
    }

    // MARK: - Multi-Format Export Rendering (Markdown, HTML, PDF, JSON)

    public func exportReport(
        cycleID: String,
        horizon: String,
        periodStart: String? = nil,
        periodEnd: String? = nil,
        quarter: Int? = nil,
        viewMode: String = "redacted_export",
        includeUnlistedReconciliationLine: Bool = true,
        comparePeriodStart: String? = nil,
        comparePeriodEnd: String? = nil,
        format: String,
        outputPath: String
    ) throws -> ReportExportResult {
        guard Self.allowedFormats.contains(format) else {
            throw PTTError.validation("Unsupported export format '\(format)'. Expected markdown, html, pdf, or json.")
        }
        let (summary, _) = try generateSummary(
            cycleID: cycleID,
            horizon: horizon,
            periodStart: periodStart,
            periodEnd: periodEnd,
            quarter: quarter,
            viewMode: viewMode,
            includeUnlistedReconciliationLine: includeUnlistedReconciliationLine,
            comparePeriodStart: comparePeriodStart,
            comparePeriodEnd: comparePeriodEnd
        )

        let outURL = URL(fileURLWithPath: outputPath)
        try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        switch format {
        case "markdown":
            let md = renderMarkdown(summary)
            try Data(md.utf8).write(to: outURL, options: .atomic)
        case "html":
            let html = renderHTML(summary)
            try Data(html.utf8).write(to: outURL, options: .atomic)
        case "json":
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(summary)
            try data.write(to: outURL, options: .atomic)
        case "pdf":
            let md = renderMarkdown(summary)
            try renderPDF(text: md, to: outURL)
        default:
            throw PTTError.validation("Unsupported format '\(format)'.")
        }

        let attrs = try FileManager.default.attributesOfItem(atPath: outURL.path)
        let byteSize = (attrs[.size] as? NSNumber)?.intValue ?? 0

        return ReportExportResult(
            output_path: outURL.path,
            format: format,
            byte_size: byteSize,
            included_entry_count: summary.included_entry_count,
            redacted_entry_count: summary.redacted_entry_count
        )
    }

    public func renderMarkdown(_ s: ReportSummaryRecord) -> String {
        var lines: [String] = []
        lines.append("# Personal Time Tracker — \(s.horizon.uppercased()) Summary (\(s.period_start) to \(s.period_end))")
        lines.append("")
        lines.append("- **View Mode:** `\(s.view_mode)`")
        lines.append("- **Total Logged Effort:** \(Self.formatHoursCompact(minutes: s.total_logged_minutes))h (\(s.total_logged_minutes)m)")
        lines.append("- **Goal-Aligned vs. Unplanned:** \(s.goal_aligned_minutes)m aligned / \(s.unplanned_minutes)m unplanned")
        lines.append("- **Entries:** \(s.included_entry_count) included, \(s.redacted_entry_count) private/redacted")
        lines.append("")

        lines.append("## Primary Category Breakdown")
        lines.append("| Category | Minutes | Share (%) |")
        lines.append("|---|---:|---:|")
        for c in s.category_totals {
            lines.append("| \(c.category_name) | \(c.minutes) | \(String(format: "%.1f", c.share_pct))% |")
        }
        lines.append("")

        lines.append("## Goal Alignment Rollup")
        for g in s.goal_rollups {
            lines.append("- **\(g.title)** (`\(g.goal_kind)`, status: `\(g.health_status)`): \(g.linked_entry_count) items (\(g.supporting_evidence_minutes)m supporting, milestones \(g.completed_milestones)/\(g.total_milestones), revisions: \(g.revision_count))")
        }
        lines.append("")

        lines.append("## Work Evidence Items")
        for w in s.visible_entries {
            lines.append("- [\(w.occurred_date)] **\(w.title)** — \(w.duration_minutes)m")
            if !w.notes_md.isEmpty {
                lines.append("  - \(w.notes_md)")
            }
        }
        if let rec = s.unlisted_reconciliation, rec.included {
            lines.append("- *\(rec.label)* (\(rec.minutes)m across \(rec.redacted_entry_count) redacted private item(s))")
        }
        lines.append("")

        if !s.challenges.isEmpty {
            lines.append("## Challenges & Headwinds")
            for ch in s.challenges {
                let blockedSuffix = ch.blocked_minutes.map { " (blocked \($0)m)" } ?? ""
                lines.append("- [\(ch.occurred_date)] `\(ch.dimension)` **\(ch.title)**\(blockedSuffix)")
            }
            lines.append("")
        }

        if !s.feedback_entries.isEmpty {
            lines.append("## Peer & Management Feedback")
            for fb in s.feedback_entries {
                lines.append("- [\(fb.received_date)] **\(fb.source_name)** (`\(fb.source_role)`): \(fb.notes_md)")
            }
            lines.append("")
        }

        if let refl = s.reflection_checkin {
            lines.append("## Reflection Check-In")
            for pr in refl.prompts_and_responses {
                lines.append("- **\(pr.prompt)**")
                lines.append("  \(pr.response)")
            }
            lines.append("")
        }

        return lines.joined(separator: "\n") + "\n"
    }

    public func renderHTML(_ s: ReportSummaryRecord) -> String {
        func esc(_ raw: String) -> String {
            raw
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\"", with: "&quot;")
        }

        var html: [String] = [
            "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\">",
            "<title>PTT Summary \(esc(s.period_start))..\(esc(s.period_end))</title>",
            "<style>:root{color-scheme:light dark;font-family:-apple-system,BlinkMacSystemFont,sans-serif;}body{max-width:860px;margin:2rem auto;padding:0 1rem;line-height:1.5;}table{border-collapse:collapse;width:100%;}th,td{border:1px solid #8884;padding:0.45rem 0.65rem;text-align:left;}</style>",
            "</head><body>",
            "<h1>Personal Time Tracker — \(esc(s.horizon.uppercased())) (\(esc(s.period_start)) to \(esc(s.period_end)))</h1>",
            "<p>Total Logged: <strong>\(s.total_logged_minutes)m</strong> | Goal-Aligned: \(s.goal_aligned_minutes)m | Unplanned: \(s.unplanned_minutes)m</p>",
            "<h2>Primary Categories</h2><table><thead><tr><th>Category</th><th>Minutes</th><th>Share</th></tr></thead><tbody>",
        ]
        for c in s.category_totals {
            html.append("<tr><td>\(esc(c.category_name))</td><td>\(c.minutes)</td><td>\(String(format: "%.1f", c.share_pct))%</td></tr>")
        }
        html.append("</tbody></table><h2>Work Evidence</h2><ul>")
        for w in s.visible_entries {
            html.append("<li><strong>[\(esc(w.occurred_date))] \(esc(w.title))</strong> (\(w.duration_minutes)m) \(esc(w.notes_md))</li>")
        }
        if let rec = s.unlisted_reconciliation, rec.included {
            html.append("<li><em>\(esc(rec.label))</em></li>")
        }
        html.append("</ul>")
        if !s.feedback_entries.isEmpty {
            html.append("<h2>Feedback</h2><ul>")
            for fb in s.feedback_entries {
                html.append("<li><strong>\(esc(fb.source_name))</strong> (\(esc(fb.source_role))): \(esc(fb.notes_md))</li>")
            }
            html.append("</ul>")
        }
        html.append("</body></html>\n")
        return html.joined(separator: "\n")
    }

    private func renderPDF(text: String, to url: URL) throws {
        var mediaBox = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let ctx = CGContext(url as CFURL, mediaBox: &mediaBox, nil) else {
            throw PTTError.io("Unable to initialize CoreGraphics PDF context at '\(url.path)'.")
        }

        let font = CTFontCreateWithName("Helvetica" as CFString, 10.5, nil)
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
        ]
        let attrString = NSAttributedString(string: text, attributes: attrs)
        let framesetter = CTFramesetterCreateWithAttributedString(attrString as CFAttributedString)

        var currentIndex = 0
        let totalLength = attrString.length
        let insetRect = mediaBox.insetBy(dx: 42, dy: 42)

        repeat {
            ctx.beginPDFPage(nil)
            ctx.textMatrix = .identity
            let path = CGPath(rect: insetRect, transform: nil)
            let frame = CTFramesetterCreateFrame(
                framesetter,
                CFRange(location: currentIndex, length: 0),
                path,
                nil
            )
            CTFrameDraw(frame, ctx)
            let visibleRange = CTFrameGetVisibleStringRange(frame)
            ctx.endPDFPage()
            if visibleRange.length == 0 {
                break
            }
            currentIndex += visibleRange.length
        } while currentIndex < totalLength

        ctx.closePDF()
    }

    private func resolveWindow(
        cycle: PerformanceCycleRecord,
        horizon: String,
        periodStart: String?,
        periodEnd: String?,
        quarter: Int?
    ) throws -> (String, String) {
        if let ps = periodStart, let pe = periodEnd {
            try PTTDateCodec.validateYMD(ps, fieldName: "period_start")
            try PTTDateCodec.validateYMD(pe, fieldName: "period_end")
            return (ps, pe)
        }
        if horizon == "year_end" {
            return (cycle.start_date, cycle.end_date)
        }
        if horizon == "quarterly", let q = quarter {
            guard (1...4).contains(q) else {
                throw PTTError.validation("quarter must be between 1 and 4.")
            }
            let qw = cycle.quarters[q - 1]
            return (qw.start_date, qw.end_date)
        }
        throw PTTError.validation("period_start and period_end (or quarter for quarterly, or year_end) must be provided.")
    }

    private func computeComparisonDeltas(
        currentTotal: Int,
        currentUnplanned: Int,
        currentBlocked: Int,
        currentCategories: [CategoryTotalItem],
        compareStart: String,
        compareEnd: String
    ) throws -> PeriodComparisonDeltas {
        let baseRows = try storage.db.query(
            """
            SELECT w.id, w.primary_category_id, w.duration_minutes,
                   EXISTS(SELECT 1 FROM goal_evidence_links g WHERE g.work_entry_id = w.id) AS has_goal
            FROM work_entries w
            WHERE w.occurred_date >= ? AND w.occurred_date <= ?;
            """,
            [.text(compareStart), .text(compareEnd)]
        )

        var baseTotal = 0
        var baseUnplanned = 0
        var baseCatMinutes: [String: Int] = [:]
        for r in baseRows {
            let mins = r["duration_minutes"]?.intValue ?? 0
            let cid = r["primary_category_id"]?.stringValue ?? ""
            baseTotal += mins
            baseCatMinutes[cid, default: 0] += mins
            if !(r["has_goal"]?.boolValue ?? false) {
                baseUnplanned += mins
            }
        }

        let blockedRows = try storage.db.query(
            "SELECT COALESCE(SUM(blocked_minutes), 0) AS b FROM challenges WHERE occurred_date >= ? AND occurred_date <= ?;",
            [.text(compareStart), .text(compareEnd)]
        )
        let baseBlocked = blockedRows.first?["b"]?.intValue ?? 0

        let curUnplannedPct = currentTotal > 0 ? (Double(currentUnplanned) * 100.0 / Double(currentTotal)) : 0.0
        let baseUnplannedPct = baseTotal > 0 ? (Double(baseUnplanned) * 100.0 / Double(baseTotal)) : 0.0
        let unplannedPctDelta = ((curUnplannedPct - baseUnplannedPct) * 100.0).rounded() / 100.0

        let catDeltas = currentCategories.map { cur in
            let bMins = baseCatMinutes[cur.category_id] ?? 0
            let bShare = baseTotal > 0 ? (Double(bMins) * 100.0 / Double(baseTotal)) : 0.0
            let shareDelta = ((cur.share_pct - bShare) * 100.0).rounded() / 100.0
            return CategoryDeltaItem(
                category_id: cur.category_id,
                category_name: cur.category_name,
                current_minutes: cur.minutes,
                baseline_minutes: bMins,
                delta_minutes: cur.minutes - bMins,
                delta_share_pct_points: shareDelta
            )
        }

        return PeriodComparisonDeltas(
            compare_period_start: compareStart,
            compare_period_end: compareEnd,
            baseline_total_minutes: baseTotal,
            delta_total_minutes: currentTotal - baseTotal,
            delta_unplanned_share_pct_points: unplannedPctDelta,
            delta_blocked_minutes: currentBlocked - baseBlocked,
            category_deltas: catDeltas
        )
    }

    public static func formatHoursCompact(minutes: Int) -> String {
        if minutes % 60 == 0 {
            return "\(minutes / 60)"
        }
        let tenth = (Double(minutes) / 60.0 * 10.0).rounded() / 10.0
        if tenth.truncatingRemainder(dividingBy: 1.0) == 0 {
            return "\(Int(tenth))"
        }
        return String(format: "%.1f", tenth)
    }
}
