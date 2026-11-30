import AppKit
import Foundation
import Observation
import PTTCore

public enum QuickCaptureTab: String, CaseIterable, Identifiable, Sendable {
    case quickLog = "QUICK_LOG"
    case liveTimer = "LIVE_TIMER"
    case fastChallenge = "FAST_CHALLENGE"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .quickLog: return "Quick Log"
        case .liveTimer: return "Live Timer"
        case .fastChallenge: return "Fast Challenge"
        }
    }
}

public enum WorkspaceSection: String, CaseIterable, Identifiable, Sendable {
    case overview = "Overview"
    case timeLedger = "Time & Categories"
    case goals = "Goals & Cycles"
    case challengesAndFeedback = "Challenges & Feedback"
    case reviewsAndExport = "Reviews & Export"
    case privacyAndSettings = "Privacy & Vault"

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .overview: return "gauge.with.dots.needle.33percent"
        case .timeLedger: return "clock.badge.checkmark"
        case .goals: return "target"
        case .challengesAndFeedback: return "exclamationmark.bubble"
        case .reviewsAndExport: return "chart.bar.doc.horizontal"
        case .privacyAndSettings: return "lock.shield"
        }
    }
}

public enum AIDraftBadgeState: String, Sendable, Equatable {
    case coachingDisabled = "COACHING_DISABLED"
    case localAIDraftUnreviewed = "LOCAL_AI_DRAFT_UNREVIEWED"
    case userEditedDraft = "USER_EDITED_DRAFT"
}

@MainActor
@Observable
public final class AppViewModel {
    public let container: PTTContainer
    public let notificationScheduler: NotificationScheduler

    // Navigation & Surface State
    public var selectedSection: WorkspaceSection = .overview
    public var quickCaptureTab: QuickCaptureTab = .quickLog
    public var lastBannerMessage: String?
    public var lastErrorMessage: String?

    // Live Vault Collections (shared across MENU_BAR_QUICK_CAPTURE & DESKTOP_WORKSPACE)
    public var cycles: [PerformanceCycleRecord] = []
    public var selectedCycleID: String = ""
    public var activeCategories: [CategoryRecord] = []
    public var allCategories: [CategoryRecord] = []
    public var activeUnplannedSubtypes: [UnplannedSubtypeRecord] = []
    public var goals: [GoalRecord] = []
    public var workEntries: [WorkEntryRecord] = []
    public var timerState: ActiveTimerStateRecord = .idle
    public var challenges: [ChallengeRecord] = []
    public var recurrenceGroups: [ChallengeRecurrenceGroup] = []
    public var feedbackEntries: [FeedbackEntryRecord] = []
    public var coachingConfig: CoachingConfigRecord = CoachingConfigRecord()
    public var notificationSettings: NotificationScheduleSettings = NotificationScheduleSettings()

    // Quick Capture Form State (<=3 mandatory inputs, smart last-used category default)
    public var quickTitle: String = ""
    public var quickCategoryID: String = "cat_technical"
    public var quickDurationMinutes: Int = 30
    public var quickSelectedGoalIDs: Set<String> = []
    public var quickChallengeDimension: String = "technical"
    public var quickChallengeBlockedMinutes: String = ""

    // Review, Reflection, Coaching & Side-by-Side Redaction Preview State
    public var reviewHorizon: String = "weekly"
    public var reviewQuarter: Int = 1
    public var reviewPeriodStart: String = ""
    public var reviewPeriodEnd: String = ""
    public var includeUnlistedReconciliationLine: Bool = true
    public var isShowingExportPreviewSheet: Bool = false

    public var fullVaultSummary: ReportSummaryRecord?
    public var redactedExportSummary: ReportSummaryRecord?
    public var fullVaultPreviewMarkdown: String = ""
    public var redactedExportPreviewMarkdown: String = ""
    public var reflectionPairs: [PromptAndResponse] = []

    // AI Draft State
    public var activeDraftRecord: AIDraftSuggestionRecord?
    public var editableDraftMarkdown: String = ""
    public var aiDraftBadgeState: AIDraftBadgeState = .coachingDisabled

