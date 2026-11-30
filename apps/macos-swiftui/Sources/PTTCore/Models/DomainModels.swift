import Foundation

public struct QuarterWindow: Codable, Sendable, Equatable, Identifiable {
    public var id: Int { quarter }
    public let quarter: Int
    public let label: String
    public let start_date: String
    public let end_date: String

    public init(quarter: Int, label: String, start_date: String, end_date: String) {
        self.quarter = quarter
        self.label = label
        self.start_date = start_date
        self.end_date = end_date
    }
}

public struct PerformanceCycleRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let label: String
    public let start_year: Int
    public let start_month: Int
    public let start_date: String
    public let end_date: String
    public let is_active: Bool
    public let quarters: [QuarterWindow]

    public init(
        id: String,
        label: String,
        start_year: Int,
        start_month: Int,
        start_date: String,
        end_date: String,
        is_active: Bool,
        quarters: [QuarterWindow]
    ) {
        self.id = id
        self.label = label
        self.start_year = start_year
        self.start_month = start_month
        self.start_date = start_date
        self.end_date = end_date
        self.is_active = is_active
        self.quarters = quarters
    }
}

public struct CategoryRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let slug: String
    public let is_default: Bool
    public let is_archived: Bool
    public let sort_order: Int

    public init(
        id: String,
        name: String,
        slug: String,
        is_default: Bool,
        is_archived: Bool,
        sort_order: Int
    ) {
        self.id = id
        self.name = name
        self.slug = slug
        self.is_default = is_default
        self.is_archived = is_archived
        self.sort_order = sort_order
    }
}

public struct UnplannedSubtypeRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let slug: String
    public let is_default: Bool
    public let is_archived: Bool

    public init(id: String, name: String, slug: String, is_default: Bool, is_archived: Bool) {
        self.id = id
        self.name = name
        self.slug = slug
        self.is_default = is_default
        self.is_archived = is_archived
    }
}

public struct GoalMilestoneRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let goal_id: String
    public let title: String
    public let is_completed: Bool
    public let completed_at: String?

    public init(id: String, goal_id: String, title: String, is_completed: Bool, completed_at: String?) {
        self.id = id
        self.goal_id = goal_id
        self.title = title
        self.is_completed = is_completed
        self.completed_at = completed_at
    }
}

public struct GoalSnapshot: Codable, Sendable, Equatable {
    public let title: String
    public let description: String
    public let goal_kind: String
    public let health_status: String
    public let priority: Int

    public init(title: String, description: String, goal_kind: String, health_status: String, priority: Int) {
        self.title = title
        self.description = description
        self.goal_kind = goal_kind
        self.health_status = health_status
        self.priority = priority
    }
}

public struct GoalRevisionRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let goal_id: String
    public let revision_number: Int
    public let previous_snapshot: GoalSnapshot
    public let change_summary: String
    public let changed_at: String

    public init(
        id: String,
        goal_id: String,
        revision_number: Int,
        previous_snapshot: GoalSnapshot,
        change_summary: String,
        changed_at: String
    ) {
        self.id = id
        self.goal_id = goal_id
        self.revision_number = revision_number
        self.previous_snapshot = previous_snapshot
        self.change_summary = change_summary
        self.changed_at = changed_at
    }
}

public struct GoalRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let cycle_id: String
    public let title: String
    public let description: String
    public let goal_kind: String
    public let health_status: String
    public let priority: Int
    public let origin_challenge_id: String?
    public let created_at: String
    public let updated_at: String
    public let revisions: [GoalRevisionRecord]
    public let milestones: [GoalMilestoneRecord]

    public init(
        id: String,
        cycle_id: String,
        title: String,
        description: String,
        goal_kind: String,
        health_status: String,
        priority: Int,
        origin_challenge_id: String?,
        created_at: String,
        updated_at: String,
        revisions: [GoalRevisionRecord],
        milestones: [GoalMilestoneRecord]
    ) {
        self.id = id
        self.cycle_id = cycle_id
        self.title = title
        self.description = description
        self.goal_kind = goal_kind
        self.health_status = health_status
        self.priority = priority
        self.origin_challenge_id = origin_challenge_id
        self.created_at = created_at
        self.updated_at = updated_at
        self.revisions = revisions
        self.milestones = milestones
    }
}

