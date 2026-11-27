---
document_type: requirement
id: SRQ-PTT-CORE-DATA-001
layer: SRQ
product: PTT
feature: CORE
type: DATA
number: "001"
title: "Multi-Format Curated Exports & Open Multi-Year Vault Portability"
status: provisional
priority: High
owner: "Product Owner"
upstream:
  - BRQ-PTT-CORE-POL-001
  - BRQ-PTT-REPORT-BUS-001
  - BRQ-PTT-REPORT-BUS-002
downstream: []
constrained_by: []
linked_questions:
  - Q-SRQ-004
  - Q-SRQ-007
  - Q-UIUX-002
acceptance_criteria:
  - id: SRQ-PTT-CORE-DATA-001-AC01
    statement: "Users can export curated weekly, monthly, quarterly, and year-end summaries as clean Markdown (including one-click clipboard copy) and formatted PDF or HTML documents."
  - id: SRQ-PTT-CORE-DATA-001-AC02
    statement: "Users can export and back up their complete multi-year personal dataset—including goals, goal revisions, work entries, categories, challenges, feedback, and reflections—in open, documented JSON and CSV formats."
  - id: SRQ-PTT-CORE-DATA-001-AC03
    statement: "Vault backups and restores preserve referential links across goals, work evidence, feedback, challenges, and attached local artifacts according to the approved attachment storage policy."
---

# SRQ-PTT-CORE-DATA-001: Multi-Format Curated Exports & Open Multi-Year Vault Portability

## Statement

`PTT` shall enable users to share curated summaries via Markdown/clipboard and formatted PDF/HTML reports, while providing complete multi-year personal data portability and backup via open JSON and CSV exports.

## Stakeholder Context

Because `PTT` is local-first and used across multi-year career horizons, users must never be locked into an opaque binary silo or risk losing years of performance evidence when upgrading Macs. Simultaneously, review preparation requires frictionless copy-paste Markdown for internal HR portals alongside clean PDF/HTML documents for 1:1 or portfolio sharing.

## Unresolved Blockers (`OPEN`)

- **`Q-SRQ-007` (OPEN — Owner: `Product Owner`):** Decide whether attached local files/screenshots are copied into a managed vault directory or referenced via macOS file bookmarks/paths.
- **`Q-UIUX-002` (OPEN — Owner: `UI/UX Lead`):** Define redaction preview and aggregate hour reconciliation presentation in exported reports.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-CORE-POL-001]], [[BRQ-PTT-REPORT-BUS-001]], [[BRQ-PTT-REPORT-BUS-002]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-004]]
- **Open Clarifications:** [[clarification-ledger#Q-SRQ-007]], [[clarification-ledger#Q-UIUX-002]]
