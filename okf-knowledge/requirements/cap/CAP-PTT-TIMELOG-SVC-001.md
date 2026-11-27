---
document_type: requirement
id: CAP-PTT-TIMELOG-SVC-001
layer: CAP
product: PTT
feature: TIMELOG
type: SVC
number: "001"
title: "Single-Primary-Category Work Ledger, Mixable Capture Modes & Idle-Safe Live Timer"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - SRQ-PTT-TIMELOG-USER-001
downstream:
  - SYR-PTT-TIMELOG-FUNC-001
  - SYR-PTT-TIMELOG-STATE-001
  - SYR-PTT-CORE-INT-001
constrained_by:
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-PERF-001
  - NFR-PTT-CORE-USE-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-BUS-001
  - Q-BUS-007
  - Q-SRQ-002
  - Q-SRQ-003
  - Q-UIUX-001
acceptance_criteria:
  - id: CAP-PTT-TIMELOG-SVC-001-AC01
    statement: "The work ledger supports creating, editing, and querying work entries across Quick Log, Detailed Entry, and Live Focus Timer modes while enforcing exactly one primary category per entry."
  - id: CAP-PTT-TIMELOG-SVC-001-AC02
    statement: "The category service ships engineering-friendly and role-general default categories (Meetings, Project-Specific, Technical, Social/Community) and supports creating, renaming, reordering, and archiving custom user categories."
  - id: CAP-PTT-TIMELOG-SVC-001-AC03
    statement: "The live timer service enforces a single active timer invariant (auto-stopping and saving any prior running timer upon new timer start) and detects system sleep or extended idle intervals to trigger user keep/trim/discard recovery."
  - id: CAP-PTT-TIMELOG-SVC-001-AC04
    statement: "Work entries support Markdown notes, external URL references, managed local attachments, and optional 'Private / Exclude from Export' flags."
---

# CAP-PTT-TIMELOG-SVC-001: Single-Primary-Category Work Ledger, Mixable Capture Modes & Idle-Safe Live Timer

## Statement

`PTT` shall provide a work-logging and timer domain service that records Quick Logs, Detailed Entries, and idle-safe single-active Live Focus Timer sessions against customizable single-primary-category buckets with rich Markdown, link, and attachment evidence.

## Traceability Links

- **Upstream Stakeholder Requirements:** [[SRQ-PTT-TIMELOG-USER-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-007]], [[clarification-ledger#Q-SRQ-002]], [[clarification-ledger#Q-SRQ-003]], [[clarification-ledger#Q-UIUX-001]]