public struct AttachmentRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let owner_type: String
    public let owner_id: String
    public let original_filename: String
    public let vault_rel_path: String
    public let mime_type: String
    public let byte_size: Int
    public let sha256_hex: String
    public let created_at: String

    public init(
        id: String,
        owner_type: String,
        owner_id: String,
        original_filename: String,
        vault_rel_path: String,
        mime_type: String,
        byte_size: Int,
        sha256_hex: String,
        created_at: String
    ) {
        self.id = id
        self.owner_type = owner_type
        self.owner_id = owner_id
        self.original_filename = original_filename
        self.vault_rel_path = vault_rel_path
        self.mime_type = mime_type
        self.byte_size = byte_size
        self.sha256_hex = sha256_hex
        self.created_at = created_at
    }
}

public struct WorkEntryRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let notes_md: String
    public let capture_mode: String
    public let primary_category_id: String
    public let unplanned_subtype_id: String?
    public let duration_minutes: Int
    public let occurred_date: String
    public let started_at: String?
    public let ended_at: String?
    public let external_urls: [String]
    public let goal_ids: [String]
    public let attachments: [AttachmentRecord]
    public let exclude_from_export: Bool
    public let created_at: String
    public let updated_at: String

    public init(
        id: String,
        title: String,
        notes_md: String,
        capture_mode: String,
        primary_category_id: String,
        unplanned_subtype_id: String?,
        duration_minutes: Int,
        occurred_date: String,
        started_at: String?,
        ended_at: String?,
        external_urls: [String],
        goal_ids: [String],
        attachments: [AttachmentRecord],
        exclude_from_export: Bool,
        created_at: String,
        updated_at: String
    ) {
        self.id = id
        self.title = title
        self.notes_md = notes_md
        self.capture_mode = capture_mode
        self.primary_category_id = primary_category_id
        self.unplanned_subtype_id = unplanned_subtype_id
        self.duration_minutes = duration_minutes
        self.occurred_date = occurred_date
        self.started_at = started_at
        self.ended_at = ended_at
        self.external_urls = external_urls
        self.goal_ids = goal_ids
        self.attachments = attachments
        self.exclude_from_export = exclude_from_export
        self.created_at = created_at
        self.updated_at = updated_at
    }
}

public struct ActiveTimerStateRecord: Codable, Sendable, Equatable {
    public let state: String
    public let title: String?
    public let primary_category_id: String?
    public let goal_ids: [String]
    public let started_at: String?
    public let accumulated_active_seconds: Int
    public let idle_started_at: String?
    public let detected_idle_seconds: Int

    public init(
        state: String,
        title: String? = nil,
        primary_category_id: String? = nil,
        goal_ids: [String] = [],
        started_at: String? = nil,
        accumulated_active_seconds: Int = 0,
        idle_started_at: String? = nil,
        detected_idle_seconds: Int = 0
    ) {
        self.state = state
        self.title = title
        self.primary_category_id = primary_category_id
        self.goal_ids = goal_ids
        self.started_at = started_at
        self.accumulated_active_seconds = accumulated_active_seconds
        self.idle_started_at = idle_started_at
        self.detected_idle_seconds = detected_idle_seconds
    }

    public static let idle = ActiveTimerStateRecord(state: "IDLE")
}

public struct ChallengeRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let dimension: String
    public let custom_tag: String?
    public let notes_md: String
    public let blocked_minutes: Int?
    public let severity: String?
    public let recurrence_key: String?
    public let occurred_date: String
    public let work_entry_id: String?
    public let goal_ids: [String]
    public let attachments: [AttachmentRecord]
    public let exclude_from_export: Bool
    public let created_at: String

    public init(
        id: String,
        title: String,
        dimension: String,
        custom_tag: String?,
        notes_md: String,
        blocked_minutes: Int?,
        severity: String?,
        recurrence_key: String?,
        occurred_date: String,
        work_entry_id: String?,
        goal_ids: [String],
        attachments: [AttachmentRecord],
        exclude_from_export: Bool,
        created_at: String
    ) {
        self.id = id
        self.title = title
        self.dimension = dimension
        self.custom_tag = custom_tag
        self.notes_md = notes_md
        self.blocked_minutes = blocked_minutes
        self.severity = severity
        self.recurrence_key = recurrence_key
        self.occurred_date = occurred_date
        self.work_entry_id = work_entry_id
        self.goal_ids = goal_ids
        self.attachments = attachments
        self.exclude_from_export = exclude_from_export
        self.created_at = created_at
    }
}

