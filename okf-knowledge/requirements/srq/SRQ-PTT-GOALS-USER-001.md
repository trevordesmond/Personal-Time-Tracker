---
document_type: requirement
id: SRQ-PTT-GOALS-USER-001
layer: SRQ
product: PTT
feature: GOALS
type: USER
number: "001"
title: "Performance-Cycle Goal Evolution, Health Status & Categorized Unplanned Work"
status: approved
priority: Critical
owner: "Product Owner"
upstream:
  - BRQ-PTT-GOALS-BUS-001
  - BRQ-PTT-GOALS-BUS-002
downstream:
  - CAP-PTT-GOALS-SVC-001
constrained_by: []
linked_questions:
  - Q-BUS-001
  - Q-BUS-002
  - Q-BUS-004
  - Q-BUS-007
  - Q-BUS-008
  - Q-SRQ-006
  - Q-SRQ-008
  - Q-UIUX-003
acceptance_criteria:
  - id: SRQ-PTT-GOALS-USER-001-AC01
    statement: "Users can configure their performance/fiscal cycle start month, create assigned and personal growth goals, and revise goals mid-cycle (scope edits, priority shifts, retirement) with an auditable revision trail."
  - id: SRQ-PTT-GOALS-USER-001-AC02
    statement: "Users can assign and update qualitative goal health indicators (On Track, At Risk, Blocked, Completed, Retired) and optional milestones on any goal alongside accumulated evidence."
  - id: SRQ-PTT-GOALS-USER-001-AC03
    statement: "Users can link a single work item to multiple goals without inflating effort totals, and classify work not linked to any goal using optional default or custom unplanned-work sub-types (Operational/KTLO, Mentoring/Citizenship, Ad-Hoc Interruption, Administrative Overhead)."
  - id: SRQ-PTT-GOALS-USER-001-AC04
    statement: "Users can import candidate goals from local .xlsx, SMART .md, .csv, or .json files, review auto-detected fiscal cycle metadata, select a subset of relevant goals, customize titles/kinds/priorities/descriptions/quarterly milestones, and skip or merge duplicates into existing cycle goals."
---

# SRQ-PTT-GOALS-USER-001: Performance-Cycle Goal Evolution, Health Status & Categorized Unplanned Work

## Statement

`PTT` shall enable users to manage assigned and personal growth goals within configurable fiscal cycles—supporting mid-cycle revisions, qualitative health statuses (`On Track`, `At Risk`, `Blocked`, `Completed`, `Retired`), optional milestones, multi-goal evidence linking, and customizable unplanned-work sub-type classification.

## Stakeholder Context

Raw hours logged against a goal can be misleading: 40 hours spent battling unexpected complexity might leave a goal `At Risk` or `Blocked`, whereas a 4-hour architectural breakthrough might complete a milestone. Pairing qualitative user-assessed goal health and milestones with multi-goal evidence links and categorized unplanned work gives individuals an honest, actionable view of goal trajectory throughout the year.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-GOALS-BUS-001]], [[BRQ-PTT-GOALS-BUS-002]]
- **Approved Clarifications:** [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-002]], [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-BUS-007]], [[clarification-ledger#Q-SRQ-006]]