    // Goal Import Staging & Customization State (SYR-PTT-GOALS-UIUX-001)
    public var isShowingGoalImportSheet: Bool = false
    public var importSourceFileName: String = ""
    public var importSourceFormat: String = ""
    public var importSuggestedCycle: SuggestedCycleInfo?
    public var importUseSuggestedCycle: Bool = false
    public var importTargetCycleID: String = ""
    public var importCandidates: [GoalImportCandidate] = []
    public var selectedImportCandidateID: String?
    public var importTargetCycleGoals: [GoalRecord] = []

    private var sleepTimestamp: Date?

    public init(container: PTTContainer, now: Date = Date()) {
        self.container = container
        self.notificationScheduler = NotificationScheduler(container: container)
        _ = try? container.storage.initializeVault()

        let cal = PTTDateCodec.utcCalendar()
        let comps = cal.dateComponents([.year, .month, .day], from: now)
        let curYear = comps.year ?? 2026
        let todayStr = PTTDateCodec.todayYMD(from: now)
        let weekStartDate = cal.date(byAdding: .day, value: -6, to: now) ?? now
        self.reviewPeriodStart = PTTDateCodec.todayYMD(from: weekStartDate)
        self.reviewPeriodEnd = todayStr

        if ((try? container.goals.listCycles()) ?? []).isEmpty {
            _ = try? container.goals.upsertCycle(
                label: "Performance Cycle \(curYear)",
                startYear: curYear,
                startMonth: 1,
                isActive: true
            )
        }

        reloadAll(now: now)
        registerSleepWakeObservers()
    }

    // MARK: - Menu-Bar Badge Contract (SYR-PTT-CORE-UIUX-001-AC03)

    public var menuBarBadgeToken: String {
        switch timerState.state {
        case "RUNNING":
            return "RUNNING"
        case "SLEEP_IDLE_RECOVERY_PENDING":
            return "ATTENTION_IDLE_RECOVERY"
        default:
            return "IDLE"
        }
    }

    public var menuBarSystemImage: String {
        switch timerState.state {
        case "RUNNING":
            return "timer.circle.fill"
        case "SLEEP_IDLE_RECOVERY_PENDING":
            return "exclamationmark.triangle.fill"
        default:
            return "checklist.checked"
        }
    }

    public var menuBarTitleText: String {
        switch timerState.state {
        case "RUNNING":
            return "PTT • Active"
        case "SLEEP_IDLE_RECOVERY_PENDING":
            return "PTT • Idle Check"
        default:
            return "PTT"
        }
    }

    public static let quickLogMandatoryFieldOrder: [String] = [
        "summary_title",
        "primary_category",
        "effort_duration",
    ]

    public static let quickLogKeyboardTabStopOrder: [String] = [
        "summary_title",
        "primary_category",
        "effort_duration",
        "submit_quick_log",
    ]

    public static func goalHealthBadgeTokens(for status: String) -> (icon: String, label: String, accessibilityLabel: String) {
        let (icon, label): (String, String) = {
            switch status {
            case "on_track": return ("checkmark.seal.fill", "ON TRACK")
            case "at_risk": return ("exclamationmark.triangle.fill", "AT RISK")
            case "blocked": return ("octagon.fill", "BLOCKED")
            case "completed": return ("star.circle.fill", "COMPLETED")
            case "retired": return ("archivebox.fill", "RETIRED")
            default: return ("circle", status.uppercased())
            }
        }()
        return (icon, label, "Goal health status \(label)")
    }

    // MARK: - Live State Reload Across Both Surfaces

