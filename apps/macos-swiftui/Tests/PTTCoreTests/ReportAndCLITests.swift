import Foundation
import Testing
@testable import PTTCore

@Suite("TASK-0005 Reporting, Redaction & Local Coaching Tests")
struct ReportAndCLITests {
    @Test("Reconciles redacted hours with 0 private leaks and rejects non-loopback AI endpoints")
    func redactionReconciliationAndPrivacyGate() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_rep_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let container = try PTTContainer(vaultURL: tmpDir.appendingPathComponent("vault"))
        _ = try container.storage.initializeVault()
        let cyc = try container.goals.upsertCycle(label: "2026", startYear: 2026, startMonth: 1)
        let g = try container.goals.createGoal(cycleID: cyc.id, title: "Goal A", goalKind: "assigned")

        _ = try container.workLedger.logWork(
            title: "PUBLIC_WORK_ITEM",
            primaryCategoryID: "cat_technical",
            durationMinutes: 120,
            occurredDate: "2026-05-01",
            goalIDs: [g.id]
        )
        _ = try container.workLedger.logWork(
            title: "SECRET_PRIVATE_ITEM",
            primaryCategoryID: "cat_meetings",
            durationMinutes: 90,
            occurredDate: "2026-05-02",
            excludeFromExport: true
        )

        let (redacted, _) = try container.reports.generateSummary(
            cycleID: cyc.id,
            horizon: "monthly",
            periodStart: "2026-05-01",
            periodEnd: "2026-05-31",
            viewMode: "redacted_export",
            includeUnlistedReconciliationLine: true
        )
        #expect(redacted.total_logged_minutes == 210)
        #expect(redacted.visible_entries.count == 1)
        #expect(redacted.unlisted_reconciliation?.label == "Private / Unlisted Work (1.5h)")

        let md = container.reports.renderMarkdown(redacted)
        #expect(!md.contains("SECRET_PRIVATE_ITEM"))

        #expect(throws: PTTError.self) {
            _ = try container.coaching.configure(mode: "ollama_loopback", endpoint: "https://api.openai.com/v1")
        }
    }
}
