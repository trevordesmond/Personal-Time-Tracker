---
document_type: requirement
id: SYR-PTT-FDBK-FUNC-001
layer: SYR
product: PTT
feature: FDBK
type: FUNC
number: "001"
title: "Manual Peer & Manager Feedback Persistence, Cross-Entity Linking & Redaction Flagging"
status: approved
priority: Medium
owner: "Architect"
upstream:
  - CAP-PTT-FDBK-SVC-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-DOM-003
  - Q-BUS-005
  - Q-SRQ-002
parameters:
  source_roles:
    - "peer"
    - "manager"
    - "stakeholder"
    - "self_other"
  link_target_types:
    - "goal"
    - "work_entry"
    - "challenge"
acceptance_criteria:
  - id: SYR-PTT-FDBK-FUNC-001-AC01
    statement: "Logging a feedback entry requires source_name, source_role ('peer' | 'manager' | 'stakeholder' | 'self_other'), received_date, and non-empty notes_md, while optionally accepting external_urls, managed file/screenshot attachments, and exclude_from_export (default 0)."
  - id: SYR-PTT-FDBK-FUNC-001-AC02
    statement: "Feedback entries link via feedback_links to 0..N verified goal, work_entry, or challenge IDs; referencing a non-existent target ID fails atomically with PTT-ERR-NOT-FOUND."
  - id: SYR-PTT-FDBK-FUNC-001-AC03
    statement: "Feedback entries with exclude_from_export=0 appear under linked goals and period summaries in both Full Vault and Redacted Export modes; entries with exclude_from_export=1 appear in Full Vault personal coaching views and are omitted completely from Redacted Export outputs."
---

# SYR-PTT-FDBK-FUNC-001: Manual Peer & Manager Feedback Persistence, Cross-Entity Linking & Redaction Flagging

## Statement

The feedback subsystem shall persist manually entered peer, manager, and stakeholder feedback with validated cross-entity links (`goal`, `work_entry`, `challenge`), optional URL and managed file attachments, and deterministic `exclude_from_export` filtering.

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-FDBK-SVC-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-TEST-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-003]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-SRQ-002]]
