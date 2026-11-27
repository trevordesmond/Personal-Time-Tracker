---
document_type: requirement
id: BRQ-PTT-CORE-RISK-001
layer: BRQ
product: PTT
feature: CORE
type: RISK
number: "001"
title: "Mitigation of Tracking Abandonment & Performance Recency Bias"
status: approved
priority: High
owner: "Product Owner"
upstream: []
downstream:
  - SRQ-PTT-CORE-UIUX-001
  - SRQ-PTT-CORE-ACC-001
  - SRQ-PTT-TIMELOG-USER-001
constrained_by: []
linked_questions:
  - Q-DOM-005
  - Q-BUS-006
acceptance_criteria:
  - id: BRQ-PTT-CORE-RISK-001-AC01
    statement: "Default evidence and time capture requires minimal mandatory input so users can log meaningful work without full-day minute-by-minute timesheet overhead."
  - id: BRQ-PTT-CORE-RISK-001-AC02
    statement: "Users who prefer finer tracking precision can opt into higher capture granularity without imposing that complexity on low-friction users."
  - id: BRQ-PTT-CORE-RISK-001-AC03
    statement: "Incremental capture, guided periodic reflection prompts, and optional local LLM summarization preserve early-cycle accomplishments and headwinds so year-end evaluations are grounded in full-year evidence rather than recent memory."
---

# BRQ-PTT-CORE-RISK-001: Mitigation of Tracking Abandonment & Performance Recency Bias

## Statement

`PTT` shall mitigate the operational risks of user tracking fatigue (abandonment due to high logging friction) and evaluation recency bias (under-representing early-year work and challenges during year-end reviews) by combining low-friction default capture, opt-in granularity, periodic reflection prompts, and optional local AI-assisted synthesis.

## Rationale & Business Context

Personal time and brag-document systems fail in two predictable ways:
1. **High daily friction:** Requiring rigid minute-level time accounting causes busy engineers and staff to stop logging during high-pressure sprints—precisely when their most critical work and toughest challenges occur.
2. **End-of-year amnesia (recency bias):** Without lightweight ongoing capture, guided periodic reflection, and effortless roll-ups, annual goal reviews disproportionately reflect the final 4–6 weeks of the year, erasing months of foundational technical work, unplanned operational support, and resolved blockers.

## Traceability Links

- **Approved Clarifications:** [[clarification-ledger#Q-DOM-005]], [[clarification-ledger#Q-BUS-006]]
