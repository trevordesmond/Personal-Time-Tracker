---
document_type: requirement
id: SYR-PTT-TIMELOG-FUNC-001
layer: SYR
product: PTT
feature: TIMELOG
type: FUNC
number: "001"
title: "Single-Primary-Category Work Entry Validation, Custom Category Lifecycle & Evidence Ingestion"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - CAP-PTT-TIMELOG-SVC-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-PERF-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-BUS-001
  - Q-BUS-007
  - Q-SRQ-002
  - Q-SRQ-003
  - Q-SRQ-007
parameters:
  min_duration_minutes: 1
  max_single_entry_minutes: 1440
  capture_modes:
    - "quick_log"
    - "detailed_entry"
    - "live_timer"
acceptance_criteria:
  - id: SYR-PTT-TIMELOG-FUNC-001-AC01
    statement: "Creating or updating a work entry requires a non-empty title, a valid non-archived primary_category_id (or preserves an archived category on historical edits), an occurred_date, and duration_minutes between 1 and 1440; missing or out-of-range fields fail with PTT-ERR-VALIDATION."
  - id: SYR-PTT-TIMELOG-FUNC-001-AC02
    statement: "Linking a work entry to zero, one, or multiple goal_ids inserts deduplicated rows in goal_evidence_links while storing duration_minutes once on work_entries so sum(duration_minutes) grouped by primary_category_id always equals 100% of total logged minutes for any date window."
  - id: SYR-PTT-TIMELOG-FUNC-001-AC03
    statement: "Users can create custom primary categories, rename categories, change sort_order, and archive categories; archiving a category hides it from new-entry pickers while preserving full historical attribution and category totals on prior work entries, and duplicate active category names fail with PTT-ERR-CONFLICT."
  - id: SYR-PTT-TIMELOG-FUNC-001-AC04
    statement: "Work entries accept Markdown notes, validated http/https/local-scheme external URLs, and 0..N file/screenshot paths that are atomically copied into <vault>/attachments/ before the transaction commits."
---

# SYR-PTT-TIMELOG-FUNC-001: Single-Primary-Category Work Entry Validation, Custom Category Lifecycle & Evidence Ingestion

## Statement

When recording or updating work across Quick Log, Detailed Entry, or completed Live Timer modes, the system shall validate effort bounds (`1..1440` minutes per entry), enforce exactly one `primary_category_id` per entry so category time totals never double-count across multi-goal links, support non-destructive custom category creation/renaming/archival, and atomically ingest Markdown, URL, and managed file evidence.

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-TIMELOG-SVC-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-REL-001]], [[NFR-PTT-CORE-PERF-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-007]], [[clarification-ledger#Q-SRQ-002]], [[clarification-ledger#Q-SRQ-003]], [[clarification-ledger#Q-SRQ-007]]
