---
document_type: requirement
id: SYR-PTT-GOALS-FUNC-001
layer: SYR
product: PTT
feature: GOALS
type: FUNC
number: "001"
title: "Fiscal Cycle Date Math, Immutable Goal Revision History, Health Badges & Unplanned Classification"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - CAP-PTT-GOALS-SVC-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-DOM-004
  - Q-BUS-001
  - Q-BUS-002
  - Q-BUS-004
  - Q-BUS-007
  - Q-SRQ-006
parameters:
  default_fiscal_start_month: 1
  valid_start_months: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
  goal_kinds:
    - "assigned"
    - "personal_growth"
  goal_health_statuses:
    - "on_track"
    - "at_risk"
    - "blocked"
    - "completed"
    - "retired"
acceptance_criteria:
  - id: SYR-PTT-GOALS-FUNC-001-AC01
    statement: "Configuring a performance cycle with start_month M (1..12, default 1) deterministically computes the 12-month cycle window [YYYY-MM-01 .. end_of_month+11] and partitions it into 4 sequential 3-month fiscal quarters (Q1..Q4); multiple historical and active cycles coexist in performance_cycles."
  - id: SYR-PTT-GOALS-FUNC-001-AC02
    statement: "Creating a goal requires cycle_id, non-empty title, goal_kind ('assigned' | 'personal_growth'), and initial health_status (default 'on_track'); optional milestones can be added and toggled between incomplete and completed."
  - id: SYR-PTT-GOALS-FUNC-001-AC03
    statement: "Revising any goal attribute (title, description, priority, or health_status including 'retired') appends an immutable row in goal_revisions with incremented revision_number, full previous_snapshot_json, change_summary, and UTC timestamp while preserving all existing goal_evidence_links."
  - id: SYR-PTT-GOALS-FUNC-001-AC04
    statement: "Any work entry with zero rows in goal_evidence_links is classified in alignment calculations as Unplanned / Non-Goal work, optionally tagged with a default or user-created unplanned_subtype_id; linking one or more goal_ids clears unplanned_subtype_id or rejects conflicting goal+unplanned payloads with PTT-ERR-VALIDATION."
---

# SYR-PTT-GOALS-FUNC-001: Fiscal Cycle Date Math, Immutable Goal Revision History, Health Badges & Unplanned Classification

## Statement

The goal and performance-cycle engine shall compute deterministic 12-month and 4-quarter fiscal windows for any start month (`1..12`), manage `assigned` and `personal_growth` goals with `on_track`/`at_risk`/`blocked`/`completed`/`retired` health statuses and milestones, record an immutable `goal_revisions` snapshot on every mid-cycle modification, and classify zero-goal work entries as unplanned/non-goal work with optional customizable `unplanned_subtype_id` buckets.

## Fiscal Quarter Derivation Rule

Given `start_month = M` and `start_year = Y`:
- **Fiscal Q1:** Months `M`, `M+1`, `M+2` (wrapping modulo 12 into `Y+1` when `M > 1`)
- **Fiscal Q2:** Months `M+3`, `M+4`, `M+5`
- **Fiscal Q3:** Months `M+6`, `M+7`, `M+8`
- **Fiscal Q4:** Months `M+9`, `M+10`, `M+11`
- **Year-End Window:** Full 12-month span `[Q1.start_date .. Q4.end_date]`.

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-GOALS-SVC-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-TEST-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-004]], [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-002]], [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-BUS-007]], [[clarification-ledger#Q-SRQ-006]]
