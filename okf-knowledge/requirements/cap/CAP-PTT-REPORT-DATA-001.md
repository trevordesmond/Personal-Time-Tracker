---
document_type: requirement
id: CAP-PTT-REPORT-DATA-001
layer: CAP
product: PTT
feature: REPORT
type: DATA
number: "001"
title: "Fiscal-Aware Multi-Horizon Aggregation, Side-by-Side Redaction Preview & Multi-Format Export Engine"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - SRQ-PTT-REPORT-USER-001
  - SRQ-PTT-CORE-DATA-001
  - SRQ-PTT-CORE-SEC-001
downstream:
  - SYR-PTT-REPORT-FUNC-001
  - SYR-PTT-REPORT-UIUX-001
  - SYR-PTT-CORE-INT-001
constrained_by:
  - NFR-PTT-CORE-PRIV-001
  - NFR-PTT-CORE-PERF-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-004
  - ADR-005
linked_questions:
  - Q-DOM-001
  - Q-BUS-002
  - Q-BUS-003
  - Q-BUS-004
  - Q-BUS-005
  - Q-SRQ-004
  - Q-UIUX-002
acceptance_criteria:
  - id: CAP-PTT-REPORT-DATA-001-AC01
    statement: "The reporting engine computes deterministic weekly, monthly, quarterly, and year-end aggregations aligned to the user's configured fiscal/performance calendar and supports cycle-over-cycle historical comparisons."
  - id: CAP-PTT-REPORT-DATA-001-AC02
    statement: "Generated views reconcile primary-category effort totals, goal-aligned vs. categorized unplanned work, goal revision timelines, peer/manager feedback, quantified challenge impacts, and saved reflection check-ins."
  - id: CAP-PTT-REPORT-DATA-001-AC03
    statement: "The export pipeline produces side-by-side 'Full Vault' and 'Redacted Export' representations across Markdown/clipboard, HTML, and PDF outputs—stripping 'Private / Exclude from Export' narratives while preserving true aggregate category totals and optionally rendering an anonymized 'Private / Unlisted Work (Xh)' reconciliation row."
---

# CAP-PTT-REPORT-DATA-001: Fiscal-Aware Multi-Horizon Aggregation, Side-by-Side Redaction Preview & Multi-Format Export Engine

## Statement

`PTT` shall provide a deterministic multi-horizon aggregation and export capability producing weekly, monthly, quarterly, and year-end alignment views—complete with historical cycle comparisons, side-by-side redaction previews, anonymized hour reconciliation, and Markdown/clipboard, HTML, and PDF exports.

## Traceability Links

- **Upstream Stakeholder Requirements:** [[SRQ-PTT-REPORT-USER-001]], [[SRQ-PTT-CORE-DATA-001]], [[SRQ-PTT-CORE-SEC-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-004-pluggable-local-llm-coaching-and-privacy-boundary|ADR-004]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-001]], [[clarification-ledger#Q-BUS-002]], [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-SRQ-004]], [[clarification-ledger#Q-UIUX-002]]
