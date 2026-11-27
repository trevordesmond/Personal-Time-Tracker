import Foundation
import Testing
@testable import PTTCore

@Suite("TASK-0001 Vault Storage & Interchange Tests")
struct StorageTests {
    @Test("Initializes SQLite WAL vault, seeds defaults, and cleans up staged attachments on rollback")
    func vaultInitAndAtomicAttachmentRollback() throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ptt_test_\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let vaultURL = tmpDir.appendingPathComponent("vault")
        let storage = try VaultStorage(vaultURL: vaultURL)
        let initRes = try storage.initializeVault()

        #expect(initRes.categories.count == 4)
        #expect(initRes.unplanned_subtypes.count == 4)

        let modeRows = try storage.db.query("PRAGMA journal_mode;")
        #expect(modeRows.first?["journal_mode"]?.stringValue?.uppercased() == "WAL")

        let sampleURL = tmpDir.appendingPathComponent("diagram.png")
        try Data("PNG_SAMPLE".utf8).write(to: sampleURL)

        #expect(throws: PTTError.self) {
            try storage.runWithAttachmentStaging { stageFile in
                _ = try stageFile(sampleURL.path, "work_entry", "wrk_1", Date())
                throw PTTError.validation("Simulated validation error after staging")
            }
        }
        let leftover = try FileManager.default.contentsOfDirectory(atPath: storage.attachmentsURL.path)
        #expect(leftover.isEmpty)
    }
}
