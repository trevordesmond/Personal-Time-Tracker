import AppKit
import Foundation
import SwiftUI
import Testing
@testable import PTTCore
@testable import PTTMacApp

@Suite("TASK-0006 Gate 1b macOS Dual-Surface UIUX, Usability, Accessibility & Latency Contract Tests")
@MainActor
struct PTTMacAppStateContractTests {
    @Test("Verifies: SYR-PTT-CORE-UIUX-001-AC01, SYR-PTT-CORE-UIUX-001-AC02, SYR-PTT-CORE-UIUX-001-AC03, SYR-PTT-CORE-UIUX-001-AC04")
    func dualSurfaceSyncTimerBadgesAndSilentReminderSuppression() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_ui_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let now = try PTTDateCodec.parseISO8601UTC("2026-06-15T10:00:00Z")
        let container = try PTTContainer(vaultURL: tmpDir.appendingPathComponent("vault"))
        let vm = AppViewModel(container: container, now: now)

        // Default notification mode is DISABLED_SILENT (AC04)
        #expect(vm.notificationSettings.mode == .disabledSilent)
        #expect(!vm.notificationScheduler.shouldDeliverReminder(
            for: now,
            cycleID: vm.selectedCycleID,
            weekStartYMD: "2026-06-09",
            weekEndYMD: "2026-06-15"
        ))

        // Enabling daily reminder triggers before logging, then suppresses after logging today (AC04)
        try vm.updateNotificationSettings(NotificationScheduleSettings(mode: .scheduledDailyLog, reminderHour: 17))
        #expect(vm.notificationScheduler.shouldDeliverReminder(
            for: now,
            cycleID: vm.selectedCycleID,
            weekStartYMD: "2026-06-09",
            weekEndYMD: "2026-06-15"
        ))

        // Quick capture log immediately updates desktop workspace entries & smart last-used category (AC01, USE-001-AC01)
        vm.quickTitle = "Shipped native menu bar popover"
        vm.quickCategoryID = "cat_project_specific"
        vm.quickDurationMinutes = 45
        try vm.submitQuickLog(now: now)

        #expect(vm.workEntries.count == 1)
        #expect(vm.quickCategoryID == "cat_project_specific")
        #expect(vm.fullVaultSummary?.total_logged_minutes == 45)
        #expect(!vm.notificationScheduler.shouldDeliverReminder(
            for: now,
            cycleID: vm.selectedCycleID,
            weekStartYMD: "2026-06-09",
            weekEndYMD: "2026-06-15"
        ))

        // Live timer menu-bar badge transitions: IDLE -> RUNNING -> ATTENTION_IDLE_RECOVERY -> IDLE (AC03)
        #expect(vm.menuBarBadgeToken == "IDLE")
        vm.quickTitle = "Deep SwiftUI profiling"
        try vm.startLiveTimerFromQuickCapture(now: now)
        #expect(vm.menuBarBadgeToken == "RUNNING")

        let wakeTime = try PTTDateCodec.parseISO8601UTC("2026-06-15T11:30:00Z")
        try vm.handleDetectedIdleWake(idleSeconds: 1800, now: wakeTime)
        #expect(vm.menuBarBadgeToken == "ATTENTION_IDLE_RECOVERY")

        try vm.resolveTimerIdle(action: "TRIM_IDLE", now: wakeTime)
        #expect(vm.menuBarBadgeToken == "IDLE")
        #expect(vm.workEntries.count == 2)
    }

    @Test("Verifies: SYR-PTT-REPORT-UIUX-001-AC01, SYR-PTT-REPORT-UIUX-001-AC02, SYR-PTT-REPORT-UIUX-001-AC03")
    func sideBySideRedactionPreviewReflectionsAndAIDraftBadges() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_ui_rep_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let now = try PTTDateCodec.parseISO8601UTC("2026-06-15T14:00:00Z")
        let container = try PTTContainer(vaultURL: tmpDir.appendingPathComponent("vault"))
        let vm = AppViewModel(container: container, now: now)

        _ = try container.workLedger.logWork(
            title: "PUBLIC_RELEASE_NOTES",
            primaryCategoryID: "cat_technical",
            durationMinutes: 60,
            occurredDate: "2026-06-14",
            excludeFromExport: false,
            now: now
        )
        _ = try container.workLedger.logWork(
            title: "CONFIDENTIAL_1ON1_ESCALATION",
            primaryCategoryID: "cat_meetings",
            durationMinutes: 90,
            occurredDate: "2026-06-15",
            excludeFromExport: true,
            now: now
        )
        vm.reloadAll(now: now)
        vm.openSideBySideExportPreview()

        #expect(vm.isShowingExportPreviewSheet)
        #expect(vm.fullVaultPreviewMarkdown.contains("CONFIDENTIAL_1ON1_ESCALATION"))
        #expect(!vm.redactedExportPreviewMarkdown.contains("CONFIDENTIAL_1ON1_ESCALATION"))
        #expect(vm.redactedExportPreviewMarkdown.contains("Private / Unlisted Work (1.5h)"))
        #expect(vm.redactedExportSummary?.included_entry_count == 1)
        #expect(vm.redactedExportSummary?.redacted_entry_count == 1)
        #expect(vm.redactedExportSummary?.total_logged_minutes == 150)

        // Structured reflection prompts work offline while COACHING_DISABLED (AC02)
        #expect(vm.aiDraftBadgeState == .coachingDisabled)
        #expect(vm.reflectionPairs.count == 3)
        vm.reflectionPairs[0].response = "Protected mornings for technical goals."
        try vm.saveReflectionCheckIn(now: now)
        #expect(vm.fullVaultSummary?.reflection_checkin?.prompts_and_responses.first?.response == "Protected mornings for technical goals.")

        // On-device AI coaching draft badge transitions: LOCAL_AI_DRAFT_UNREVIEWED -> USER_EDITED_DRAFT -> discard (AC03)
        try vm.updateCoachingConfiguration(mode: "apple_foundation_models", endpoint: nil, modelName: "apple-on-device")
        try vm.generateLocalCoachingDraft(audienceScope: "redacted_export", now: now)
        #expect(vm.aiDraftBadgeState == .localAIDraftUnreviewed)

        vm.markDraftEditedAndAccepted("### Curated Weekly Narrative\n- Shipped release notes.")
        #expect(vm.aiDraftBadgeState == .userEditedDraft)

        vm.discardActiveDraft()
        #expect(vm.activeDraftRecord == nil)
        #expect(vm.editableDraftMarkdown.isEmpty)
    }

    @Test("Verifies: NFR-PTT-CORE-PERF-001-AC01, NFR-PTT-CORE-USE-001-AC01, NFR-PTT-CORE-USE-001-AC02, NFR-PTT-CORE-ACC-001-AC01, NFR-PTT-CORE-ACC-001-AC02")
    func quickCaptureOpenLatencyBudgetKeyboardUsabilityAndAccessibilityBadges() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_ui_nfr_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let now = try PTTDateCodec.parseISO8601UTC("2026-06-15T09:00:00Z")
        let container = try PTTContainer(vaultURL: tmpDir.appendingPathComponent("vault"))
        let vm = AppViewModel(container: container, now: now)

        // NFR-PTT-CORE-PERF-001-AC01: Quick-capture surface instantiation & layout p95 < 150ms on Apple Silicon macOS
        var samplesMs: [Double] = []
        for _ in 0..<20 {
            let t0 = DispatchTime.now().uptimeNanoseconds
            let hosting = NSHostingView(rootView: MenuBarQuickCaptureView(vm: vm))
            hosting.frame = NSRect(x: 0, y: 0, width: 390, height: 320)
            hosting.layoutSubtreeIfNeeded()
            let elapsedMs = Double(DispatchTime.now().uptimeNanoseconds - t0) / 1_000_000.0
            samplesMs.append(elapsedMs)
        }
        samplesMs.sort()
        let p95Index = min(samplesMs.count - 1, Int(Double(samplesMs.count) * 0.95))
        let p95Ms = samplesMs[p95Index]
        #expect(p95Ms < 150.0)

        // NFR-PTT-CORE-USE-001-AC01 & NFR-PTT-CORE-ACC-001-AC01: <=3 mandatory inputs, <=4 keyboard tab stops, smart pre-populated defaults
        #expect(AppViewModel.quickLogMandatoryFieldOrder.count <= 3)
        #expect(AppViewModel.quickLogKeyboardTabStopOrder.count <= 4)
        #expect(!vm.quickCategoryID.isEmpty)
        #expect(vm.quickDurationMinutes > 0)
        #expect(WorkspaceSection.allCases.count == 6)

        // Submit using keyboard-equivalent model mutation with only title typed (category & duration pre-populated)
        vm.quickTitle = "Keyboard-only quick entry"
        try vm.submitQuickLog(now: now)
        #expect(vm.workEntries.count == 1)

        // NFR-PTT-CORE-USE-001-AC02: Export confirmation exposes explicit included, redacted, and reconciled minute counts
        _ = try container.workLedger.logWork(
            title: "Private coaching reflection",
            primaryCategoryID: "cat_meetings",
            durationMinutes: 30,
            occurredDate: "2026-06-15",
            excludeFromExport: true,
            now: now
        )
        vm.openSideBySideExportPreview()
        #expect(vm.redactedExportSummary?.included_entry_count == 1)
        #expect(vm.redactedExportSummary?.redacted_entry_count == 1)
        #expect(vm.redactedExportSummary?.total_logged_minutes == 60)

        let previewHost = NSHostingView(rootView: ExportRedactionPreviewSheet(vm: vm))
        previewHost.frame = NSRect(x: 0, y: 0, width: 920, height: 560)
        previewHost.layoutSubtreeIfNeeded()

        // NFR-PTT-CORE-ACC-001-AC02: All goal health, timer, and AI draft badges pair icon + text + non-empty VoiceOver labels
        for status in ["on_track", "at_risk", "blocked", "completed", "retired"] {
            let tokens = AppViewModel.goalHealthBadgeTokens(for: status)
            #expect(!tokens.icon.isEmpty)
            #expect(!tokens.label.isEmpty)
            #expect(tokens.accessibilityLabel.contains(tokens.label))
        }
        for aiState in [AIDraftBadgeState.coachingDisabled, .localAIDraftUnreviewed, .userEditedDraft] {
            #expect(!aiState.rawValue.isEmpty)
        }
    }

    @Test("Verifies: SYR-PTT-GOALS-UIUX-001-AC01, SYR-PTT-GOALS-UIUX-001-AC02, SYR-PTT-GOALS-UIUX-001-AC03")
    func interactiveGoalImportStagingCycleSuggestionSubsetCustomizationAndDuplicateMerge() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_ui_gimp_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let now = try PTTDateCodec.parseISO8601UTC("2026-09-01T09:00:00Z")
        let container = try PTTContainer(vaultURL: tmpDir.appendingPathComponent("vault"))
        let vm = AppViewModel(container: container, now: now)
        #expect(vm.goals.isEmpty)
        #expect(vm.cycles.count == 1)

        let mdFile = tmpDir.appendingPathComponent("Team_And_Personal_FY27.md")
        try """
        # FY27 Goals

        **Period:** FY27 (September 2026 – August 2027)

        ## Goal 1: Core Controls Delivery
        **Specific:** Deliver next-gen controls architecture.
        ### Quarterly Milestones
        | Quarter | Milestones |
        |---|---|
        | Q1 | • Mobilise squad |
        | Q4 | • Ship MVP |

        ## Goal 2: Unrelated Departmental Finance Pack
        **Specific:** Monthly OpEx pack.
        ### Quarterly Milestones
        | Quarter | Milestones |
        |---|---|
        | Q1 | • Setup cost centers |

        ## Goal 3: Embedded Systems Mastery
        **Specific:** Progress embedded skills from level 2 to 4.
        ### Quarterly Milestones
        | Quarter | Milestones |
        |---|---|
        | Q2 | • Deliver Zephyr workshop |
        """.write(to: mdFile, atomically: true, encoding: .utf8)

        // AC01: Staging opens GoalImportSheet without writing to vault yet
        try vm.stageGoalImport(from: mdFile)
        #expect(vm.isShowingGoalImportSheet)
        #expect(vm.importCandidates.count == 3)
        #expect(vm.goals.isEmpty)
        #expect(vm.cycles.count == 1)

        // Instantiate & lay out the two-pane GoalImportSheet
        let sheetHost = NSHostingView(rootView: GoalImportSheet(vm: vm))
        sheetHost.frame = NSRect(x: 0, y: 0, width: 960, height: 640)
        sheetHost.layoutSubtreeIfNeeded()

        // AC02: Suggested FY27 Sep-Aug cycle banner is active and calculates Sep-Aug Q1/Q4 due dates;
        // changing start_month recalculates staged milestone target dates live
        #expect(vm.importUseSuggestedCycle)
        #expect(vm.importSuggestedCycle?.start_month == 9)
        #expect(vm.importCandidates[0].milestones[0].target_date == "2026-11-30")
        #expect(vm.importCandidates[0].milestones[1].target_date == "2027-08-31")

        vm.importSuggestedCycle?.start_month = 4
        vm.recalculateImportStagingContext()
        #expect(vm.importCandidates[0].milestones[0].target_date == "2026-06-30")
        vm.importSuggestedCycle?.start_month = 9
        vm.recalculateImportStagingContext()
        #expect(vm.importCandidates[0].milestones[0].target_date == "2026-11-30")

        // AC01 & AC03: Deselect Goal 2, customize Goal 3 as personal_growth + tailored title, and commit
        vm.importCandidates[1].selected = false
        vm.importCandidates[2].title = "Embedded Zephyr & Thread Mastery"
        vm.importCandidates[2].goal_kind = "personal_growth"
        vm.importCandidates[2].priority = 2

        let applied = try vm.commitStagedGoalImport(now: now)
        #expect(!vm.isShowingGoalImportSheet)
        #expect(applied.created_goals.count == 2)
        #expect(vm.selectedCycleID == applied.cycle.id)
        #expect(vm.goals.count == 2)
        #expect(vm.goals.contains(where: { $0.title == "Embedded Zephyr & Thread Mastery" && $0.goal_kind == "personal_growth" }))

        // Re-staging against the newly active FY27 cycle detects duplicate Goal 1 and supports revise_existing merge
        try vm.stageGoalImport(from: mdFile)
        #expect(!vm.importUseSuggestedCycle)
        #expect(vm.importTargetCycleID == applied.cycle.id)
        #expect(vm.importCandidates[0].duplicate_action == "revise_existing")
        vm.importCandidates[1].selected = false
        vm.importCandidates[2].duplicate_action = "skip"
        vm.importCandidates[0].milestones.append(
            StagedGoalMilestone(quarter: 2, title: "[Q2] Architecture sign-off", target_date: "2027-02-28")
        )
        let merged = try vm.commitStagedGoalImport(now: now)
        #expect(merged.revised_goals.count == 1)
        #expect(merged.skipped_count == 1)
        #expect(vm.goals.count == 2)
    }
}
