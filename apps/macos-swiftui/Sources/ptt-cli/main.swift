import Foundation
import PTTCore

private struct SuccessEnvelope<T: Encodable>: Encodable {
    let ok = true
    let command: String
    let data: T
}

private struct ErrorBody: Encodable {
    let code: String
    let message: String
}

private struct ErrorEnvelope: Encodable {
    let ok = false
    let command: String
    let error: ErrorBody
}

private struct ExplicitNullable<T: Encodable>: Encodable {
    let value: T?
    init(_ value: T?) { self.value = value }
    func encode(to encoder: Encoder) throws {
        var single = encoder.singleValueContainer()
        if let value {
            try single.encode(value)
        } else {
            try single.encodeNil()
        }
    }
}

private struct JSONBag {
    let raw: [String: Any]

    init(jsonString: String?) throws {
        guard let jsonString, !jsonString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            self.raw = [:]
            return
        }
        guard let data = jsonString.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            throw PTTError.validation("Payload passed to --json must be a valid JSON object.")
        }
        self.raw = obj
    }

    func reqString(_ key: String) throws -> String {
        guard let val = raw[key] as? String else {
            throw PTTError.validation("Missing required string field '\(key)'.")
        }
        return val
    }

    func optString(_ key: String) -> String? {
        if raw[key] is NSNull { return nil }
        return raw[key] as? String
    }

    func reqInt(_ key: String) throws -> Int {
        if let i = raw[key] as? Int { return i }
        if let n = raw[key] as? NSNumber { return n.intValue }
        throw PTTError.validation("Missing required integer field '\(key)'.")
    }

    func optInt(_ key: String) -> Int? {
        if raw[key] is NSNull || raw[key] == nil { return nil }
        if let i = raw[key] as? Int { return i }
        if let n = raw[key] as? NSNumber { return n.intValue }
        return nil
    }

    func optBool(_ key: String) -> Bool? {
        if raw[key] is NSNull || raw[key] == nil { return nil }
        if let b = raw[key] as? Bool { return b }
        if let n = raw[key] as? NSNumber { return n.boolValue }
        return nil
    }

    func stringArray(_ key: String) -> [String] {
        (raw[key] as? [String]) ?? []
    }

    func optStringArray(_ key: String) -> [String]? {
        raw[key] as? [String]
    }
}

private func emitSuccess<T: Encodable>(command: String, data: T) -> Never {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let out = (try? encoder.encode(SuccessEnvelope(command: command, data: data))) ?? Data("{\"ok\":true}".utf8)
    FileHandle.standardOutput.write(out)
    FileHandle.standardOutput.write(Data("\n".utf8))
    Foundation.exit(0)
}