public struct ChallengeRecurrenceGroup: Codable, Sendable, Equatable {
    public let recurrence_key: String
    public let count: Int
    public let total_blocked_minutes: Int
    public let challenge_ids: [String]

    public init(recurrence_key: String, count: Int, total_blocked_minutes: Int, challenge_ids: [String]) {
        self.recurrence_key = recurrence_key
        self.count = count
        self.total_blocked_minutes = total_blocked_minutes
        self.challenge_ids = challenge_ids
    }
}

public struct FeedbackLinkSpec: Codable, Sendable, Equatable {
    public let target_type: String
    public let target_id: String

    public init(target_type: String, target_id: String) {
        self.target_type = target_type
        self.target_id = target_id
    }
}

public struct FeedbackEntryRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let source_name: String
    public let source_role: String
    public let received_date: String
    public let notes_md: String
    public let links: [FeedbackLinkSpec]
    public let external_urls: [String]
    public let attachments: [AttachmentRecord]
    public let exclude_from_export: Bool
    public let created_at: String

    public init(
        id: String,
        source_name: String,
        source_role: String,
        received_date: String,
        notes_md: String,
        links: [FeedbackLinkSpec],
        external_urls: [String],
        attachments: [AttachmentRecord],
        exclude_from_export: Bool,
        created_at: String
    ) {
        self.id = id
        self.source_name = source_name
        self.source_role = source_role
        self.received_date = received_date
        self.notes_md = notes_md
        self.links = links
        self.external_urls = external_urls
        self.attachments = attachments
        self.exclude_from_export = exclude_from_export
        self.created_at = created_at
    }
}

public struct PromptAndResponse: Codable, Sendable, Equatable {
    public var prompt: String
    public var response: String

    public init(prompt: String, response: String) {
        self.prompt = prompt
        self.response = response
    }
}

public struct ReflectionCheckInRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let cycle_id: String
    public let horizon: String
    public let period_start: String
    public let period_end: String
    public let prompts_and_responses: [PromptAndResponse]
    public let updated_at: String

    public init(
        id: String,
        cycle_id: String,
        horizon: String,
        period_start: String,
        period_end: String,
        prompts_and_responses: [PromptAndResponse],
        updated_at: String
    ) {
        self.id = id
        self.cycle_id = cycle_id
        self.horizon = horizon
        self.period_start = period_start
        self.period_end = period_end
        self.prompts_and_responses = prompts_and_responses
        self.updated_at = updated_at
    }
}

public struct CoachingConfigRecord: Codable, Sendable, Equatable {
    public let mode: String
    public let endpoint: String?
    public let model_name: String?

    public init(mode: String = "disabled", endpoint: String? = nil, model_name: String? = nil) {
        self.mode = mode
        self.endpoint = endpoint
        self.model_name = model_name
    }
}

public struct AIDraftSuggestionRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let horizon: String
    public let period_start: String
    public let period_end: String
    public let audience_scope: String
    public let provider_id: String
    public let model_name: String
    public let draft_markdown: String
    public let badge: String
    public let created_at: String

    public init(
        id: String,
        horizon: String,
        period_start: String,
        period_end: String,
        audience_scope: String,
        provider_id: String,
        model_name: String,
        draft_markdown: String,
        badge: String = "LOCAL_AI_DRAFT_UNREVIEWED",
        created_at: String
    ) {
        self.id = id
        self.horizon = horizon
        self.period_start = period_start
        self.period_end = period_end
        self.audience_scope = audience_scope
        self.provider_id = provider_id
        self.model_name = model_name
        self.draft_markdown = draft_markdown
        self.badge = badge
        self.created_at = created_at
    }
}

public struct CategoryTotalItem: Codable, Sendable, Equatable, Identifiable {
    public var id: String { category_id }
    public let category_id: String
    public let category_name: String
    public let minutes: Int
    public let share_pct: Double

    public init(category_id: String, category_name: String, minutes: Int, share_pct: Double) {
        self.category_id = category_id
        self.category_name = category_name
        self.minutes = minutes
        self.share_pct = share_pct
    }
}

public struct UnplannedBreakdownItem: Codable, Sendable, Equatable, Identifiable {
    public var id: String { subtype_id ?? "unclassified" }
    public let subtype_id: String?
    public let subtype_name: String
    public let minutes: Int

    public init(subtype_id: String?, subtype_name: String, minutes: Int) {
        self.subtype_id = subtype_id
        self.subtype_name = subtype_name
        self.minutes = minutes
    }
}

