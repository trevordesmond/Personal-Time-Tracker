---
document_type: requirement
id: SRQ-PTT-CORE-DATA-001
layer: SRQ
product: PTT
feature: CORE
type: DATA
number: "001"
title: "Multi-Format Curated Exports & Open Multi-Year Vault Portability"
status: approved
priority: High
owner: "Product Owner"
upstream:
  - BRQ-PTT-CORE-POL-001
  - BRQ-PTT-REPORT-BUS-001
  - BRQ-PTT-REPORT-BUS-002
downstream:
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-REPORT-DATA-001
constrained_by: []
linked_questions:
  - Q-SRQ-004
  - Q-SRQ-007
  - Q-UIUX-002
acceptance_criteria:
  - id: SRQ-PTT-CORE-DATA-001-AC01
    statement: "Users can export curated weekly, monthly, quarterly, and year-end summaries as clean Markdown (including one-click clipboard copy) and formatted PDF or HTML documents, with redacted hours reconciled cleanly via preserved category totals and an optional anonymized 'Private / Unlisted Work (Xh)' line item."
  - id: SRQ-PTT-CORE-DATA-001-AC02
    statement: "Users can export and back up their complete multi-year personal dataset—including goals, goal revisions, work entries, categories, challenges, feedback, and reflections—in open, schema-versioned JSON and CSV formats."
  - id: SRQ-PTT-CORE-DATA-001-AC03
    statement: "Attached local files and screenshots are copied into an app-managed local vault attachments directory so full-vault backups and restores remain self-contained across machines and immune to external file moves or deletions."
---

# SRQ-PTT-CORE-DATA-001: Multi-Format Curated Exports & Open Multi-Year Vault Portability

## Statement

`PTT` shall enable users to share curated summaries via Markdown/clipboard and formatted PDF/HTML reports (with clear aggregate reconciliation for redacted items), while storing attached files inside an app-managed vault folder so open JSON/CSV + attachment backups remain completely self-contained across years and machines.

## Stakeholder Context

Because `PTT` is local-first and used across multi-year career horizons, users must never be locked into an opaque binary silo, suffer broken screenshot links after cleaning `~/Downloads`, or lose years of performance evidence when upgrading Macs or switching app implementations.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-CORE-POL-001]], [[BRQ-PTT-REPORT-BUS-001]], [[BRQ-PTT-REPORT-BUS-002]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-004]], [[clarification-ledger#Q-SRQ-007]], [[clarification-ledger#Q-UIUX-002]]
