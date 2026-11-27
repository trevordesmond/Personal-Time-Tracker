import Foundation
import Testing
@testable import PTTCore

@Suite("TASK-0002 Fiscal Cycles & Goal Service Tests")
struct GoalServiceTests {
    @Test("Computes April-March fiscal quarters and tracks immutable goal revision snapshots")
    func fiscalQuartersAndGoalRevisions() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_goals_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let storage = try VaultStorage(vaultURL: tmpDir.appendingPathComponent("vault"))
        let svc = GoalService(storage: storage)

        let cyc = try svc.upsertCycle(label: "FY26", startYear: 2026, startMonth: 4, isActive: true)
        #expect(cyc.start_date == "2026-04-01")
        #expect(cyc.end_date == "2027-03-31")
        #expect(cyc.quarters[3].end_date == "2027-03-31")

        let g = try svc.createGoal(cycleID: cyc.id, title: "Initial Goal", goalKind: "assigned")
        let (revised, rev) = try svc.reviseGoal(id: g.id, title: "Updated Goal", healthStatus: "at_risk", changeSummary: "Q2 reprioritization")
        #expect(revised.title == "Updated Goal")
        #expect(rev.revision_number == 1)
        #expect(rev.previous_snapshot.title == "Initial Goal")
    }
}