public struct GoalAlignmentRollup: Codable, Sendable, Equatable, Identifiable {
    public var id: String { goal_id }
    public let goal_id: String
    public let title: String
    public let goal_kind: String
    public let health_status: String
    public let linked_entry_count: Int
    public let supporting_evidence_minutes: Int
    public let shared_multi_goal_entry_count: Int
    public let completed_milestones: Int
    public let total_milestones: Int
    public let revision_count: Int
    public let linked_feedback_count: Int
    public let linked_challenge_count: Int

    public init(
        goal_id: String,
        title: String,
        goal_kind: String,
        health_status: String,
        linked_entry_count: Int,
        supporting_evidence_minutes: Int,
        shared_multi_goal_entry_count: Int,
        completed_milestones: Int,
        total_milestones: Int,
        revision_count: Int,
        linked_feedback_count: Int,
        linked_challenge_count: Int
    ) {
        self.goal_id = goal_id
        self.title = title
        self.goal_kind = goal_kind
        self.health_status = health_status
        self.linked_entry_count = linked_entry_count
        self.supporting_evidence_minutes = supporting_evidence_minutes
        self.shared_multi_goal_entry_count = shared_multi_goal_entry_count
        self.completed_milestones = completed_milestones
        self.total_milestones = total_milestones
        self.revision_count = revision_count
        self.linked_feedback_count = linked_feedback_count
        self.linked_challenge_count = linked_challenge_count
    }
}

public struct UnlistedReconciliationInfo: Codable, Sendable, Equatable {
    public let included: Bool
    public let minutes: Int
    public let hours: Double
    public let redacted_entry_count: Int
    public let label: String

    public init(included: Bool, minutes: Int, hours: Double, redacted_entry_count: Int, label: String) {
        self.included = included
        self.minutes = minutes
        self.hours = hours
        self.redacted_entry_count = redacted_entry_count
        self.label = label
    }
}

public struct CategoryDeltaItem: Codable, Sendable, Equatable {
    public let category_id: String
    public let category_name: String
    public let current_minutes: Int
    public let baseline_minutes: Int
    public let delta_minutes: Int
    public let delta_share_pct_points: Double

    public init(
        category_id: String,
        category_name: String,
        current_minutes: Int,
        baseline_minutes: Int,
        delta_minutes: Int,
        delta_share_pct_points: Double
    ) {
        self.category_id = category_id
        self.category_name = category_name
        self.current_minutes = current_minutes
        self.baseline_minutes = baseline_minutes
        self.delta_minutes = delta_minutes
        self.delta_share_pct_points = delta_share_pct_points
    }
}

public struct PeriodComparisonDeltas: Codable, Sendable, Equatable {
    public let compare_period_start: String
    public let compare_period_end: String
    public let baseline_total_minutes: Int
    public let delta_total_minutes: Int
    public let delta_unplanned_share_pct_points: Double
    public let delta_blocked_minutes: Int
    public let category_deltas: [CategoryDeltaItem]

    public init(
        compare_period_start: String,
        compare_period_end: String,
        baseline_total_minutes: Int,
        delta_total_minutes: Int,
        delta_unplanned_share_pct_points: Double,
        delta_blocked_minutes: Int,
        category_deltas: [CategoryDeltaItem]
    ) {
        self.compare_period_start = compare_period_start
        self.compare_period_end = compare_period_end
        self.baseline_total_minutes = baseline_total_minutes
        self.delta_total_minutes = delta_total_minutes
        self.delta_unplanned_share_pct_points = delta_unplanned_share_pct_points
        self.delta_blocked_minutes = delta_blocked_minutes
        self.category_deltas = category_deltas
    }
}

public struct ReportSummaryRecord: Codable, Sendable, Equatable {
    public let cycle_id: String
    public let horizon: String
    public let view_mode: String
    public let period_start: String
    public let period_end: String
    public let total_logged_minutes: Int
    public let goal_aligned_minutes: Int
    public let unplanned_minutes: Int
    public let total_blocked_minutes: Int
    public let included_entry_count: Int
    public let redacted_entry_count: Int
    public let category_totals: [CategoryTotalItem]
    public let unplanned_breakdown: [UnplannedBreakdownItem]
    public let goal_rollups: [GoalAlignmentRollup]
    public let visible_entries: [WorkEntryRecord]
    public let unlisted_reconciliation: UnlistedReconciliationInfo?
    public let challenges: [ChallengeRecord]
    public let recurrence_groups: [ChallengeRecurrenceGroup]
    public let feedback_entries: [FeedbackEntryRecord]
    public let reflection_checkin: ReflectionCheckInRecord?
    public let comparison_deltas: PeriodComparisonDeltas?

