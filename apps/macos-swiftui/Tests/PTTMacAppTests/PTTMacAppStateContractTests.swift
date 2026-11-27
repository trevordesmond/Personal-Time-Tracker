import Foundation
import Testing
@testable import PTTCore
@testable import PTTMacApp

@Suite("TASK-0006 Gate 1b macOS Dual-Surface UIUX & Notification Contract Tests")
@MainActor
struct PTTMacAppStateContractTests {
    @Test("SYR-PTT-CORE-UIUX-001-AC01..04: Menu-bar quick capture syncs live to workspace, updates timer badges, and suppresses duplicate reminders")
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

    @Test("SYR-PTT-REPORT-UIUX-001-AC01..03: Side-by-side redaction preview, offline reflections, and AI draft badge transitions")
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
}
