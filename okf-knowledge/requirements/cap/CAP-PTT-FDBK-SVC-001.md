---
document_type: requirement
id: CAP-PTT-FDBK-SVC-001
layer: CAP
product: PTT
feature: FDBK
type: SVC
number: "001"
title: "Manual Peer & Manager Feedback Repository with Attribution, Attachments & Redaction"
status: approved
priority: Medium
owner: "Architect"
upstream:
  - SRQ-PTT-FDBK-USER-001
downstream:
  - SYR-PTT-FDBK-FUNC-001
  - SYR-PTT-CORE-INT-001
constrained_by:
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-DOM-003
  - Q-BUS-005
  - Q-SRQ-002
acceptance_criteria:
  - id: CAP-PTT-FDBK-SVC-001-AC01
    statement: "The feedback service stores manually entered peer, stakeholder, and management feedback records with source attribution, role/context, date received, Markdown notes, external URLs, and managed vault attachments."
  - id: CAP-PTT-FDBK-SVC-001-AC02
    statement: "Feedback records support many-to-many associations with goals, work entries, and growth/knowledge-gap areas, as well as per-record 'Private / Exclude from Export' flags."
---

# CAP-PTT-FDBK-SVC-001: Manual Peer & Manager Feedback Repository with Attribution, Attachments & Redaction

## Statement

`PTT` shall provide a standalone manual feedback repository storing attributed peer, stakeholder, and manager feedback—with rich Markdown, link, and vault-managed attachment support—linked to goals and work evidence with per-item export redaction controls.

## Traceability Links

- **Upstream Stakeholder Requirements:** [[SRQ-PTT-FDBK-USER-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-003]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-SRQ-002]]