    public func reloadAll(now: Date = Date()) {
        do {
            cycles = try container.goals.listCycles()
            if selectedCycleID.isEmpty || !cycles.contains(where: { $0.id == selectedCycleID }) {
                selectedCycleID = cycles.first(where: \.is_active)?.id ?? cycles.first?.id ?? ""
            }
            activeCategories = try container.workLedger.listCategories(includeArchived: false)
            allCategories = try container.workLedger.listCategories(includeArchived: true)
            if !activeCategories.contains(where: { $0.id == quickCategoryID }),
               let fallback = activeCategories.first?.id {
                quickCategoryID = fallback
            }
            activeUnplannedSubtypes = try container.goals.listUnplannedSubtypes(includeArchived: false)
            goals = selectedCycleID.isEmpty ? [] : (try container.goals.listGoals(cycleID: selectedCycleID))
            workEntries = try container.workLedger.listWork()
            if let lastUsedCat = workEntries.last?.primary_category_id,
               activeCategories.contains(where: { $0.id == lastUsedCat }) {
                quickCategoryID = lastUsedCat
            }
            timerState = try container.liveTimer.status()
            let chalRes = try container.challenges.listChallenges()
            challenges = chalRes.challenges
            recurrenceGroups = chalRes.recurrenceGroups
            feedbackEntries = try container.feedback.listFeedback()
            coachingConfig = try container.coaching.getConfig()
            notificationSettings = notificationScheduler.loadSettings()

            if coachingConfig.mode == "disabled" && activeDraftRecord == nil {
                aiDraftBadgeState = .coachingDisabled
            }
            refreshReviewSummaries()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    // MARK: - Quick Capture Actions (Propagate Immediately to Desktop Workspace)

    public func submitQuickLog(now: Date = Date()) throws {
        let today = PTTDateCodec.todayYMD(from: now)
        let (entry, _) = try container.workLedger.logWork(
            title: quickTitle,
            captureMode: "quick_log",
            primaryCategoryID: quickCategoryID,
            durationMinutes: quickDurationMinutes,
            occurredDate: today,
            goalIDs: Array(quickSelectedGoalIDs),
            now: now
        )
        quickTitle = ""
        quickSelectedGoalIDs.removeAll()
        quickCategoryID = entry.primary_category_id
        lastErrorMessage = nil
        lastBannerMessage = "Logged '\(entry.title)' (\(entry.duration_minutes)m)"
        reloadAll(now: now)
    }

    public func startLiveTimerFromQuickCapture(now: Date = Date()) throws {
        let titleToUse = quickTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Focused Session"
            : quickTitle
        let res = try container.liveTimer.start(
            title: titleToUse,
            primaryCategoryID: quickCategoryID,
            goalIDs: Array(quickSelectedGoalIDs),
            now: now
        )
        quickTitle = ""
        lastErrorMessage = nil
        if let autoSaved = res.autoSavedEntry {
            lastBannerMessage = "Auto-saved '\(autoSaved.title)' (\(autoSaved.duration_minutes)m) & started new timer."
        } else {
            lastBannerMessage = "Started timer: \(res.timerState.title ?? titleToUse)"
        }
        reloadAll(now: now)
    }

    public func stopLiveTimer(notesMD: String = "", now: Date = Date()) throws {
        let res = try container.liveTimer.stop(notesMD: notesMD, now: now)
        lastErrorMessage = nil
        lastBannerMessage = "Saved timer entry '\(res.savedEntry.title)' (\(res.savedEntry.duration_minutes)m)."
        reloadAll(now: now)
    }

    public func handleDetectedIdleWake(idleSeconds: Int, thresholdSeconds: Int = LiveTimerService.defaultIdleThresholdSeconds, now: Date = Date()) throws {
        guard timerState.state == "RUNNING" else { return }
        _ = try container.liveTimer.simulateIdleWake(
            idleSeconds: idleSeconds,
            idleThresholdSeconds: thresholdSeconds,
            now: now
        )
        reloadAll(now: now)
    }

    public func resolveTimerIdle(action: String, now: Date = Date()) throws {
        let res = try container.liveTimer.resolveIdle(action: action, now: now)
        if let saved = res.savedEntry {
            lastBannerMessage = "Resolved idle timer (\(action)): saved \(saved.duration_minutes)m."
        } else {
            lastBannerMessage = "Discarded idle timer session."
        }
        reloadAll(now: now)
    }

    public func submitFastChallenge(now: Date = Date()) throws {
        let today = PTTDateCodec.todayYMD(from: now)
        let blocked = Int(quickChallengeBlockedMinutes.trimmingCharacters(in: .whitespacesAndNewlines))
        let created = try container.challenges.logChallenge(
            title: quickTitle,
            dimension: quickChallengeDimension,
            occurredDate: today,
            blockedMinutes: blocked,
            goalIDs: Array(quickSelectedGoalIDs),
            now: now
        )
        quickTitle = ""
        quickChallengeBlockedMinutes = ""
        lastErrorMessage = nil
        lastBannerMessage = "Logged \(created.dimension) challenge: '\(created.title)'."
        reloadAll(now: now)
    }

    // MARK: - Review Summaries, Reflection Check-Ins & Side-by-Side Redaction Preview

    public func refreshReviewSummaries() {
        guard !selectedCycleID.isEmpty else { return }
        do {
            let pStart: String? = (reviewHorizon == "weekly" || reviewHorizon == "monthly") ? reviewPeriodStart : nil
            let pEnd: String? = (reviewHorizon == "weekly" || reviewHorizon == "monthly") ? reviewPeriodEnd : nil
            let qParam: Int? = (reviewHorizon == "quarterly") ? reviewQuarter : nil

            let (full, _) = try container.reports.generateSummary(
                cycleID: selectedCycleID,
                horizon: reviewHorizon,
                periodStart: pStart,
                periodEnd: pEnd,
                quarter: qParam,
                viewMode: "full_vault",
                includeUnlistedReconciliationLine: includeUnlistedReconciliationLine
            )
            let (redacted, _) = try container.reports.generateSummary(
                cycleID: selectedCycleID,
                horizon: reviewHorizon,
                periodStart: pStart,
                periodEnd: pEnd,
                quarter: qParam,
                viewMode: "redacted_export",
                includeUnlistedReconciliationLine: includeUnlistedReconciliationLine
            )
            fullVaultSummary = full
            redactedExportSummary = redacted
            fullVaultPreviewMarkdown = container.reports.renderMarkdown(full)
            redactedExportPreviewMarkdown = container.reports.renderMarkdown(redacted)

            if let savedRefl = full.reflection_checkin, !savedRefl.prompts_and_responses.isEmpty {
                reflectionPairs = savedRefl.prompts_and_responses
            } else {
                reflectionPairs = ReportAndExportService.defaultReflectionPrompts.map {
                    PromptAndResponse(prompt: $0, response: "")
                }
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    public func saveReflectionCheckIn(now: Date = Date()) throws {
        guard let summary = fullVaultSummary else { return }
        _ = try container.reports.saveReflection(
            cycleID: selectedCycleID,
            horizon: reviewHorizon,
            periodStart: summary.period_start,
            periodEnd: summary.period_end,
            promptsAndResponses: reflectionPairs,
            now: now
        )
        lastBannerMessage = "Saved \(reviewHorizon) reflection check-in."
        refreshReviewSummaries()
    }

    public func openSideBySideExportPreview() {
        refreshReviewSummaries()
        isShowingExportPreviewSheet = true
    }

    public func copyRedactedMarkdownToClipboard() {
        refreshReviewSummaries()
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(redactedExportPreviewMarkdown, forType: .string)
        lastBannerMessage = "Copied redacted Markdown summary to clipboard."
    }

    // MARK: - Local AI Draft Lifecycle & Badge Contract (SYR-PTT-REPORT-UIUX-001-AC03)

    public func generateLocalCoachingDraft(audienceScope: String = "redacted_export", now: Date = Date()) throws {
        guard let summary = fullVaultSummary else { return }
        let draft = try container.coaching.generateDraft(
            horizon: reviewHorizon,
            periodStart: summary.period_start,
            periodEnd: summary.period_end,
            audienceScope: audienceScope,
            now: now
        )
        activeDraftRecord = draft
        editableDraftMarkdown = draft.draft_markdown
        aiDraftBadgeState = .localAIDraftUnreviewed
    }

    public func markDraftEditedAndAccepted(_ editedText: String) {
        editableDraftMarkdown = editedText
        if activeDraftRecord != nil {
            aiDraftBadgeState = .userEditedDraft
        }
    }

    public func discardActiveDraft() {
        activeDraftRecord = nil
        editableDraftMarkdown = ""
        aiDraftBadgeState = (coachingConfig.mode == "disabled") ? .coachingDisabled : .localAIDraftUnreviewed
    }

    public func updateNotificationSettings(_ settings: NotificationScheduleSettings) throws {
        try notificationScheduler.saveSettings(settings)
        notificationSettings = settings
        lastBannerMessage = "Updated reminder schedule (\(settings.mode.rawValue))."
    }

    public func updateCoachingConfiguration(mode: String, endpoint: String?, modelName: String?) throws {
        let updated = try container.coaching.configure(mode: mode, endpoint: endpoint, modelName: modelName)
        coachingConfig = updated
        if updated.mode == "disabled" && activeDraftRecord == nil {
            aiDraftBadgeState = .coachingDisabled
        }
        lastErrorMessage = nil
        lastBannerMessage = "Updated local coaching mode to '\(updated.mode)'."
    }

    // MARK: - Interactive Goal Import Staging & Customization (SYR-PTT-GOALS-UIUX-001)

    public func openEmptyGoalImportSheet() {
        importTargetCycleID = selectedCycleID
        importTargetCycleGoals = selectedCycleID.isEmpty ? [] : ((try? container.goals.listGoals(cycleID: selectedCycleID)) ?? [])
        isShowingGoalImportSheet = true
    }

    public func stageGoalImport(from fileURL: URL) throws {
        let preview = try container.goalImporter.previewImport(fileURL: fileURL, cycleID: nil)
        importSourceFileName = preview.source_file_name
        importSourceFormat = preview.source_format
        importSuggestedCycle = preview.suggested_cycle
        importCandidates = preview.candidates

        if let sug = preview.suggested_cycle {
            if let matchedCycleID = sug.matched_existing_cycle_id {
                importUseSuggestedCycle = false
                importTargetCycleID = matchedCycleID
            } else {
                importUseSuggestedCycle = true
                importTargetCycleID = selectedCycleID
            }
        } else {
            importUseSuggestedCycle = false
            importTargetCycleID = selectedCycleID
        }

        recalculateImportStagingContext()
        selectedImportCandidateID = importCandidates.first?.candidate_id
        lastErrorMessage = nil
        isShowingGoalImportSheet = true
    }

    public func setAllImportCandidatesSelected(_ isSelected: Bool) {
        for idx in importCandidates.indices {
            importCandidates[idx].selected = isSelected
        }
    }

    public func recalculateImportStagingContext() {
        var qEnds: [Int: String] = [:]
        var targetGoals: [GoalRecord] = []

        if importUseSuggestedCycle, let sug = importSuggestedCycle {
            if let win = try? FiscalCalendar.computeCycleWindow(startYear: sug.start_year, startMonth: sug.start_month) {
                qEnds = Dictionary(uniqueKeysWithValues: win.quarters.map { ($0.quarter, $0.end_date) })
            }
            if let matchedID = sug.matched_existing_cycle_id {
                targetGoals = (try? container.goals.listGoals(cycleID: matchedID)) ?? []
            }
        } else if !importTargetCycleID.isEmpty,
                  let cyc = try? container.goals.getCycle(id: importTargetCycleID) {
            qEnds = Dictionary(uniqueKeysWithValues: cyc.quarters.map { ($0.quarter, $0.end_date) })
            targetGoals = (try? container.goals.listGoals(cycleID: cyc.id)) ?? []
        }

        importTargetCycleGoals = targetGoals
        importCandidates = GoalImportService.recalculateCandidates(
            importCandidates,
            quarterEndDates: qEnds,
            existingGoals: targetGoals
        )
    }

    @discardableResult
    public func commitStagedGoalImport(now: Date = Date()) throws -> GoalImportApplyResult {
        let applied = try container.goalImporter.applyImport(
            cycleID: importUseSuggestedCycle ? nil : importTargetCycleID,
            createSuggestedCycle: importUseSuggestedCycle,
            suggestedCycle: importSuggestedCycle,
            candidates: importCandidates,
            now: now
        )
        selectedCycleID = applied.cycle.id
        isShowingGoalImportSheet = false
        importCandidates = []
        selectedImportCandidateID = nil
        lastErrorMessage = nil
        lastBannerMessage = "Imported \(applied.created_goals.count) goal(s), merged \(applied.revised_goals.count) revision(s), added \(applied.milestones_added_count) milestone(s)."
        reloadAll(now: now)
        return applied
    }

    private func registerSleepWakeObservers() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.sleepTimestamp = Date()
            }
        }
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self, let sleptAt = self.sleepTimestamp else { return }
                let idleSecs = max(0, Int(Date().timeIntervalSince(sleptAt)))
                self.sleepTimestamp = nil
                try? self.handleDetectedIdleWake(idleSeconds: idleSecs)
            }
        }
    }
}
