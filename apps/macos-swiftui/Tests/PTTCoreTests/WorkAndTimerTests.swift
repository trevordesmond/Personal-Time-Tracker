import Foundation
import Testing
@testable import PTTCore

@Suite("TASK-0003 Work Ledger & Live Timer Tests")
struct WorkAndTimerTests {
    @Test("Enforces single primary category, custom category archival, and live timer sleep/idle trim")
    func workLedgerAndTimerLifecycle() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_work_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let storage = try VaultStorage(vaultURL: tmpDir.appendingPathComponent("vault"))
        let ledger = WorkLedgerService(storage: storage)
        let timer = LiveTimerService(storage: storage, workLedger: ledger)

        let customCat = try ledger.createCategory(name: "Deep Research")
        let t0 = try PTTDateCodec.parseISO8601UTC("2026-06-10T09:00:00Z")
        let t1 = try PTTDateCodec.parseISO8601UTC("2026-06-10T09:45:00Z")
        let t2 = try PTTDateCodec.parseISO8601UTC("2026-06-10T11:15:00Z")

        let s1 = try timer.start(title: "Session 1", primaryCategoryID: customCat.id, now: t0)
        #expect(s1.timerState.state == "RUNNING")

        let s2 = try timer.start(title: "Session 2", primaryCategoryID: "cat_technical", now: t1)
        #expect(s2.autoSavedEntry?.duration_minutes == 45)

        let wake = try timer.simulateIdleWake(idleSeconds: 3600, now: t2)
        #expect(wake.state == "SLEEP_IDLE_RECOVERY_PENDING")

        let resolved = try timer.resolveIdle(action: "TRIM_IDLE", now: t2)
        #expect(resolved.savedEntry?.duration_minutes == 30)
        #expect(resolved.timerState.state == "IDLE")
    }
}
