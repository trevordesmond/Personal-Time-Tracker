---
document_type: requirement
id: BRQ-PTT-REPORT-BUS-001
layer: BRQ
product: PTT
feature: REPORT
type: BUS
number: "001"
title: "Periodic Time-Allocation & Evidence Summaries (Weekly, Monthly, Quarterly)"
status: approved
priority: Critical
owner: "Product Owner"
upstream: []
downstream:
  - SRQ-PTT-REPORT-USER-001
  - SRQ-PTT-CORE-DATA-001
constrained_by: []
linked_questions:
  - Q-DOM-001
  - Q-BUS-002
  - Q-BUS-003
  - Q-BUS-004
  - Q-BUS-006
acceptance_criteria:
  - id: BRQ-PTT-REPORT-BUS-001-AC01
    statement: "Users can generate and review structured summaries at weekly, monthly, and quarterly horizons aligned to their configured performance/fiscal review calendar and compare trends across historical cycles."
  - id: BRQ-PTT-REPORT-BUS-001-AC02
    statement: "Each periodic summary surfaces primary-category time totals, goal-aligned vs. categorized unplanned work balance, notable outcomes logged, and qualitative/quantified challenge impact (blocked duration, recurrence, severity)."
  - id: BRQ-PTT-REPORT-BUS-001-AC03
    statement: "Periodic summaries pair objective visual drift analytics with structured reflection prompts and optional local LLM summarization/coaching to help users adjust time allocation early."
---

# BRQ-PTT-REPORT-BUS-001: Periodic Time-Allocation & Evidence Summaries (Weekly, Monthly, Quarterly)

## Statement

`PTT` shall generate structured weekly, monthly, and quarterly summaries—aligned to the user's configured performance calendar—covering primary-category time allocation, goal vs. categorized unplanned effort, outcomes, quantified challenges, guided reflection prompts, and optional local LLM synthesis.

## Rationale & Business Context

Raw logs only become educational when synthesized at meaningful reflection cadences:
- **Weekly summaries** help individuals plan the coming week, answer structured reflection prompts, spot immediate focus fragmentation, and prepare concise updates for 1:1s or standups.
- **Monthly summaries** reveal emerging habits, meeting/project balance trends, and whether personal learning gaps are being addressed.
- **Quarterly summaries** (aligned to fiscal or calendar quarters) provide milestone checkpoints against annual goals, quantifying sustained unplanned workload or systemic blockers while there is still time to recalibrate expectations with management.

## Traceability Links

- **Approved Clarifications:** [[clarification-ledger#Q-DOM-001]], [[clarification-ledger#Q-BUS-002]], [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-BUS-006]]
