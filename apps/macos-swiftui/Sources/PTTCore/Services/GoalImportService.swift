import Foundation

public final class GoalImportService: @unchecked Sendable {
    private let storage: VaultStorage
    private let goalService: GoalService

    public init(storage: VaultStorage, goalService: GoalService) {
        self.storage = storage
        self.goalService = goalService
    }

    // MARK: - Phase 1: Non-Mutating Preview & Staging

    public func previewImport(
        fileURL: URL,
        cycleID: String? = nil
    ) throws -> GoalImportPreviewResult {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw PTTError.notFound("Goal import file not found at '\(fileURL.path)'.")
        }

        let ext = fileURL.pathExtension.lowercased()
        let existingCycles = (try? goalService.listCycles()) ?? []

        let rawCandidates: [GoalImportCandidate]
        var detectedCycle: SuggestedCycleInfo?
        let sourceFormat: String

        switch ext {
        case "xlsx":
            sourceFormat = "xlsx"
            let parsed = try parseXLSX(fileURL: fileURL, existingCycles: existingCycles)
            rawCandidates = parsed.candidates
            detectedCycle = parsed.suggestedCycle
        case "md", "markdown":
            sourceFormat = "md"
            let content = try readUTF8Text(from: fileURL)
            let parsed = parseMarkdownSMART(
                content: content,
                fileName: fileURL.lastPathComponent,
                existingCycles: existingCycles
            )
            rawCandidates = parsed.candidates
            detectedCycle = parsed.suggestedCycle
        case "csv":
            sourceFormat = "csv"
            let content = try readUTF8Text(from: fileURL)
            let rows = Self.parseCSVRows(content)
            rawCandidates = Self.parseTabularMatrix(rows: rows, defaultPillar: "")
            detectedCycle = Self.detectCycleFromText(fileURL.lastPathComponent, existingCycles: existingCycles)
        case "json":
            sourceFormat = "json"
            let data = try Data(contentsOf: fileURL)
            let parsed = try Self.parseJSONGoals(data: data, fileName: fileURL.lastPathComponent, existingCycles: existingCycles)
            rawCandidates = parsed.candidates
            detectedCycle = parsed.suggestedCycle
        default:
            throw PTTError.validation(
                "Unsupported goal import file extension '.\(ext)'. Supported formats: .xlsx, .md, .csv, .json."
            )
        }

        // Resolve target cycle window for deterministic Q1..Q4 milestone target_date preview & duplicate detection
        var targetCycle: PerformanceCycleRecord?
        if let cycleID, !cycleID.isEmpty {
            targetCycle = try goalService.getCycle(id: cycleID)
        } else if let matchedID = detectedCycle?.matched_existing_cycle_id {
            targetCycle = try? goalService.getCycle(id: matchedID)
        }

        let quarterEnds: [Int: String]
        if let targetCycle {
            quarterEnds = Dictionary(uniqueKeysWithValues: targetCycle.quarters.map { ($0.quarter, $0.end_date) })
        } else if let sug = detectedCycle,
                  let win = try? FiscalCalendar.computeCycleWindow(startYear: sug.start_year, startMonth: sug.start_month) {
            quarterEnds = Dictionary(uniqueKeysWithValues: win.quarters.map { ($0.quarter, $0.end_date) })
        } else if let active = existingCycles.first(where: \.is_active) ?? existingCycles.first {
            quarterEnds = Dictionary(uniqueKeysWithValues: active.quarters.map { ($0.quarter, $0.end_date) })
        } else {
            quarterEnds = [:]
        }

        let existingGoals: [GoalRecord]
        if let targetCycle {
            existingGoals = try goalService.listGoals(cycleID: targetCycle.id)
        } else {
            existingGoals = []
        }

        let enriched = Self.enrichCandidates(
            rawCandidates,
            quarterEndDates: quarterEnds,
            existingGoals: existingGoals
        )

