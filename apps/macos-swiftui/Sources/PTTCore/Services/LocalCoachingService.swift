import Foundation

public final class LocalCoachingService: @unchecked Sendable {
    private static let settingsKey = "local_coaching_config"
    private static let allowedModes: Set<String> = ["disabled", "ollama_loopback", "apple_foundation_models"]
    private static let allowedLoopbackHosts: Set<String> = ["127.0.0.1", "::1", "[::1]", "localhost"]
    private static let allowedAudienceScopes: Set<String> = ["personal_coaching", "redacted_export"]

    private let storage: VaultStorage
    private let workLedger: WorkLedgerService
    private let challengeService: ChallengeService
    private let feedbackService: FeedbackService

    public init(
        storage: VaultStorage,
        workLedger: WorkLedgerService,
        challengeService: ChallengeService,
        feedbackService: FeedbackService
    ) {
        self.storage = storage
        self.workLedger = workLedger
        self.challengeService = challengeService
        self.feedbackService = feedbackService
    }

    public func getConfig() throws -> CoachingConfigRecord {
        let rows = try storage.db.query(
            "SELECT value_json FROM vault_settings WHERE key = ?;",
            [.text(Self.settingsKey)]
        )
        guard let jsonStr = rows.first?["value_json"]?.stringValue,
              let decoded = try? JSONDecoder().decode(CoachingConfigRecord.self, from: Data(jsonStr.utf8))
        else {
            return CoachingConfigRecord(mode: "disabled", endpoint: nil, model_name: nil)
        }
        return decoded
    }

    public func configure(
        mode: String,
        endpoint: String? = nil,
        modelName: String? = nil
    ) throws -> CoachingConfigRecord {
        guard Self.allowedModes.contains(mode) else {
            throw PTTError.validation("Unsupported coaching mode '\(mode)'. Expected disabled, ollama_loopback, or apple_foundation_models.")
        }

        var validatedEndpoint: String?
        if mode == "ollama_loopback" {
            let raw = (endpoint ?? "http://127.0.0.1:11434").trimmingCharacters(in: .whitespacesAndNewlines)
            try Self.validateLoopbackEndpoint(raw)
            validatedEndpoint = raw
        }

        let config = CoachingConfigRecord(
            mode: mode,
            endpoint: validatedEndpoint,
            model_name: modelName ?? (mode == "ollama_loopback" ? "llama3.2" : (mode == "apple_foundation_models" ? "apple-on-device" : nil))
        )
        let encoded = String(data: try JSONEncoder().encode(config), encoding: .utf8) ?? "{}"
        try storage.db.execute(
            """
            INSERT INTO vault_settings (key, value_json) VALUES (?, ?)
            ON CONFLICT(key) DO UPDATE SET value_json = excluded.value_json;
            """,
            [.text(Self.settingsKey), .text(encoded)]
        )
        return config
    }

    public static func validateLoopbackEndpoint(_ rawURL: String) throws {
        guard let comps = URLComponents(string: rawURL),
              let scheme = comps.scheme?.lowercased(),
              (scheme == "http" || scheme == "https"),
              let host = comps.host?.lowercased(),
              !host.isEmpty
        else {
            throw PTTError.privacyEndpoint("Invalid loopback endpoint URL '\(rawURL)'.")
        }
        guard allowedLoopbackHosts.contains(host) else {
            throw PTTError.privacyEndpoint(
                "Non-loopback coaching host '\(host)' is prohibited by local-first privacy policy; only 127.0.0.1, ::1, or localhost are permitted."
            )
        }
    }

    public func generateDraft(
        horizon: String,
        periodStart: String,
        periodEnd: String,
        audienceScope: String,
        now: Date = Date()
    ) throws -> AIDraftSuggestionRecord {
        guard Self.allowedAudienceScopes.contains(audienceScope) else {
            throw PTTError.validation("Invalid audience_scope '\(audienceScope)'.")
        }
        try PTTDateCodec.validateYMD(periodStart, fieldName: "period_start")
        try PTTDateCodec.validateYMD(periodEnd, fieldName: "period_end")

        let config = try getConfig()
        guard config.mode != "disabled" else {
            throw PTTError.validation("Local coaching provider is disabled; configure ollama_loopback or apple_foundation_models first.")
        }

        let includePrivate = (audienceScope == "personal_coaching")
        let allEntries = try workLedger.listWork(startDate: periodStart, endDate: periodEnd)
        let scopedEntries = includePrivate ? allEntries : allEntries.filter { !$0.exclude_from_export }
        let (scopedChallenges, _) = try challengeService.listChallenges(
            startDate: periodStart,
            endDate: periodEnd,
            includePrivate: includePrivate
        )
        let scopedFeedback = try feedbackService.listFeedback(
            startDate: periodStart,
            endDate: periodEnd,
            includePrivate: includePrivate
        )

        let prompt = Self.buildPrompt(
            horizon: horizon,
            periodStart: periodStart,
            periodEnd: periodEnd,
            audienceScope: audienceScope,
            entries: scopedEntries,
            challenges: scopedChallenges,
            feedback: scopedFeedback
        )

        let draftMarkdown: String
        let modelLabel = config.model_name ?? config.mode

        switch config.mode {
        case "ollama_loopback":
            let endpoint = config.endpoint ?? "http://127.0.0.1:11434"
            try Self.validateLoopbackEndpoint(endpoint)
            draftMarkdown = try invokeLoopbackOllama(endpoint: endpoint, model: modelLabel, prompt: prompt)
        case "apple_foundation_models":
            draftMarkdown = synthesizeOnDeviceFallbackDraft(
                horizon: horizon,
                periodStart: periodStart,
                periodEnd: periodEnd,
                entries: scopedEntries,
                challenges: scopedChallenges
            )
        default:
            throw PTTError.validation("Unsupported coaching mode '\(config.mode)'.")
        }

        let draftID = "drft_\(UUID().uuidString.lowercased())"
        let nowISO = PTTDateCodec.formatISO8601UTC(now)

        try storage.db.execute(
            """
            INSERT INTO ai_draft_suggestions (id, horizon, period_start, period_end, audience_scope, provider_id, model_name, draft_markdown, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
            """,
            [
                .text(draftID),
                .text(horizon),
                .text(periodStart),
                .text(periodEnd),
                .text(audienceScope),
                .text(config.mode),
                .text(modelLabel),
                .text(draftMarkdown),
                .text(nowISO),
            ]
        )

        return AIDraftSuggestionRecord(
            id: draftID,
            horizon: horizon,
            period_start: periodStart,
            period_end: periodEnd,
            audience_scope: audienceScope,
            provider_id: config.mode,
            model_name: modelLabel,
            draft_markdown: draftMarkdown,
            badge: "LOCAL_AI_DRAFT_UNREVIEWED",
            created_at: nowISO
        )
    }

