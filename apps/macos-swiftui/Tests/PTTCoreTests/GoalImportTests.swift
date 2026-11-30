import Foundation
import Testing
@testable import PTTCore

@Suite("TASK-0007 Multi-Format Goal Importer & Duplicate Revision Merge Tests")
struct GoalImportTests {
    @Test("Parses SMART Markdown with FY27 Sep-Aug period, computes quarter due dates, and merges revisions without losing evidence")
    func smartMarkdownCycleDetectionAndDuplicateMerge() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_gimp_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let container = try PTTContainer(vaultURL: tmpDir.appendingPathComponent("vault"))
        _ = try container.storage.initializeVault()

        let mdFile = tmpDir.appendingPathComponent("Personal_FY27_SMART.md")
        try """
        # Engineer FY27 Personal SMART Goals

        **Period:** FY27 (September 2026 – August 2027)

        ## Overview
        Summary table ignored as non-goal section.

        ## Goal 1: Platform Controls Delivery
        **Specific:** Deliver modular platform control plane.
        **Measurable:**
        - ✅ 100% squad roles staffed by Q1

        ### Quarterly Milestones
        | Quarter | Milestones |
        |---|---|
        | Q1 | • Mobilise squad • Publish governance |
        | Q4 | • Ship FY27 release |
        """.write(to: mdFile, atomically: true, encoding: .utf8)

        let preview = try container.goalImporter.previewImport(fileURL: mdFile)
        #expect(preview.source_format == "md")
        #expect(preview.suggested_cycle?.start_year == 2026)
        #expect(preview.suggested_cycle?.start_month == 9)
        #expect(preview.candidates.count == 1)
        #expect(preview.candidates[0].milestones.count == 3)
        #expect(preview.candidates[0].milestones[0].target_date == "2026-11-30")
        #expect(preview.candidates[0].milestones[2].target_date == "2027-08-31")

        let now = try PTTDateCodec.parseISO8601UTC("2026-09-01T10:00:00Z")
        let applied = try container.goalImporter.applyImport(
            cycleID: nil,
            createSuggestedCycle: true,
            suggestedCycle: preview.suggested_cycle,
            candidates: preview.candidates,
            now: now
        )
        #expect(applied.created_goals.count == 1)
        #expect(applied.cycle.start_month == 9)
        #expect(applied.milestones_added_count == 3)

        // Re-importing with revise_existing appends a GoalRevision snapshot
        let secondPreview = try container.goalImporter.previewImport(fileURL: mdFile, cycleID: applied.cycle.id)
        #expect(secondPreview.candidates[0].matched_existing_goal_id == applied.created_goals[0].id)
        #expect(secondPreview.candidates[0].duplicate_action == "revise_existing")

        var customized = secondPreview.candidates
        customized[0].priority = 2
        customized[0].milestones.append(
            StagedGoalMilestone(quarter: 2, title: "[Q2] Architecture review sign-off", target_date: "2027-02-28")
        )
        let merged = try container.goalImporter.applyImport(
            cycleID: applied.cycle.id,
            candidates: customized,
            now: now
        )
        #expect(merged.revised_goals.count == 1)
        #expect(merged.revised_goals[0].revisions.count == 1)
        #expect(merged.milestones_added_count == 1)
    }
}
