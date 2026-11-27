---
document_type: requirement
id: BRQ-PTT-REPORT-BUS-001
layer: BRQ
product: PTT
feature: REPORT
type: BUS
number: "001"
title: "Periodic Time-Allocation & Evidence Summaries (Weekly, Monthly, Quarterly)"
status: provisional
priority: Critical
owner: "Product Owner"
upstream: []
downstream: []
constrained_by: []
linked_questions:
  - Q-DOM-001
  - Q-BUS-002
  - Q-BUS-003
  - Q-BUS-004
  - Q-BUS-006
acceptance_criteria:
  - id: BRQ-PTT-REPORT-BUS-001-AC01
    statement: "Users can generate and review structured summaries at weekly, monthly, and quarterly horizons."
  - id: BRQ-PTT-REPORT-BUS-001-AC02
    statement: "Each periodic summary surfaces time/effort breakdown by category, goal-aligned vs. non-goal work balance, notable evidence/outcomes logged, and challenges encountered during the period."
  - id: BRQ-PTT-REPORT-BUS-001-AC03
    statement: "Periodic summaries highlight shifts or recurring patterns (such as rising meeting overhead, neglected goals, or repeated technical/knowledge blockers) early enough for the user to adjust course before year-end."
---

# BRQ-PTT-REPORT-BUS-001: Periodic Time-Allocation & Evidence Summaries (Weekly, Monthly, Quarterly)

## Statement

`PTT` shall generate structured weekly, monthly, and quarterly summaries of categorized time allocation, goal vs. non-goal effort, recorded work outcomes, and encountered challenges to support continuous personal time-management learning and regular check-ins.

## Rationale & Business Context

Raw logs only become educational when synthesized at meaningful reflection cadences:
- **Weekly summaries** help individuals plan the coming week, spot immediate focus fragmentation, and prepare concise updates for 1:1s or standups.
- **Monthly summaries** reveal emerging habits, meeting/project balance trends, and whether personal learning gaps are being addressed.
- **Quarterly summaries** provide milestone checkpoints against annual goals, surfacing sustained unplanned workload or systemic blockers while there is still time to recalibrate expectations with management.

## Traceability Links

- **Approved Scope Clarifications:** [[clarification-ledger#Q-DOM-001]]
- **Open Refinement Questions:** [[clarification-ledger#Q-BUS-002]], [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-BUS-006]]
