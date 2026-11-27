---
document_type: requirement
id: SRQ-PTT-REPORT-USER-001
layer: SRQ
product: PTT
feature: REPORT
type: USER
number: "001"
title: "Interactive Multi-Horizon Review Workspace, Reflection Prompts & Local AI Synthesis"
status: approved
priority: Critical
owner: "Product Owner"
upstream:
  - BRQ-PTT-REPORT-BUS-001
  - BRQ-PTT-REPORT-BUS-002
  - BRQ-PTT-CORE-BUS-001
downstream:
  - CAP-PTT-CORE-INT-001
  - CAP-PTT-REPORT-DATA-001
constrained_by: []
linked_questions:
  - Q-BUS-004
  - Q-BUS-005
  - Q-BUS-006
  - Q-SRQ-004
  - Q-UIUX-002
acceptance_criteria:
  - id: SRQ-PTT-REPORT-USER-001-AC01
    statement: "Users can inspect weekly, monthly, quarterly, and year-end summary views aligned to their configured performance calendar, including visual breakdowns of primary categories, goal vs. unplanned work, goal health, feedback, and challenge headwinds, with historical cycle comparison."
  - id: SRQ-PTT-REPORT-USER-001-AC02
    statement: "Users can complete and save structured self-reflection check-in prompts alongside each periodic summary without requiring AI features to be enabled, and preview 'Full Vault vs. Redacted Export' side-by-side (with optional 'Private / Unlisted Work (Xh)' reconciliation) before exporting."
  - id: SRQ-PTT-REPORT-USER-001-AC03
    statement: "When optional local LLM coaching/summarization is enabled, AI-generated summaries and coaching observations are clearly labeled as draft suggestions and never overwrite canonical user-logged entries or notes."
---

# SRQ-PTT-REPORT-USER-001: Interactive Multi-Horizon Review Workspace, Reflection Prompts & Local AI Synthesis

## Statement

`PTT` shall provide an interactive review workspace across weekly, monthly, quarterly, and year-end horizons—combining visual drift analytics, structured self-reflection prompts, side-by-side redaction export previews, and clearly labeled optional local LLM draft synthesis without mutating canonical user records.

## Stakeholder Context

Users need every review cadence to work deterministically offline with crisp charts and guided reflection questions, while offering a side-by-side redaction preview and an optional local AI assistant to help turn dozens of weekly bullet points into a cohesive quarterly or year-end self-assessment narrative.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-REPORT-BUS-001]], [[BRQ-PTT-REPORT-BUS-002]], [[BRQ-PTT-CORE-BUS-001]]
- **Approved Clarifications:** [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-BUS-006]], [[clarification-ledger#Q-SRQ-004]], [[clarification-ledger#Q-UIUX-002]]
