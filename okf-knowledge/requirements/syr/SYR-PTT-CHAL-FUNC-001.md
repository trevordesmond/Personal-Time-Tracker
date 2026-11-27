---
document_type: requirement
id: SYR-PTT-CHAL-FUNC-001
layer: SYR
product: PTT
feature: CHAL
type: FUNC
number: "001"
title: "Challenge & Knowledge-Gap CRUD, Optional Impact Metrics & Growth-Goal Promotion"
status: approved
priority: High
owner: "Architect"
upstream:
  - CAP-PTT-CHAL-SVC-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-DOM-006
  - Q-BUS-003
  - Q-BUS-005
parameters:
  challenge_dimensions:
    - "technical"
    - "educational"
    - "communication"
    - "custom"
  severity_levels:
    - "low"
    - "medium"
    - "high"
    - "critical"
acceptance_criteria:
  - id: SYR-PTT-CHAL-FUNC-001-AC01
    statement: "Logging a challenge requires only title, dimension ('technical' | 'educational' | 'communication' | 'custom'), and occurred_date; qualitative notes_md, blocked_minutes (>= 0), severity, recurrence_key, work_entry_id, linked goal_ids, attachments, and exclude_from_export (default 0) are optional."
  - id: SYR-PTT-CHAL-FUNC-001-AC02
    statement: "Challenges sharing a non-null recurrence_key are grouped in periodic queries to report occurrence count and cumulative blocked_minutes across the queried date window."
  - id: SYR-PTT-CHAL-FUNC-001-AC03
    statement: "Invoking challenge.promote-to-goal on a challenge atomically creates either a new personal_growth goal (with origin_challenge_id set to the challenge ID) or a new goal_milestone on a specified existing goal, and links the challenge in challenge_links."
---

# SYR-PTT-CHAL-FUNC-001: Challenge & Knowledge-Gap CRUD, Optional Impact Metrics & Growth-Goal Promotion

## Statement

The challenge subsystem shall capture `technical`, `educational`, `communication`, and `custom` challenges with low-friction mandatory fields (`title`, `dimension`, `occurred_date`), support optional quantified impact (`blocked_minutes`, `severity`, `recurrence_key`) and privacy flags (`exclude_from_export`), aggregate recurring challenges by `recurrence_key`, and atomically promote knowledge-gap challenges into linked `personal_growth` goals or milestones.

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-CHAL-SVC-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-TEST-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-006]], [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-005]]