        return GoalImportPreviewResult(
            source_file_name: fileURL.lastPathComponent,
            source_format: sourceFormat,
            suggested_cycle: detectedCycle,
            candidates: enriched
        )
    }

    public static func recalculateCandidates(
        _ candidates: [GoalImportCandidate],
        quarterEndDates: [Int: String],
        existingGoals: [GoalRecord]
    ) -> [GoalImportCandidate] {
        enrichCandidates(candidates, quarterEndDates: quarterEndDates, existingGoals: existingGoals)
    }

    private static func enrichCandidates(
        _ candidates: [GoalImportCandidate],
        quarterEndDates: [Int: String],
        existingGoals: [GoalRecord]
    ) -> [GoalImportCandidate] {
        var existingByNormTitle: [String: String] = [:]
        for g in existingGoals {
            existingByNormTitle[normalizeTitle(g.title)] = g.id
        }

        return candidates.map { cand in
            var copy = cand
            let matchedID = existingByNormTitle[normalizeTitle(copy.title)]
            let previousMatch = copy.matched_existing_goal_id
            copy.matched_existing_goal_id = matchedID
            if let _ = matchedID {
                if previousMatch == nil && copy.duplicate_action == "create_new" {
                    copy.duplicate_action = "revise_existing"
                }
            } else if copy.duplicate_action == "revise_existing" {
                copy.duplicate_action = "create_new"
            }

            copy.milestones = copy.milestones.map { ms in
                var mCopy = ms
                if let q = mCopy.quarter, (1...4).contains(q) {
                    let prefix = "[Q\(q)]"
                    let trimmed = mCopy.title.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.uppercased().hasPrefix(prefix) {
                        mCopy.title = "\(prefix) \(trimmed)"
                    }
                    mCopy.target_date = quarterEndDates[q]
                }
                return mCopy
            }
            return copy
        }
    }

    // MARK: - Phase 2: Transactional Apply & Duplicate Revision Merge

    public func applyImport(
        cycleID: String?,
        createSuggestedCycle: Bool = false,
        suggestedCycle: SuggestedCycleInfo? = nil,
        candidates: [GoalImportCandidate],
        now: Date = Date()
    ) throws -> GoalImportApplyResult {
        let allowedDuplicateActions: Set<String> = ["create_new", "revise_existing", "skip"]
        for cand in candidates where cand.selected {
            guard allowedDuplicateActions.contains(cand.duplicate_action) else {
                throw PTTError.validation(
                    "Invalid duplicate_action '\(cand.duplicate_action)' on candidate '\(cand.title)'."
                )
            }
        }

        var resolvedCycle: PerformanceCycleRecord!
        var createdGoals: [GoalRecord] = []
        var revisedGoals: [GoalRecord] = []
        var skippedCount = 0
        var milestonesAddedCount = 0

        try storage.db.inTransaction {
            if createSuggestedCycle, let sug = suggestedCycle {
                if let matchedID = sug.matched_existing_cycle_id,
                   let existing = try? goalService.getCycle(id: matchedID) {
                    resolvedCycle = existing
                } else {
                    let allCycles = try goalService.listCycles()
                    if let sameWindow = allCycles.first(where: {
                        $0.start_year == sug.start_year && $0.start_month == sug.start_month
                    }) {
                        resolvedCycle = sameWindow
                    } else {
                        resolvedCycle = try goalService.upsertCycle(
                            label: sug.label,
                            startYear: sug.start_year,
                            startMonth: sug.start_month,
                            isActive: sug.is_active ?? true
                        )
                    }
                }
            } else if let cycleID, !cycleID.isEmpty {
                resolvedCycle = try goalService.getCycle(id: cycleID)
            } else {
                throw PTTError.validation("goal.import-apply requires either cycle_id or create_suggested_cycle with suggested_cycle.")
            }

            let quarterEnds = Dictionary(
                uniqueKeysWithValues: resolvedCycle.quarters.map { ($0.quarter, $0.end_date) }
            )
            var currentCycleGoals = try goalService.listGoals(cycleID: resolvedCycle.id)

            for cand in candidates {
                guard cand.selected else { continue }
                if cand.duplicate_action == "skip" {
                    skippedCount += 1
                    continue
                }

                let trimmedTitle = cand.title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedTitle.isEmpty else {
                    throw PTTError.validation("Selected goal candidate title must not be empty.")
                }

                if cand.duplicate_action == "revise_existing" {
                    let targetExisting: GoalRecord? = {
                        if let mid = cand.matched_existing_goal_id,
                           let byID = currentCycleGoals.first(where: { $0.id == mid }) {
                            return byID
                        }
                        let norm = Self.normalizeTitle(trimmedTitle)
                        return currentCycleGoals.first(where: { Self.normalizeTitle($0.title) == norm })
                    }()

                    guard let existing = targetExisting else {
                        throw PTTError.notFound(
                            "Cannot revise_existing for '\(trimmedTitle)': no matching goal exists in cycle '\(resolvedCycle.label)'."
                        )
                    }

                    let mergedDescription: String = {
                        let incoming = cand.description.trimmingCharacters(in: .whitespacesAndNewlines)
                        let prior = existing.description.trimmingCharacters(in: .whitespacesAndNewlines)
                        if incoming.isEmpty { return existing.description }
                        if prior.isEmpty || incoming.contains(prior) { return incoming }
                        if prior.contains(incoming) { return existing.description }
                        return "\(prior)\n\n---\n### Imported Alignment Details\n\(incoming)"
                    }()

                    _ = try goalService.reviseGoal(
                        id: existing.id,
                        title: trimmedTitle,
                        description: mergedDescription,
                        healthStatus: cand.health_status,
                        priority: cand.priority,
                        changeSummary: "Merged imported goal updates & milestones (\(trimmedTitle))",
                        now: now
                    )

                    let existingMsNorms = Set(existing.milestones.map { Self.normalizeMilestoneTitle($0.title) })
                    for ms in cand.milestones {
                        let formattedTitle = Self.formatPersistedMilestoneTitle(ms, quarterEnds: quarterEnds)
                        guard !formattedTitle.isEmpty else { continue }
                        if !existingMsNorms.contains(Self.normalizeMilestoneTitle(formattedTitle)) {
                            _ = try goalService.addMilestone(goalID: existing.id, title: formattedTitle)
                            milestonesAddedCount += 1
                        }
                    }

                    let refreshed = try goalService.getGoal(id: existing.id)
                    revisedGoals.append(refreshed)
                    currentCycleGoals = try goalService.listGoals(cycleID: resolvedCycle.id)
                } else {
                    let created = try goalService.createGoal(
                        cycleID: resolvedCycle.id,
                        title: trimmedTitle,
                        description: cand.description,
                        goalKind: cand.goal_kind,
                        healthStatus: cand.health_status,
                        priority: cand.priority,
                        now: now
                    )
                    var seenNorms: Set<String> = []
                    for ms in cand.milestones {
                        let formattedTitle = Self.formatPersistedMilestoneTitle(ms, quarterEnds: quarterEnds)
                        guard !formattedTitle.isEmpty else { continue }
                        let norm = Self.normalizeMilestoneTitle(formattedTitle)
                        if seenNorms.insert(norm).inserted {
                            _ = try goalService.addMilestone(goalID: created.id, title: formattedTitle)
                            milestonesAddedCount += 1
                        }
                    }
                    let hydrated = try goalService.getGoal(id: created.id)
                    createdGoals.append(hydrated)
                    currentCycleGoals.append(hydrated)
                }
            }
        }

        return GoalImportApplyResult(
            cycle: resolvedCycle,
            created_goals: createdGoals,
            revised_goals: revisedGoals,
            skipped_count: skippedCount,
            milestones_added_count: milestonesAddedCount
        )
    }

    private static func formatPersistedMilestoneTitle(
        _ ms: StagedGoalMilestone,
        quarterEnds: [Int: String]
    ) -> String {
        var base = ms.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !base.isEmpty else { return "" }
        if let q = ms.quarter, (1...4).contains(q) {
            let prefix = "[Q\(q)]"
            if !base.uppercased().hasPrefix(prefix) {
                base = "\(prefix) \(base)"
            }
            if let due = quarterEnds[q] ?? ms.target_date, !due.isEmpty, !base.contains(due) {
                base = "\(base) (due \(due))"
            }
        } else if let due = ms.target_date, !due.isEmpty, !base.contains(due) {
            base = "\(base) (due \(due))"
        }
        return base
    }

    private static func normalizeTitle(_ raw: String) -> String {
        let alnum = raw.lowercased().unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? String($0) : " " }.joined()
        return alnum.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static func normalizeMilestoneTitle(_ raw: String) -> String {
        let strippedDue = raw.replacingOccurrences(
            of: #"\s*\(due\s+\d{4}-\d{2}-\d{2}\)\s*$"#,
            with: "",
            options: .regularExpression
        )
        return normalizeTitle(strippedDue)
    }

    private func readUTF8Text(from url: URL) throws -> String {
        do {
            return try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw PTTError.io("Unable to read UTF-8 text file '\(url.lastPathComponent)': \(error.localizedDescription)")
        }
    }

    // MARK: - Fiscal Cycle Metadata Auto-Detection

    private static let monthNameMap: [String: Int] = [
        "jan": 1, "january": 1,
        "feb": 2, "february": 2,
        "mar": 3, "march": 3,
        "apr": 4, "april": 4,
        "may": 5,
        "jun": 6, "june": 6,
        "jul": 7, "july": 7,
        "aug": 8, "august": 8,
        "sep": 9, "sept": 9, "september": 9,
        "oct": 10, "october": 10,
        "nov": 11, "november": 11,
        "dec": 12, "december": 12,
    ]

    static func detectCycleFromText(
        _ text: String,
        existingCycles: [PerformanceCycleRecord]
    ) -> SuggestedCycleInfo? {
        // Pattern 1: Explicit month-year span, optionally preceded by FYxx, e.g. "FY27 (September 2026 – August 2027)"
        let rangePattern = #"(?:(FY\s*\d{2,4})\s*\(\s*)?([A-Za-z]{3,9})\s+(20\d{2})\s*[-–—to]+\s*([A-Za-z]{3,9})\s+(20\d{2})"#
        if let regex = try? NSRegularExpression(pattern: rangePattern, options: [.caseInsensitive]) {
            let ns = text as NSString
            if let m = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) {
                let fyRaw = m.range(at: 1).location != NSNotFound
                    ? ns.substring(with: m.range(at: 1)).replacingOccurrences(of: " ", with: "").uppercased()
                    : nil
                let startMonthStr = ns.substring(with: m.range(at: 2)).lowercased()
                let startYearStr = ns.substring(with: m.range(at: 3))
                let endMonthStr = ns.substring(with: m.range(at: 4))
                let endYearStr = ns.substring(with: m.range(at: 5))
                if let sMonth = monthNameMap[startMonthStr], let sYear = Int(startYearStr) {
                    let startMonthCap = startMonthStr.prefix(1).uppercased() + startMonthStr.dropFirst()
                    let label = fyRaw != nil
                        ? "\(fyRaw!) (\(startMonthCap) \(sYear) – \(endMonthStr) \(endYearStr))"
                        : "Performance Cycle (\(startMonthCap) \(sYear) – \(endMonthStr) \(endYearStr))"
                    let matched = existingCycles.first(where: {
                        ($0.start_year == sYear && $0.start_month == sMonth)
                            || (fyRaw != nil && $0.label.uppercased().contains(fyRaw!))
                    })
                    return SuggestedCycleInfo(
                        label: matched?.label ?? label,
                        start_year: matched?.start_year ?? sYear,
                        start_month: matched?.start_month ?? sMonth,
                        is_active: true,
                        matched_existing_cycle_id: matched?.id
                    )
                }
            }
        }

        // Pattern 2: Standalone FY27 / FY2027 token in sheet title, header, or filename
        let fyPattern = #"\bFY\s*(\d{2}|\d{4})\b"#
        if let regex = try? NSRegularExpression(pattern: fyPattern, options: [.caseInsensitive]) {
            let ns = text as NSString
            if let m = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) {
                let digits = ns.substring(with: m.range(at: 1))
                let fyShort = digits.count == 4 ? String(digits.suffix(2)) : digits
                let fyFullYear = digits.count == 2 ? (2000 + (Int(digits) ?? 27)) : (Int(digits) ?? 2027)
                let fyTag = "FY\(fyShort)"

                if let matched = existingCycles.first(where: {
                    $0.label.uppercased().contains(fyTag) || $0.label.contains(String(fyFullYear))
                }) {
                    return SuggestedCycleInfo(
                        label: matched.label,
                        start_year: matched.start_year,
                        start_month: matched.start_month,
                        is_active: matched.is_active,
                        matched_existing_cycle_id: matched.id
                    )
                }

                let activeStartMonth = existingCycles.first(where: \.is_active)?.start_month ?? 1
                let inferredStartYear = activeStartMonth > 1 ? (fyFullYear - 1) : fyFullYear
                return SuggestedCycleInfo(
                    label: fyTag,
                    start_year: inferredStartYear,
                    start_month: activeStartMonth,
                    is_active: true,
                    matched_existing_cycle_id: nil
                )
            }
        }

        return nil
    }

    // MARK: - OOXML .xlsx Reader (Zero External Dependencies)

    private func parseXLSX(
        fileURL: URL,
        existingCycles: [PerformanceCycleRecord]
    ) throws -> (candidates: [GoalImportCandidate], suggestedCycle: SuggestedCycleInfo?) {
        let extractDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ptt_xlsx_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: extractDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: extractDir) }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        proc.arguments = ["-qq", "-o", fileURL.path, "-d", extractDir.path]
        proc.standardOutput = Pipe()
        proc.standardError = Pipe()
        try proc.run()
        proc.waitUntilExit()
        guard proc.terminationStatus == 0 else {
            throw PTTError.validation("Failed to unpack .xlsx archive '\(fileURL.lastPathComponent)'.")
        }

        let sharedStringsURL = extractDir.appendingPathComponent("xl/sharedStrings.xml")
        let sharedStrings: [String]
        if FileManager.default.fileExists(atPath: sharedStringsURL.path) {
            sharedStrings = try XLSXSharedStringsParser.parse(data: Data(contentsOf: sharedStringsURL))
        } else {
            sharedStrings = []
        }

        let workbookURL = extractDir.appendingPathComponent("xl/workbook.xml")
        let relsURL = extractDir.appendingPathComponent("xl/_rels/workbook.xml.rels")
        guard FileManager.default.fileExists(atPath: workbookURL.path) else {
            throw PTTError.validation("Invalid .xlsx workbook: missing xl/workbook.xml.")
        }

        let sheets = try XLSXWorkbookParser.parse(
            workbookData: Data(contentsOf: workbookURL),
            relsData: FileManager.default.fileExists(atPath: relsURL.path) ? try Data(contentsOf: relsURL) : Data()
        )

        var allCandidates: [GoalImportCandidate] = []
        var cycleSearchParts: [String] = [fileURL.lastPathComponent]

        for sheet in sheets {
            cycleSearchParts.append(sheet.name)
            let cleanTarget = sheet.targetPath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let wsURL = cleanTarget.hasPrefix("xl/")
                ? extractDir.appendingPathComponent(cleanTarget)
                : extractDir.appendingPathComponent("xl").appendingPathComponent(cleanTarget)
            guard FileManager.default.fileExists(atPath: wsURL.path) else { continue }
            let rows = try XLSXWorksheetParser.parse(
                data: Data(contentsOf: wsURL),
                sharedStrings: sharedStrings
            )
            let parsedSheet = Self.parseTabularMatrix(
                rows: rows,
                defaultPillar: "",
                startingIndexOffset: allCandidates.count
            )
            allCandidates.append(contentsOf: parsedSheet)
        }

        let suggested = Self.detectCycleFromText(
            cycleSearchParts.joined(separator: " | "),
            existingCycles: existingCycles
        )
        return (allCandidates, suggested)
    }

    // MARK: - Shared Tabular Matrix Mapper (.xlsx & .csv)

    private static func parseTabularMatrix(
        rows: [[String]],
        defaultPillar: String,
        startingIndexOffset: Int = 0
    ) -> [GoalImportCandidate] {
        guard !rows.isEmpty else { return [] }

        // Locate header row (within first 5 rows)
        var headerRowIdx = 0
        for idx in 0..<min(5, rows.count) {
            let lowered = rows[idx].map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            if lowered.contains(where: { ["goal", "goals", "title", "goal title", "objective"].contains($0) }) {
                headerRowIdx = idx
                break
            }
        }

        let maxCols = rows.map(\.count).max() ?? 0
        guard maxCols > 0 else { return [] }

        func cell(_ row: [String], _ col: Int) -> String {
            guard col >= 0 && col < row.count else { return "" }
            return row[col].trimmingCharacters(in: .whitespacesAndNewlines)
        }

        var effectiveHeaders = (0..<maxCols).map { cell(rows[headerRowIdx], $0).lowercased() }
        var dataStartIdx = headerRowIdx + 1

        // Check for 2-row merged sub-header (e.g., Row 1: MEASURES FOR SUCCESS / ACHIEVEMENTS; Row 2: FROM | TO | ACHIEVEMENT Q1..Q4)
        if headerRowIdx + 1 < rows.count {
            let subRow = (0..<maxCols).map { cell(rows[headerRowIdx + 1], $0).lowercased() }
            let hasSubKeywords = subRow.contains(where: {
                $0 == "from" || $0 == "to" || $0.contains("q1") || $0.contains("q2") || $0.contains("quarter 1")
            })
            let titleColInTop = effectiveHeaders.firstIndex(where: { ["goal", "goals", "title", "goal title", "objective"].contains($0) })
            let subTitleEmpty = titleColInTop.map { subRow[$0].isEmpty } ?? false
            if hasSubKeywords && subTitleEmpty {
                for c in 0..<maxCols where !subRow[c].isEmpty {
                    effectiveHeaders[c] = subRow[c]
                }
                dataStartIdx = headerRowIdx + 2
            }
        }

        var categoryCol: Int?
        var titleCol: Int?
        var fromCol: Int?
        var toCol: Int?
        var measureCol: Int?
        var descCol: Int?
        var kindCol: Int?
        var priorityCol: Int?
        var qCols: [Int: Int] = [:]
        var milestonesCol: Int?

        for (cIdx, h) in effectiveHeaders.enumerated() {
            if h.isEmpty { continue }
            if ["category", "pillar", "theme", "area", "domain"].contains(h) {
                categoryCol = categoryCol ?? cIdx
            } else if ["goal", "goals", "title", "goal title", "objective"].contains(h) {
                titleCol = titleCol ?? cIdx
            } else if ["from", "baseline", "current state"].contains(h) {
                fromCol = fromCol ?? cIdx
            } else if ["to", "target", "target outcome", "measures for success", "specific"].contains(h) {
                toCol = toCol ?? cIdx
            } else if ["measurement", "measurements", "kpi", "kpis", "measurable", "success measures"].contains(h) {
                measureCol = measureCol ?? cIdx
            } else if ["description", "summary", "details", "notes"].contains(h) {
                descCol = descCol ?? cIdx
            } else if ["goal_kind", "kind", "type"].contains(h) {
                kindCol = kindCol ?? cIdx
            } else if ["priority", "rank"].contains(h) {
                priorityCol = priorityCol ?? cIdx
            } else if ["milestones", "quarterly milestones"].contains(h) {
                milestonesCol = milestonesCol ?? cIdx
            } else if h.contains("q1") || h.contains("quarter 1") {
                qCols[1] = qCols[1] ?? cIdx
            } else if h.contains("q2") || h.contains("quarter 2") {
                qCols[2] = qCols[2] ?? cIdx
            } else if h.contains("q3") || h.contains("quarter 3") {
                qCols[3] = qCols[3] ?? cIdx
            } else if h.contains("q4") || h.contains("quarter 4") {
                qCols[4] = qCols[4] ?? cIdx
            }
        }

        let resolvedTitleCol = titleCol ?? 0
        let detailCols: [Int] = [fromCol, toCol, measureCol, descCol, milestonesCol, qCols[1], qCols[2], qCols[3], qCols[4]].compactMap { $0 }

        var currentPillar = defaultPillar
        var candidates: [GoalImportCandidate] = []

        for rIdx in dataStartIdx..<rows.count {
            let row = rows[rIdx]
            if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                continue
            }

            let rawTitle = cell(row, resolvedTitleCol)
            let rawCat = categoryCol.map { cell(row, $0) } ?? ""
            let hasAnyDetail = detailCols.isEmpty || detailCols.contains(where: { !cell(row, $0).isEmpty })

            // Section / Pillar divider row detection (e.g. A="BUSINESS GOAL", B="Workstream Delivery", C..I empty)
            if !rawTitle.isEmpty && !detailCols.isEmpty && !hasAnyDetail {
                if !rawCat.isEmpty {
                    currentPillar = "\(rawTitle) (\(rawCat.capitalized))"
                } else {
                    currentPillar = rawTitle
                }
                continue
            }

            guard !rawTitle.isEmpty else { continue }

            let effectivePillar: String = {
                if !currentPillar.isEmpty { return currentPillar }
                return rawCat
            }()

            let fromVal = fromCol.map { cell(row, $0) } ?? ""
            let toVal = toCol.map { cell(row, $0) } ?? ""
            let measureVal = measureCol.map { cell(row, $0) } ?? ""
            let descVal = descCol.map { cell(row, $0) } ?? ""

            var descSections: [String] = []
            if !effectivePillar.isEmpty {
                let deptSuffix = (!rawCat.isEmpty && !effectivePillar.localizedCaseInsensitiveContains(rawCat))
                    ? " • \(rawCat)"
                    : ""
                descSections.append("**Pillar:** \(effectivePillar)\(deptSuffix)")
            }
            if !descVal.isEmpty {
                descSections.append(descVal)
            }
            if !toVal.isEmpty {
                descSections.append("**Target Outcome:**\n\(toVal)")
            }
            if !fromVal.isEmpty {
                descSections.append("**Baseline:**\n\(fromVal)")
            }
            if !measureVal.isEmpty {
                descSections.append("**Success Measures:**\n\(measureVal)")
            }

            let rawKind = (kindCol.map { cell(row, $0).lowercased() } ?? "")
            let inferredKind: String = {
                if rawKind == "personal_growth" || rawKind == "growth" || rawKind == "personal" {
                    return "personal_growth"
                }
                if effectivePillar.localizedCaseInsensitiveContains("talent goal")
                    && rawTitle.localizedCaseInsensitiveContains("personal") {
                    return "personal_growth"
                }
                return "assigned"
            }()

            let priorityVal: Int = {
                if let pCol = priorityCol, let pInt = Int(cell(row, pCol)), pInt >= 1 {
                    return pInt
                }
                return 1
            }()

            var stagedMilestones: [StagedGoalMilestone] = []
            for q in 1...4 {
                if let qCol = qCols[q] {
                    let qText = cell(row, qCol)
                    for item in extractBulletItems(from: qText) {
                        stagedMilestones.append(
                            StagedGoalMilestone(quarter: q, title: "[Q\(q)] \(item)", target_date: nil)
                        )
                    }
                }
            }
            if let mCol = milestonesCol {
                for item in extractBulletItems(from: cell(row, mCol)) {
                    stagedMilestones.append(StagedGoalMilestone(quarter: nil, title: item, target_date: nil))
                }
            }

            let seqNum = startingIndexOffset + candidates.count + 1
            candidates.append(
                GoalImportCandidate(
                    candidate_id: String(format: "cand_%03d", seqNum),
                    selected: true,
                    pillar: effectivePillar,
                    title: rawTitle,
                    description: descSections.joined(separator: "\n\n"),
                    goal_kind: inferredKind,
                    health_status: "on_track",
                    priority: priorityVal,
                    matched_existing_goal_id: nil,
                    duplicate_action: "create_new",
                    milestones: stagedMilestones
                )
            )
        }

        return candidates
    }

    // MARK: - Structured SMART Markdown (.md) Parser

    private func parseMarkdownSMART(
        content: String,
        fileName: String,
        existingCycles: [PerformanceCycleRecord]
    ) -> (candidates: [GoalImportCandidate], suggestedCycle: SuggestedCycleInfo?) {
        let normalized = content.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")

        // Split into preamble + ## sections
        struct MDSection {
            let heading: String
            var lines: [String]
        }

        var preambleLines: [String] = []
        var sections: [MDSection] = []
        var currentSection: MDSection?

        for line in lines {
            if line.hasPrefix("## ") && !line.hasPrefix("### ") {
                if let cur = currentSection {
                    sections.append(cur)
                }
                let headingText = String(line.dropFirst(3)).trimmingCharacters(in: .whitespacesAndNewlines)
                currentSection = MDSection(heading: headingText, lines: [])
            } else {
                if currentSection != nil {
                    currentSection?.lines.append(line)
                } else {
                    preambleLines.append(line)
                }
            }
        }
        if let cur = currentSection {
            sections.append(cur)
        }

        let preambleText = preambleLines.joined(separator: "\n")
        let suggestedCycle = Self.detectCycleFromText(
            "\(preambleText)\n\(fileName)",
            existingCycles: existingCycles
        )

        let nonGoalMetaHeadings: Set<String> = [
            "overview",
            "evidence folder structure",
            "evidence structure",
            "review cadence",
            "notes",
            "summary",
            "appendix",
            "references",
        ]

        let goalPrefixRegex = try? NSRegularExpression(
            pattern: #"^Goal\s+(\d+)\s*[:\-–—]\s*(.+)$"#,
            options: [.caseInsensitive]
        )

        var candidates: [GoalImportCandidate] = []

        for sec in sections {
            let lowerHeading = sec.heading.lowercased()
            let bodyRaw = sec.lines.joined(separator: "\n")

            var explicitGoalNumber: Int?
            var cleanTitle = sec.heading

            let nsHeading = sec.heading as NSString
            if let m = goalPrefixRegex?.firstMatch(
                in: sec.heading,
                range: NSRange(location: 0, length: nsHeading.length)
            ) {
                explicitGoalNumber = Int(nsHeading.substring(with: m.range(at: 1)))
                cleanTitle = nsHeading.substring(with: m.range(at: 2)).trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                if nonGoalMetaHeadings.contains(lowerHeading) {
                    continue
                }
                let hasGoalSignals = bodyRaw.localizedCaseInsensitiveContains("**Specific:**")
                    || bodyRaw.localizedCaseInsensitiveContains("**Measurable:**")
                    || bodyRaw.localizedCaseInsensitiveContains("### Quarterly Milestones")
                    || bodyRaw.localizedCaseInsensitiveContains("### Milestones")
                if !hasGoalSignals {
                    continue
                }
            }

            // Parse subsections inside ## Goal N: (extracting ### Quarterly Milestones / ### Milestones into milestones)
            var descLines: [String] = []
            var stagedMilestones: [StagedGoalMilestone] = []
            var inMilestoneSubsection = false

            for line in sec.lines {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed == "---" { continue }

                if trimmed.hasPrefix("### ") {
                    let subTitle = String(trimmed.dropFirst(4)).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                    if subTitle.contains("quarterly milestone") || subTitle == "milestones" {
                        inMilestoneSubsection = true
                        continue
                    } else {
                        inMilestoneSubsection = false
                    }
                }

                if inMilestoneSubsection {
                    if trimmed.hasPrefix("|") && trimmed.hasSuffix("|") {
                        let cells = trimmed
                            .dropFirst()
                            .dropLast()
                            .components(separatedBy: "|")
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        if cells.count >= 2 {
                            let c0Lower = cells[0].lowercased()
                            if c0Lower == "quarter" || c0Lower.allSatisfy({ $0 == "-" || $0 == ":" || $0 == " " }) {
                                continue
                            }
                            let qNum = Self.parseQuarterNumber(from: cells[0])
                            for item in Self.extractBulletItems(from: cells[1]) {
                                let label = qNum != nil ? "[Q\(qNum!)] \(item)" : item
                                stagedMilestones.append(
                                    StagedGoalMilestone(quarter: qNum, title: label, target_date: nil)
                                )
                            }
                        }
                    } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("• ") {
                        let itemText = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
                        if !itemText.isEmpty {
                            let qNum = Self.parseQuarterNumber(from: itemText)
                            stagedMilestones.append(
                                StagedGoalMilestone(quarter: qNum, title: itemText, target_date: nil)
                            )
                        }
                    }
                } else {
                    descLines.append(line)
                }
            }

            let cleanDescription = descLines
                .joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            let priority = explicitGoalNumber ?? (candidates.count + 1)
            let seqNum = candidates.count + 1

            candidates.append(
                GoalImportCandidate(
                    candidate_id: String(format: "cand_%03d", seqNum),
                    selected: true,
                    pillar: "SMART Goal",
                    title: cleanTitle,
                    description: cleanDescription,
                    goal_kind: "assigned",
                    health_status: "on_track",
                    priority: priority,
                    matched_existing_goal_id: nil,
                    duplicate_action: "create_new",
                    milestones: stagedMilestones
                )
            )
        }

        return (candidates, suggestedCycle)
    }

    private static func parseQuarterNumber(from text: String) -> Int? {
        let upper = text.uppercased()
        for q in 1...4 {
            if upper.contains("Q\(q)") || upper.contains("QUARTER \(q)") {
                return q
            }
        }
        return nil
    }

    static func extractBulletItems(from raw: String) -> [String] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        // Split on bullet glyphs (`•`) as well as newlines
        let expanded = trimmed.replacingOccurrences(of: "•", with: "\n")
        var items: [String] = []
        for line in expanded.components(separatedBy: .newlines) {
            var cleaned = line.trimmingCharacters(in: .whitespacesAndNewlines)
            for prefix in ["- [ ] ", "- [x] ", "- ✅ ", "✅ ", "- ", "* "] {
                if cleaned.hasPrefix(prefix) {
                    cleaned = String(cleaned.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                    break
                }
            }
            if !cleaned.isEmpty {
                items.append(cleaned)
            }
        }
        return items
    }

    // MARK: - RFC-4180 CSV & JSON Parsers

    static func parseCSVRows(_ content: String) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var inQuotes = false
        let chars = Array(content)
        var i = 0

        while i < chars.count {
            let ch = chars[i]
            if inQuotes {
                if ch == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        currentField.append("\"")
                        i += 2
                        continue
                    } else {
                        inQuotes = false
                    }
                } else {
                    currentField.append(ch)
                }
            } else {
                if ch == "\"" {
                    inQuotes = true
                } else if ch == "," {
                    currentRow.append(currentField)
                    currentField = ""
                } else if ch == "\r" {
                    if i + 1 < chars.count && chars[i + 1] == "\n" {
                        i += 1
                    }
                    currentRow.append(currentField)
                    currentField = ""
                    rows.append(currentRow)
                    currentRow = []
                } else if ch == "\n" {
                    currentRow.append(currentField)
                    currentField = ""
                    rows.append(currentRow)
                    currentRow = []
                } else {
                    currentField.append(ch)
                }
            }
            i += 1
        }
        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(currentField)
            rows.append(currentRow)
        }
        return rows
    }

    private static func parseJSONGoals(
        data: Data,
        fileName: String,
        existingCycles: [PerformanceCycleRecord]
    ) throws -> (candidates: [GoalImportCandidate], suggestedCycle: SuggestedCycleInfo?) {
        struct JSONMilestoneItem: Decodable {
            let quarter: Int?
            let title: String
            let target_date: String?
        }
        struct JSONGoalItem: Decodable {
            let pillar: String?
            let title: String
            let description: String?
            let goal_kind: String?
            let priority: Int?
            let milestones: [JSONMilestoneItem]?
        }
        struct JSONEnvelope: Decodable {
            let suggested_cycle: SuggestedCycleInfo?
            let goals: [JSONGoalItem]
        }

        let items: [JSONGoalItem]
        var suggested: SuggestedCycleInfo?
        if let env = try? JSONDecoder().decode(JSONEnvelope.self, from: data) {
            items = env.goals
            suggested = env.suggested_cycle
        } else if let arr = try? JSONDecoder().decode([JSONGoalItem].self, from: data) {
            items = arr
        } else {
            throw PTTError.validation("Invalid goal JSON structure in '\(fileName)'.")
        }

        if suggested == nil {
            suggested = detectCycleFromText(fileName, existingCycles: existingCycles)
        }

        let cands = items.enumerated().map { idx, item in
            GoalImportCandidate(
                candidate_id: String(format: "cand_%03d", idx + 1),
                selected: true,
                pillar: item.pillar ?? "",
                title: item.title,
                description: item.description ?? "",
                goal_kind: item.goal_kind ?? "assigned",
                health_status: "on_track",
                priority: item.priority ?? (idx + 1),
                matched_existing_goal_id: nil,
                duplicate_action: "create_new",
                milestones: (item.milestones ?? []).map {
                    StagedGoalMilestone(quarter: $0.quarter, title: $0.title, target_date: $0.target_date)
                }
            )
        }
        return (cands, suggested)
    }
}

