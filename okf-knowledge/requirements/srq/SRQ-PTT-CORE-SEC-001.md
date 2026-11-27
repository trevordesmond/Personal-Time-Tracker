---
document_type: requirement
id: SRQ-PTT-CORE-SEC-001
layer: SRQ
product: PTT
feature: CORE
type: SEC
number: "001"
title: "Transparent Local Trust Boundary & Pre-Export Redaction Assurance"
status: provisional
priority: Critical
owner: "Product Owner"
upstream:
  - BRQ-PTT-CORE-POL-001
downstream: []
constrained_by: []
linked_questions:
  - Q-DOM-003
  - Q-BUS-005
  - Q-BUS-006
  - Q-UIUX-002
acceptance_criteria:
  - id: SRQ-PTT-CORE-SEC-001-AC01
    statement: "Users can inspect where their local vault data resides on macOS and verify that PTT performs zero background telemetry or cloud synchronization."
  - id: SRQ-PTT-CORE-SEC-001-AC02
    statement: "When optional LLM coaching/summarization is enabled, the user can clearly see and configure the local model endpoint/runtime and confirm that private entries marked 'Private / Exclude from Export' respect user redaction preferences."
  - id: SRQ-PTT-CORE-SEC-001-AC03
    statement: "Before copying or exporting any shareable report, users are shown a clear redaction preview confirming which private notes, challenges, or feedback items are excluded while aggregate category and effort totals remain accurate."
---

# SRQ-PTT-CORE-SEC-001: Transparent Local Trust Boundary & Pre-Export Redaction Assurance

## Statement

`PTT` shall give the individual user explicit visibility and control over their local macOS data storage boundary, local-only AI coaching configuration, and pre-export privacy redaction preview before any curated report leaves the application.

## Stakeholder Context

Psychological safety requires more than an internal technical guarantee—the user must *see and trust* that candid notes about knowledge gaps, burnout risks, or communication friction will never accidentally paste into a manager 1:1 document or year-end review portal.

## Unresolved Blocker (`OPEN`)

- **`Q-UIUX-002` (OPEN — Owner: `UI/UX Lead`):** Define exact pre-export redaction preview UX and how aggregate category/goal hours reconcile visually when individual supporting entries are redacted.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-CORE-POL-001]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-003]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-BUS-006]]
- **Open Clarifications:** [[clarification-ledger#Q-UIUX-002]]
