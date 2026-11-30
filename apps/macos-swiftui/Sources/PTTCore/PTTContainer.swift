import Foundation

public final class PTTContainer: @unchecked Sendable {
    public let vaultURL: URL
    public let storage: VaultStorage
    public let goals: GoalService
    public let goalImporter: GoalImportService
    public let workLedger: WorkLedgerService
    public let liveTimer: LiveTimerService
    public let challenges: ChallengeService
    public let feedback: FeedbackService
    public let reports: ReportAndExportService
    public let coaching: LocalCoachingService

    public init(vaultURL: URL) throws {
        self.vaultURL = vaultURL
        self.storage = try VaultStorage(vaultURL: vaultURL)
        self.goals = GoalService(storage: storage)
        self.goalImporter = GoalImportService(storage: storage, goalService: goals)
        self.workLedger = WorkLedgerService(storage: storage)
        self.liveTimer = LiveTimerService(storage: storage, workLedger: workLedger)
        self.challenges = ChallengeService(storage: storage, goalService: goals)
        self.feedback = FeedbackService(storage: storage)
        self.reports = ReportAndExportService(
            storage: storage,
            goalService: goals,
            challengeService: challenges,
            feedbackService: feedback
        )
        self.coaching = LocalCoachingService(
            storage: storage,
            workLedger: workLedger,
            challengeService: challenges,
            feedbackService: feedback
        )
    }

    public static func defaultMacOSVaultURL() -> URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return appSupport.appendingPathComponent("PersonalTimeTracker/DefaultVault", isDirectory: true)
    }
}