// MARK: - Minimal Foundation XMLParser Helpers for OOXML (.xlsx)

private final class XLSXSharedStringsParser: NSObject, XMLParserDelegate {
    private var strings: [String] = []
    private var inSI = false
    private var inT = false
    private var inPhonetic = false
    private var currentSI = ""

    static func parse(data: Data) throws -> [String] {
        let delegate = XLSXSharedStringsParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() else {
            throw PTTError.validation("Malformed xl/sharedStrings.xml in .xlsx file.")
        }
        return delegate.strings
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        let local = elementName.components(separatedBy: ":").last ?? elementName
        if local == "si" {
            inSI = true
            currentSI = ""
        } else if local == "rPh" {
            inPhonetic = true
        } else if local == "t" && inSI && !inPhonetic {
            inT = true
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inT {
            currentSI.append(string)
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let local = elementName.components(separatedBy: ":").last ?? elementName
        if local == "t" {
            inT = false
        } else if local == "rPh" {
            inPhonetic = false
        } else if local == "si" {
            strings.append(currentSI)
            inSI = false
        }
    }
}

private struct XLSXSheetRef {
    let name: String
    let targetPath: String
}

private final class XLSXWorkbookParser: NSObject, XMLParserDelegate {
    private var rawSheets: [(name: String, rId: String)] = []
    private var relMap: [String: String] = [:]
    private var parsingRels = false

    static func parse(workbookData: Data, relsData: Data) throws -> [XLSXSheetRef] {
        let delegate = XLSXWorkbookParser()
        if !relsData.isEmpty {
            delegate.parsingRels = true
            let relParser = XMLParser(data: relsData)
            relParser.delegate = delegate
            _ = relParser.parse()
        }
        delegate.parsingRels = false
        let wbParser = XMLParser(data: workbookData)
        wbParser.delegate = delegate
        guard wbParser.parse() else {
            throw PTTError.validation("Malformed xl/workbook.xml in .xlsx file.")
        }
        return delegate.rawSheets.enumerated().map { idx, item in
            let target = delegate.relMap[item.rId] ?? "worksheets/sheet\(idx + 1).xml"
            return XLSXSheetRef(name: item.name, targetPath: target)
        }
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        let local = elementName.components(separatedBy: ":").last ?? elementName
        if parsingRels && local == "Relationship" {
            if let id = attributeDict["Id"], let target = attributeDict["Target"] {
                relMap[id] = target
            }
        } else if !parsingRels && local == "sheet" {
            let name = attributeDict["name"] ?? "Sheet"
            let rId = attributeDict["r:id"]
                ?? attributeDict.first(where: { $0.key.hasSuffix(":id") })?.value
                ?? ""
            rawSheets.append((name: name, rId: rId))
        }
    }
}

private final class XLSXWorksheetParser: NSObject, XMLParserDelegate {
    private let sharedStrings: [String]
    private var rows: [[String]] = []
    private var currentRowCells: [Int: String] = [:]
    private var currentColIdx: Int = 0
    private var currentCellType: String = ""
    private var inValue = false
    private var inInlineText = false
    private var cellBuffer = ""

    private init(sharedStrings: [String]) {
        self.sharedStrings = sharedStrings
    }

    static func parse(data: Data, sharedStrings: [String]) throws -> [[String]] {
        let delegate = XLSXWorksheetParser(sharedStrings: sharedStrings)
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() else {
            throw PTTError.validation("Malformed worksheet XML in .xlsx file.")
        }
        return delegate.rows
    }

    private static func columnIndex(from cellRef: String) -> Int {
        var idx = 0
        for scalar in cellRef.uppercased().unicodeScalars {
            if scalar.value >= 65 && scalar.value <= 90 {
                idx = idx * 26 + Int(scalar.value - 64)
            } else {
                break
            }
        }
        return max(0, idx - 1)
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        let local = elementName.components(separatedBy: ":").last ?? elementName
        switch local {
        case "row":
            currentRowCells = [:]
        case "c":
            if let ref = attributeDict["r"] {
                currentColIdx = Self.columnIndex(from: ref)
            } else {
                currentColIdx = (currentRowCells.keys.max() ?? -1) + 1
            }
            currentCellType = attributeDict["t"] ?? ""
            cellBuffer = ""
        case "v":
            inValue = true
        case "t":
            if currentCellType == "inlineStr" {
                inInlineText = true
            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inValue || inInlineText {
            cellBuffer.append(string)
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let local = elementName.components(separatedBy: ":").last ?? elementName
        switch local {
        case "v":
            inValue = false
        case "t":
            inInlineText = false
        case "c":
            let resolved: String
            if currentCellType == "s", let sIdx = Int(cellBuffer.trimmingCharacters(in: .whitespacesAndNewlines)),
               sIdx >= 0 && sIdx < sharedStrings.count {
                resolved = sharedStrings[sIdx]
            } else {
                resolved = cellBuffer
            }
            currentRowCells[currentColIdx] = resolved
        case "row":
            if let maxCol = currentRowCells.keys.max() {
                let dense = (0...maxCol).map { currentRowCells[$0] ?? "" }
                rows.append(dense)
            } else {
                rows.append([])
            }
        default:
            break
        }
    }
}
