---
document_type: requirement
id: CAP-PTT-GOALS-SVC-001
layer: CAP
product: PTT
feature: GOALS
type: SVC
number: "001"
title: "Fiscal-Cycle Goal Lifecycle, Revision History, Multi-Goal Evidence & Unplanned Work Engine"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - SRQ-PTT-GOALS-USER-001
downstream:
  - SYR-PTT-GOALS-FUNC-001
  - SYR-PTT-GOALS-INT-001
  - SYR-PTT-GOALS-UIUX-001
  - SYR-PTT-CORE-INT-001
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
  - Q-BUS-008
  - Q-SRQ-006
  - Q-SRQ-008
  - Q-UIUX-003
  - Q-ARC-005
acceptance_criteria:
  - id: CAP-PTT-GOALS-SVC-001-AC01
    statement: "The goal engine manages configurable annual/fiscal performance cycles (customizable start month + multi-year retention), assigned organizational goals, self-directed personal growth goals, qualitative health statuses (On Track, At Risk, Blocked, Completed, Retired), and optional milestones."
  - id: CAP-PTT-GOALS-SVC-001-AC02
    statement: "Mid-cycle modifications to a goal append immutable revision history snapshots so prior goal wording, priority, and accumulated evidence remain auditable at year-end."
  - id: CAP-PTT-GOALS-SVC-001-AC03
    statement: "Work entries associate with zero, one, or multiple goals via many-to-many evidence links without multiplying logged duration in aggregate period/category totals, and unlinked work entries support default and custom unplanned-work sub-types."
  - id: CAP-PTT-GOALS-SVC-001-AC04
    statement: "A local multi-format goal import pipeline parses .xlsx, SMART .md, .csv, and .json documents into customizable staged goal candidates—extracting fiscal cycle suggestions and Q1–Q4 milestones and committing selected items as new goals or auditable revisions to existing goals."
---

# CAP-PTT-GOALS-SVC-001: Fiscal-Cycle Goal Lifecycle, Revision History, Multi-Goal Evidence & Unplanned Work Engine

## Statement

`PTT` shall provide a goal-lifecycle and alignment service supporting configurable fiscal cycles, auditable mid-cycle goal revisions, qualitative health indicators and milestones, non-inflating multi-goal evidence links, and customizable unplanned-work sub-types.

## Traceability Links

- **Upstream Stakeholder Requirements:** [[SRQ-PTT-GOALS-USER-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-004]], [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-002]], [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-BUS-007]], [[clarification-ledger#Q-SRQ-006]]