private func emitFailure(command: String, error: Error) -> Never {
    let pttErr: PTTError
    if let known = error as? PTTError {
        pttErr = known
    } else {
        pttErr = PTTError.io(error.localizedDescription)
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let env = ErrorEnvelope(
        command: command,
        error: ErrorBody(code: pttErr.code.rawValue, message: pttErr.message)
    )
    if let out = try? encoder.encode(env) {
        FileHandle.standardOutput.write(out)
        FileHandle.standardOutput.write(Data("\n".utf8))
    }
    Foundation.exit(1)
}

private struct BatchWrapper: Decodable {
    let entries: [WorkBatchItemInput]
}

@main
struct PTTCommandLineMain {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        var vaultPath: String?
        var nowISO: String?
        var jsonPayload: String?
        var positionals: [String] = []

        var idx = 0
        while idx < args.count {
            let arg = args[idx]
            switch arg {
            case "--vault":
                if idx + 1 < args.count {
                    vaultPath = args[idx + 1]
                    idx += 2
                } else {
                    emitFailure(command: "cli.parse", error: PTTError.validation("Missing value for --vault."))
                }
            case "--now":
                if idx + 1 < args.count {
                    nowISO = args[idx + 1]
                    idx += 2
                } else {
                    emitFailure(command: "cli.parse", error: PTTError.validation("Missing value for --now."))
                }
            case "--json":
                if idx + 1 < args.count {
                    jsonPayload = args[idx + 1]
                    idx += 2
                } else {
                    emitFailure(command: "cli.parse", error: PTTError.validation("Missing value for --json."))
                }
            default:
                positionals.append(arg)
                idx += 1
            }
        }

        guard let vaultPath, positionals.count >= 2 else {
            emitFailure(
                command: "cli.parse",
                error: PTTError.validation("Usage: ptt-cli --vault <dir> [--now <ISO-8601>] <domain> <action> [--json '<payload>']")
            )
        }

        let domain = positionals[0]
        let action = positionals[1]
        let commandID = "\(domain).\(action)"

        do {
            let nowDate: Date
            if let nowISO {
                nowDate = try PTTDateCodec.parseISO8601UTC(nowISO)
            } else {
                nowDate = Date()
            }
            let bag = try JSONBag(jsonString: jsonPayload)
            let container = try PTTContainer(vaultURL: URL(fileURLWithPath: vaultPath))

            switch (domain, action) {
            case ("vault", "init"):
                let res = try container.storage.initializeVault()
                emitSuccess(command: commandID, data: res)

            case ("vault", "backup"):
                let outDir = URL(fileURLWithPath: try bag.reqString("output_dir"))
                let res = try container.storage.exportBackup(to: outDir, now: nowDate)
                emitSuccess(command: commandID, data: res)

            case ("vault", "restore"):
                let inDir = URL(fileURLWithPath: try bag.reqString("input_dir"))
                let res = try container.storage.restoreBackup(from: inDir)
                emitSuccess(command: commandID, data: res)

            case ("vault", "export-csv"):
                let outDir = URL(fileURLWithPath: try bag.reqString("output_dir"))
                let res = try container.storage.exportCSV(to: outDir)
                emitSuccess(command: commandID, data: res)

            case ("cycle", "upsert"):
                let cyc = try container.goals.upsertCycle(
                    id: bag.optString("id"),
                    label: try bag.reqString("label"),
                    startYear: try bag.reqInt("start_year"),
                    startMonth: bag.optInt("start_month") ?? 1,
                    isActive: bag.optBool("is_active") ?? true
                )
                emitSuccess(command: commandID, data: ["cycle": cyc])

            case ("cycle", "list"):
                let list = try container.goals.listCycles()
                emitSuccess(command: commandID, data: ["cycles": list])

            case ("category", "create"):
                let cat = try container.workLedger.createCategory(
                    name: try bag.reqString("name"),
                    sortOrder: bag.optInt("sort_order")
                )
                emitSuccess(command: commandID, data: ["category": cat])

            case ("category", "update"):
                let cat = try container.workLedger.updateCategory(
                    id: try bag.reqString("id"),
                    name: bag.optString("name"),
                    sortOrder: bag.optInt("sort_order")
                )
                emitSuccess(command: commandID, data: ["category": cat])

            case ("category", "archive"):
                let cat = try container.workLedger.archiveCategory(id: try bag.reqString("id"))
                emitSuccess(command: commandID, data: ["category": cat])

            case ("category", "list"):
                let cats = try container.workLedger.listCategories(
                    includeArchived: bag.optBool("include_archived") ?? false
                )
                emitSuccess(command: commandID, data: ["categories": cats])

            case ("unplanned-subtype", "create"):
                let sub = try container.goals.createUnplannedSubtype(name: try bag.reqString("name"))
                emitSuccess(command: commandID, data: ["unplanned_subtype": sub])

            case ("unplanned-subtype", "update"):
                let sub = try container.goals.updateUnplannedSubtype(
                    id: try bag.reqString("id"),
                    name: try bag.reqString("name")
                )
                emitSuccess(command: commandID, data: ["unplanned_subtype": sub])

            case ("unplanned-subtype", "archive"):
                let sub = try container.goals.archiveUnplannedSubtype(id: try bag.reqString("id"))
                emitSuccess(command: commandID, data: ["unplanned_subtype": sub])

            case ("unplanned-subtype", "list"):
                let subs = try container.goals.listUnplannedSubtypes(
                    includeArchived: bag.optBool("include_archived") ?? false
                )
                emitSuccess(command: commandID, data: ["unplanned_subtypes": subs])

            case ("goal", "create"):
                let goal = try container.goals.createGoal(
                    cycleID: try bag.reqString("cycle_id"),
                    title: try bag.reqString("title"),
                    description: bag.optString("description") ?? "",
                    goalKind: try bag.reqString("goal_kind"),
                    healthStatus: bag.optString("health_status") ?? "on_track",
                    priority: bag.optInt("priority") ?? 1,
                    originChallengeID: bag.optString("origin_challenge_id"),
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ["goal": goal])

            case ("goal", "revise"):
                struct ReviseResp: Encodable {
                    let goal: GoalRecord
                    let revision: GoalRevisionRecord
                }
                let (goal, rev) = try container.goals.reviseGoal(
                    id: try bag.reqString("id"),
                    title: bag.optString("title"),
                    description: bag.optString("description"),
                    healthStatus: bag.optString("health_status"),
                    priority: bag.optInt("priority"),
                    changeSummary: try bag.reqString("change_summary"),
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ReviseResp(goal: goal, revision: rev))

            case ("goal", "add-milestone"):
                let ms = try container.goals.addMilestone(
                    goalID: try bag.reqString("goal_id"),
                    title: try bag.reqString("title")
                )
                emitSuccess(command: commandID, data: ["milestone": ms])

            case ("goal", "toggle-milestone"):
                let ms = try container.goals.toggleMilestone(
                    milestoneID: try bag.reqString("milestone_id"),
                    isCompleted: bag.optBool("is_completed") ?? true,
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ["milestone": ms])

            case ("goal", "list"):
                let list = try container.goals.listGoals(cycleID: bag.optString("cycle_id"))
                emitSuccess(command: commandID, data: ["goals": list])

            case ("goal", "import-preview"):
                let fileURL = URL(fileURLWithPath: try bag.reqString("file_path"))
                let preview = try container.goalImporter.previewImport(
                    fileURL: fileURL,
                    cycleID: bag.optString("cycle_id")
                )
                emitSuccess(command: commandID, data: preview)

            case ("goal", "import-apply"):
                struct ApplyPayload: Decodable {
                    let cycle_id: String?
                    let create_suggested_cycle: Bool?
                    let suggested_cycle: SuggestedCycleInfo?
                    let candidates: [GoalImportCandidate]
                }
                guard let rawStr = jsonPayload, let rawData = rawStr.data(using: .utf8),
                      let parsed = try? JSONDecoder().decode(ApplyPayload.self, from: rawData)
                else {
                    throw PTTError.validation("Invalid goal.import-apply JSON payload; 'candidates' array is required.")
                }
                let applied = try container.goalImporter.applyImport(
                    cycleID: parsed.cycle_id,
                    createSuggestedCycle: parsed.create_suggested_cycle ?? false,
                    suggestedCycle: parsed.suggested_cycle,
                    candidates: parsed.candidates,
                    now: nowDate
                )
                emitSuccess(command: commandID, data: applied)

            case ("work", "log"):
                struct WorkLogResp: Encodable {
                    let work_entry: WorkEntryRecord
                    let elapsed_ms: Double
                }
                let (entry, elapsedMs) = try container.workLedger.logWork(
                    title: try bag.reqString("title"),
                    captureMode: bag.optString("capture_mode") ?? "quick_log",
                    primaryCategoryID: try bag.reqString("primary_category_id"),
                    unplannedSubtypeID: bag.optString("unplanned_subtype_id"),
                    durationMinutes: try bag.reqInt("duration_minutes"),
                    occurredDate: try bag.reqString("occurred_date"),
                    startedAt: bag.optString("started_at"),
                    endedAt: bag.optString("ended_at"),
                    goalIDs: bag.stringArray("goal_ids"),
                    notesMD: bag.optString("notes_md") ?? "",
                    externalURLs: bag.stringArray("external_urls"),
                    attachmentPaths: bag.stringArray("attachment_paths"),
                    excludeFromExport: bag.optBool("exclude_from_export") ?? false,
                    now: nowDate
                )
                emitSuccess(command: commandID, data: WorkLogResp(work_entry: entry, elapsed_ms: elapsedMs))

            case ("work", "batch-log"):
                let entries: [WorkBatchItemInput]
                if let inputPath = bag.optString("input_json_path") {
                    let fileData = try Data(contentsOf: URL(fileURLWithPath: inputPath))
                    entries = try JSONDecoder().decode(BatchWrapper.self, from: fileData).entries
                } else if let rawData = jsonPayload?.data(using: .utf8) {
                    entries = try JSONDecoder().decode(BatchWrapper.self, from: rawData).entries
                } else {
                    throw PTTError.validation("work batch-log requires input_json_path or inline entries.")
                }
                let count = try container.workLedger.batchLogWork(entries: entries, now: nowDate)
                emitSuccess(command: commandID, data: ["inserted_count": count])

            case ("work", "update"):
                let unpOverride: String?? = bag.raw.keys.contains("unplanned_subtype_id")
                    ? .some(bag.optString("unplanned_subtype_id"))
                    : nil
                let updated = try container.workLedger.updateWork(
                    id: try bag.reqString("id"),
                    title: bag.optString("title"),
                    primaryCategoryID: bag.optString("primary_category_id"),
                    unplannedSubtypeID: unpOverride,
                    durationMinutes: bag.optInt("duration_minutes"),
                    occurredDate: bag.optString("occurred_date"),
                    goalIDs: bag.optStringArray("goal_ids"),
                    notesMD: bag.optString("notes_md"),
                    externalURLs: bag.optStringArray("external_urls"),
                    excludeFromExport: bag.optBool("exclude_from_export"),
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ["work_entry": updated])

            case ("work", "list"):
                let list = try container.workLedger.listWork(
                    startDate: bag.optString("start_date"),
                    endDate: bag.optString("end_date")
                )
                emitSuccess(command: commandID, data: ["work_entries": list])

            case ("timer", "start"):
                struct TimerStartResp: Encodable {
                    let timer_state: ActiveTimerStateRecord
                    let auto_saved_entry: ExplicitNullable<WorkEntryRecord>
                }
                let (state, autoSaved) = try container.liveTimer.start(
                    title: try bag.reqString("title"),
                    primaryCategoryID: try bag.reqString("primary_category_id"),
                    goalIDs: bag.stringArray("goal_ids"),
                    now: nowDate
                )
                emitSuccess(command: commandID, data: TimerStartResp(timer_state: state, auto_saved_entry: ExplicitNullable(autoSaved)))

            case ("timer", "status"):
                let state = try container.liveTimer.status()
                emitSuccess(command: commandID, data: ["timer_state": state])

            case ("timer", "simulate-idle-wake"):
                let state = try container.liveTimer.simulateIdleWake(
                    idleSeconds: try bag.reqInt("idle_seconds"),
                    idleThresholdSeconds: bag.optInt("idle_threshold_seconds") ?? LiveTimerService.defaultIdleThresholdSeconds,
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ["timer_state": state])

            case ("timer", "resolve-idle"):
                struct TimerResolveResp: Encodable {
                    let timer_state: ActiveTimerStateRecord
                    let saved_entry: ExplicitNullable<WorkEntryRecord>
                }
                let (state, saved) = try container.liveTimer.resolveIdle(
                    action: try bag.reqString("action"),
                    notesMD: bag.optString("notes_md") ?? "",
                    now: nowDate
                )
                emitSuccess(command: commandID, data: TimerResolveResp(timer_state: state, saved_entry: ExplicitNullable(saved)))

            case ("timer", "stop"):
                struct TimerStopResp: Encodable {
                    let timer_state: ActiveTimerStateRecord
                    let saved_entry: WorkEntryRecord
                }
                let (state, saved) = try container.liveTimer.stop(
                    notesMD: bag.optString("notes_md") ?? "",
                    now: nowDate
                )
                emitSuccess(command: commandID, data: TimerStopResp(timer_state: state, saved_entry: saved))

            case ("challenge", "log"):
                let chal = try container.challenges.logChallenge(
                    title: try bag.reqString("title"),
                    dimension: try bag.reqString("dimension"),
                    occurredDate: try bag.reqString("occurred_date"),
                    customTag: bag.optString("custom_tag"),
                    notesMD: bag.optString("notes_md") ?? "",
                    blockedMinutes: bag.optInt("blocked_minutes"),
                    severity: bag.optString("severity"),
                    recurrenceKey: bag.optString("recurrence_key"),
                    workEntryID: bag.optString("work_entry_id"),
                    goalIDs: bag.stringArray("goal_ids"),
                    attachmentPaths: bag.stringArray("attachment_paths"),
                    excludeFromExport: bag.optBool("exclude_from_export") ?? false,
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ["challenge": chal])

            case ("challenge", "promote-to-goal"):
                let res = try container.challenges.promoteToGoal(
                    challengeID: try bag.reqString("challenge_id"),
                    cycleID: bag.optString("cycle_id"),
                    targetGoalID: bag.optString("target_goal_id"),
                    title: bag.optString("title"),
                    now: nowDate
                )
                emitSuccess(command: commandID, data: res)

            case ("challenge", "list"):
                struct ChalListResp: Encodable {
                    let challenges: [ChallengeRecord]
                    let recurrence_groups: [ChallengeRecurrenceGroup]
                }
                let (chals, groups) = try container.challenges.listChallenges(
                    startDate: bag.optString("start_date"),
                    endDate: bag.optString("end_date"),
                    includePrivate: bag.optBool("include_private") ?? true
                )
                emitSuccess(command: commandID, data: ChalListResp(challenges: chals, recurrence_groups: groups))

            case ("feedback", "log"):
                var parsedLinks: [FeedbackLinkSpec] = []
                if let rawLinks = bag.raw["links"] as? [[String: Any]] {
                    for rl in rawLinks {
                        guard let tType = rl["target_type"] as? String,
                              let tID = rl["target_id"] as? String
                        else {
                            throw PTTError.validation("Each feedback link requires target_type and target_id.")
                        }
                        parsedLinks.append(FeedbackLinkSpec(target_type: tType, target_id: tID))
                    }
                }
                let fb = try container.feedback.logFeedback(
                    sourceName: try bag.reqString("source_name"),
                    sourceRole: try bag.reqString("source_role"),
                    receivedDate: try bag.reqString("received_date"),
                    notesMD: try bag.reqString("notes_md"),
                    links: parsedLinks,
                    externalURLs: bag.stringArray("external_urls"),
                    attachmentPaths: bag.stringArray("attachment_paths"),
                    excludeFromExport: bag.optBool("exclude_from_export") ?? false,
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ["feedback_entry": fb])

            case ("feedback", "list"):
                let list = try container.feedback.listFeedback(
                    startDate: bag.optString("start_date"),
                    endDate: bag.optString("end_date"),
                    includePrivate: bag.optBool("include_private") ?? true
                )
                emitSuccess(command: commandID, data: ["feedback_entries": list])

            case ("reflection", "save"):
                var pairs: [PromptAndResponse] = []
                if let rawPairs = bag.raw["prompts_and_responses"] as? [[String: Any]] {
                    for rp in rawPairs {
                        let p = (rp["prompt"] as? String) ?? ""
                        let r = (rp["response"] as? String) ?? ""
                        pairs.append(PromptAndResponse(prompt: p, response: r))
                    }
                }
                let rec = try container.reports.saveReflection(
                    cycleID: try bag.reqString("cycle_id"),
                    horizon: try bag.reqString("horizon"),
                    periodStart: try bag.reqString("period_start"),
                    periodEnd: try bag.reqString("period_end"),
                    promptsAndResponses: pairs,
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ["reflection_checkin": rec])

            case ("reflection", "get"):
                let rec = try container.reports.getReflection(
                    cycleID: try bag.reqString("cycle_id"),
                    horizon: try bag.reqString("horizon"),
                    periodStart: try bag.reqString("period_start"),
                    periodEnd: try bag.reqString("period_end")
                )
                emitSuccess(command: commandID, data: ["reflection_checkin": ExplicitNullable(rec)])

            case ("coach", "configure"):
                let cfg = try container.coaching.configure(
                    mode: try bag.reqString("mode"),
                    endpoint: bag.optString("endpoint"),
                    modelName: bag.optString("model_name")
                )
                emitSuccess(command: commandID, data: ["config": cfg])

            case ("coach", "generate-draft"):
                let draft = try container.coaching.generateDraft(
                    horizon: try bag.reqString("horizon"),
                    periodStart: try bag.reqString("period_start"),
                    periodEnd: try bag.reqString("period_end"),
                    audienceScope: try bag.reqString("audience_scope"),
                    now: nowDate
                )
                emitSuccess(command: commandID, data: ["draft": draft])

            case ("coach", "list-drafts"):
                let drafts = try container.coaching.listDrafts()
                emitSuccess(command: commandID, data: ["drafts": drafts])

            case ("report", "summary"):
                struct SummaryResp: Encodable {
                    let summary: ReportSummaryRecord
                    let elapsed_ms: Double
                }
                let (summary, elapsedMs) = try container.reports.generateSummary(
                    cycleID: try bag.reqString("cycle_id"),
                    horizon: try bag.reqString("horizon"),
                    periodStart: bag.optString("period_start"),
                    periodEnd: bag.optString("period_end"),
                    quarter: bag.optInt("quarter"),
                    viewMode: bag.optString("view_mode") ?? "full_vault",
                    includeUnlistedReconciliationLine: bag.optBool("include_unlisted_reconciliation_line") ?? true,
                    comparePeriodStart: bag.optString("compare_period_start"),
                    comparePeriodEnd: bag.optString("compare_period_end")
                )
                emitSuccess(command: commandID, data: SummaryResp(summary: summary, elapsed_ms: elapsedMs))

            case ("report", "export"):
                let exp = try container.reports.exportReport(
                    cycleID: try bag.reqString("cycle_id"),
                    horizon: try bag.reqString("horizon"),
                    periodStart: bag.optString("period_start"),
                    periodEnd: bag.optString("period_end"),
                    quarter: bag.optInt("quarter"),
                    viewMode: bag.optString("view_mode") ?? "redacted_export",
                    includeUnlistedReconciliationLine: bag.optBool("include_unlisted_reconciliation_line") ?? true,
                    comparePeriodStart: bag.optString("compare_period_start"),
                    comparePeriodEnd: bag.optString("compare_period_end"),
                    format: try bag.reqString("format"),
                    outputPath: try bag.reqString("output_path")
                )
                emitSuccess(command: commandID, data: exp)

            default:
                throw PTTError.validation("Unknown command '\(commandID)'.")
            }
        } catch {
            emitFailure(command: commandID, error: error)
        }
    }
}