    public init(
        cycle_id: String,
        horizon: String,
        view_mode: String,
        period_start: String,
        period_end: String,
        total_logged_minutes: Int,
        goal_aligned_minutes: Int,
        unplanned_minutes: Int,
        total_blocked_minutes: Int,
        included_entry_count: Int,
        redacted_entry_count: Int,
        category_totals: [CategoryTotalItem],
        unplanned_breakdown: [UnplannedBreakdownItem],
        goal_rollups: [GoalAlignmentRollup],
        visible_entries: [WorkEntryRecord],
        unlisted_reconciliation: UnlistedReconciliationInfo?,
        challenges: [ChallengeRecord],
        recurrence_groups: [ChallengeRecurrenceGroup],
        feedback_entries: [FeedbackEntryRecord],
        reflection_checkin: ReflectionCheckInRecord?,
        comparison_deltas: PeriodComparisonDeltas?
    ) {
        self.cycle_id = cycle_id
        self.horizon = horizon
        self.view_mode = view_mode
        self.period_start = period_start
        self.period_end = period_end
        self.total_logged_minutes = total_logged_minutes
        self.goal_aligned_minutes = goal_aligned_minutes
        self.unplanned_minutes = unplanned_minutes
        self.total_blocked_minutes = total_blocked_minutes
        self.included_entry_count = included_entry_count
        self.redacted_entry_count = redacted_entry_count
        self.category_totals = category_totals
        self.unplanned_breakdown = unplanned_breakdown
        self.goal_rollups = goal_rollups
        self.visible_entries = visible_entries
        self.unlisted_reconciliation = unlisted_reconciliation
        self.challenges = challenges
        self.recurrence_groups = recurrence_groups
        self.feedback_entries = feedback_entries
        self.reflection_checkin = reflection_checkin
        self.comparison_deltas = comparison_deltas
    }
}

// MARK: - Goal Import & Staging Customization Models (SYR-PTT-GOALS-INT-001)

public struct SuggestedCycleInfo: Codable, Sendable, Equatable {
    public var label: String
    public var start_year: Int
    public var start_month: Int
    public var is_active: Bool?
    public var matched_existing_cycle_id: String?

    public init(
        label: String,
        start_year: Int,
        start_month: Int,
        is_active: Bool? = true,
        matched_existing_cycle_id: String? = nil
    ) {
        self.label = label
        self.start_year = start_year
        self.start_month = start_month
        self.is_active = is_active
        self.matched_existing_cycle_id = matched_existing_cycle_id
    }

    private enum CodingKeys: String, CodingKey {
        case label, start_year, start_month, is_active, matched_existing_cycle_id
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(label, forKey: .label)
        try c.encode(start_year, forKey: .start_year)
        try c.encode(start_month, forKey: .start_month)
        try c.encodeIfPresent(is_active, forKey: .is_active)
        try c.encode(matched_existing_cycle_id, forKey: .matched_existing_cycle_id)
    }
}

public struct StagedGoalMilestone: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var quarter: Int?
    public var title: String
    public var target_date: String?

    public init(
        id: String = "sms_\(UUID().uuidString.lowercased())",
        quarter: Int? = nil,
        title: String,
        target_date: String? = nil
    ) {
        self.id = id
        self.quarter = quarter
        self.title = title
        self.target_date = target_date
    }

    private enum CodingKeys: String, CodingKey {
        case id, quarter, title, target_date
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(String.self, forKey: .id)) ?? "sms_\(UUID().uuidString.lowercased())"
        self.quarter = try? c.decodeIfPresent(Int.self, forKey: .quarter)
        self.title = try c.decode(String.self, forKey: .title)
        self.target_date = try? c.decodeIfPresent(String.self, forKey: .target_date)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(quarter, forKey: .quarter)
        try c.encode(title, forKey: .title)
        try c.encode(target_date, forKey: .target_date)
    }
}

public struct GoalImportCandidate: Codable, Sendable, Equatable, Identifiable {
    public var id: String { candidate_id }
    public var candidate_id: String
    public var selected: Bool
    public var pillar: String
    public var title: String
    public var description: String
    public var goal_kind: String
    public var health_status: String
    public var priority: Int
    public var matched_existing_goal_id: String?
    public var duplicate_action: String
    public var milestones: [StagedGoalMilestone]

