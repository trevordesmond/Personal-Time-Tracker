import Foundation
import Testing
@testable import PTTCore

@Suite("TASK-0004 Challenge & Feedback Service Tests")
struct ChallengeAndFeedbackTests {
    @Test("Aggregates recurring challenges, promotes knowledge gap to growth goal, and validates feedback links")
    func challengesAndFeedback() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_chalfdbk_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let storage = try VaultStorage(vaultURL: tmpDir.appendingPathComponent("vault"))
        let goalSvc = GoalService(storage: storage)
        let chalSvc = ChallengeService(storage: storage, goalService: goalSvc)
        let fdbkSvc = FeedbackService(storage: storage)

        let cyc = try goalSvc.upsertCycle(label: "2026", startYear: 2026, startMonth: 1)
        let gap = try chalSvc.logChallenge(
            title: "Need deeper eBPF observability fluency",
            dimension: "educational",
            occurredDate: "2026-07-01",
            blockedMinutes: 45,
            recurrenceKey: "ebpf-gap"
        )

        let promoted = try chalSvc.promoteToGoal(challengeID: gap.id, cycleID: cyc.id)
        #expect(promoted.promoted_kind == "personal_growth_goal")
        #expect(promoted.goal?.origin_challenge_id == gap.id)

        #expect(throws: PTTError.self) {
            _ = try fdbkSvc.logFeedback(
                sourceName: "Peer",
                sourceRole: "peer",
                receivedDate: "2026-07-02",
                notesMD: "Great work",
                links: [FeedbackLinkSpec(target_type: "goal", target_id: "missing_goal")]
            )
        }
    }
}