    public func listDrafts() throws -> [AIDraftSuggestionRecord] {
        let rows = try storage.db.query("SELECT * FROM ai_draft_suggestions ORDER BY created_at DESC, id ASC;")
        return rows.map { row in
            AIDraftSuggestionRecord(
                id: row["id"]?.stringValue ?? "",
                horizon: row["horizon"]?.stringValue ?? "weekly",
                period_start: row["period_start"]?.stringValue ?? "",
                period_end: row["period_end"]?.stringValue ?? "",
                audience_scope: row["audience_scope"]?.stringValue ?? "redacted_export",
                provider_id: row["provider_id"]?.stringValue ?? "",
                model_name: row["model_name"]?.stringValue ?? "",
                draft_markdown: row["draft_markdown"]?.stringValue ?? "",
                badge: "LOCAL_AI_DRAFT_UNREVIEWED",
                created_at: row["created_at"]?.stringValue ?? ""
            )
        }
    }

    private static func buildPrompt(
        horizon: String,
        periodStart: String,
        periodEnd: String,
        audienceScope: String,
        entries: [WorkEntryRecord],
        challenges: [ChallengeRecord],
        feedback: [FeedbackEntryRecord]
    ) -> String {
        var lines: [String] = [
            "Synthesize a concise \(horizon) coaching/review draft (\(periodStart)..\(periodEnd), scope=\(audienceScope)).",
            "Work Items:",
        ]
        for e in entries {
            lines.append("- [\(e.occurred_date)] \(e.title) (\(e.duration_minutes)m) \(e.notes_md)")
        }
        if !challenges.isEmpty {
            lines.append("Challenges:")
            for c in challenges {
                lines.append("- [\(c.dimension)] \(c.title) \(c.notes_md)")
            }
        }
        if !feedback.isEmpty {
            lines.append("Feedback:")
            for f in feedback {
                lines.append("- [\(f.source_role)] \(f.source_name): \(f.notes_md)")
            }
        }
        return lines.joined(separator: "\n")
    }

    private func invokeLoopbackOllama(endpoint: String, model: String, prompt: String) throws -> String {
        let trimmedBase = endpoint.hasSuffix("/") ? String(endpoint.dropLast()) : endpoint
        let targetString = trimmedBase.hasSuffix("/api/generate") ? trimmedBase : "\(trimmedBase)/api/generate"
        guard let url = URL(string: targetString) else {
            throw PTTError.privacyEndpoint("Invalid loopback Ollama URL '\(targetString)'.")
        }

        var request = URLRequest(url: url, timeoutInterval: 15.0)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let reqPayload: [String: Any] = [
            "model": model,
            "prompt": prompt,
            "stream": false,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: reqPayload)

        let session = URLSession(configuration: .ephemeral)
        nonisolated(unsafe) var capturedData: Data?
        nonisolated(unsafe) var capturedError: Error?
        nonisolated(unsafe) var statusCode: Int = 0
        let sem = DispatchSemaphore(value: 0)

        let task = session.dataTask(with: request) { data, response, err in
            capturedData = data
            capturedError = err
            statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            sem.signal()
        }
        task.resume()
        _ = sem.wait(timeout: .now() + 15.0)

        if let capturedError {
            throw PTTError.io("Loopback Ollama request failed: \(capturedError.localizedDescription)")
        }
        guard (200...299).contains(statusCode), let data = capturedData else {
            throw PTTError.io("Loopback Ollama returned HTTP \(statusCode).")
        }
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let text = json["response"] as? String {
            return text
        }
        return String(data: data, encoding: .utf8) ?? ""
    }

    private func synthesizeOnDeviceFallbackDraft(
        horizon: String,
        periodStart: String,
        periodEnd: String,
        entries: [WorkEntryRecord],
        challenges: [ChallengeRecord]
    ) -> String {
        let totalMins = entries.reduce(0) { $0 + $1.duration_minutes }
        return "### On-Device Draft (\(horizon): \(periodStart) – \(periodEnd))\n- Logged **\(entries.count)** item(s) totaling **\(totalMins)m** across the period, with **\(challenges.count)** documented challenge(s)."
    }
}