    public init(
        candidate_id: String,
        selected: Bool = true,
        pillar: String = "",
        title: String,
        description: String = "",
        goal_kind: String = "assigned",
        health_status: String = "on_track",
        priority: Int = 1,
        matched_existing_goal_id: String? = nil,
        duplicate_action: String = "create_new",
        milestones: [StagedGoalMilestone] = []
    ) {
        self.candidate_id = candidate_id
        self.selected = selected
        self.pillar = pillar
        self.title = title
        self.description = description
        self.goal_kind = goal_kind
        self.health_status = health_status
        self.priority = priority
        self.matched_existing_goal_id = matched_existing_goal_id
        self.duplicate_action = duplicate_action
        self.milestones = milestones
    }

    private enum CodingKeys: String, CodingKey {
        case candidate_id, selected, pillar, title, description, goal_kind, health_status, priority
        case matched_existing_goal_id, duplicate_action, milestones
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.candidate_id = (try? c.decode(String.self, forKey: .candidate_id)) ?? "cand_\(UUID().uuidString.lowercased())"
        self.selected = (try? c.decode(Bool.self, forKey: .selected)) ?? true
        self.pillar = (try? c.decode(String.self, forKey: .pillar)) ?? ""
        self.title = try c.decode(String.self, forKey: .title)
        self.description = (try? c.decode(String.self, forKey: .description)) ?? ""
        self.goal_kind = (try? c.decode(String.self, forKey: .goal_kind)) ?? "assigned"
        self.health_status = (try? c.decode(String.self, forKey: .health_status)) ?? "on_track"
        self.priority = (try? c.decode(Int.self, forKey: .priority)) ?? 1
        self.matched_existing_goal_id = try? c.decodeIfPresent(String.self, forKey: .matched_existing_goal_id)
        self.duplicate_action = (try? c.decode(String.self, forKey: .duplicate_action)) ?? "create_new"
        self.milestones = (try? c.decode([StagedGoalMilestone].self, forKey: .milestones)) ?? []
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(candidate_id, forKey: .candidate_id)
        try c.encode(selected, forKey: .selected)
        try c.encode(pillar, forKey: .pillar)
        try c.encode(title, forKey: .title)
        try c.encode(description, forKey: .description)
        try c.encode(goal_kind, forKey: .goal_kind)
        try c.encode(health_status, forKey: .health_status)
        try c.encode(priority, forKey: .priority)
        try c.encode(matched_existing_goal_id, forKey: .matched_existing_goal_id)
        try c.encode(duplicate_action, forKey: .duplicate_action)
        try c.encode(milestones, forKey: .milestones)
    }
}

public struct GoalImportPreviewResult: Codable, Sendable, Equatable {
    public let source_file_name: String
    public let source_format: String
    public let suggested_cycle: SuggestedCycleInfo?
    public let candidates: [GoalImportCandidate]

    public init(
        source_file_name: String,
        source_format: String,
        suggested_cycle: SuggestedCycleInfo?,
        candidates: [GoalImportCandidate]
    ) {
        self.source_file_name = source_file_name
        self.source_format = source_format
        self.suggested_cycle = suggested_cycle
        self.candidates = candidates
    }

    private enum CodingKeys: String, CodingKey {
        case source_file_name, source_format, suggested_cycle, candidates
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(source_file_name, forKey: .source_file_name)
        try c.encode(source_format, forKey: .source_format)
        try c.encode(suggested_cycle, forKey: .suggested_cycle)
        try c.encode(candidates, forKey: .candidates)
    }
}

public struct GoalImportApplyResult: Codable, Sendable, Equatable {
    public let cycle: PerformanceCycleRecord
    public let created_goals: [GoalRecord]
    public let revised_goals: [GoalRecord]
    public let skipped_count: Int
    public let milestones_added_count: Int

    public init(
        cycle: PerformanceCycleRecord,
        created_goals: [GoalRecord],
        revised_goals: [GoalRecord],
        skipped_count: Int,
        milestones_added_count: Int
    ) {
        self.cycle = cycle
        self.created_goals = created_goals
        self.revised_goals = revised_goals
        self.skipped_count = skipped_count
        self.milestones_added_count = milestones_added_count
    }
}
