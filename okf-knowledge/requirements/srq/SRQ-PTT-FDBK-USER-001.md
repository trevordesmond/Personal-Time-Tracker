---
document_type: requirement
id: SRQ-PTT-FDBK-USER-001
layer: SRQ
product: PTT
feature: FDBK
type: USER
number: "001"
title: "Manual Peer & Manager Feedback Entry, Evidence Attachments & Goal Linking"
status: approved
priority: Medium
owner: "Product Owner"
upstream:
  - BRQ-PTT-FDBK-BUS-001
downstream:
  - CAP-PTT-FDBK-SVC-001
constrained_by: []
linked_questions:
  - Q-DOM-003
  - Q-BUS-005
  - Q-SRQ-002
acceptance_criteria:
  - id: SRQ-PTT-FDBK-USER-001-AC01
    statement: "Users can manually enter qualitative feedback from peers, stakeholders, or managers with source attribution, role/context, date received, Markdown notes, and optional URL or local screenshot/file references."
  - id: SRQ-PTT-FDBK-USER-001-AC02
    statement: "Feedback entries can link to one or more goals, specific work entries, or personal growth/knowledge-gap areas."
  - id: SRQ-PTT-FDBK-USER-001-AC03
    statement: "Users can mark constructive or sensitive feedback entries 'Private / Exclude from Export' so they remain visible in personal coaching views while excluded from shared review packages."
---

# SRQ-PTT-FDBK-USER-001: Manual Peer & Manager Feedback Entry, Evidence Attachments & Goal Linking

## Statement

`PTT` shall enable users to manually record peer, stakeholder, and management feedback—with source attribution, date, Markdown notes, and optional link/screenshot references—linked to goals, work accomplishments, or growth areas, with per-entry export redaction support.

## Stakeholder Context

Praise in a Slack thread, code-review kudos, or candid 1:1 coaching from a manager is easy to lose over a 12-month performance cycle. Manual feedback entry with optional screenshot/link references and goal linking keeps external recognition and constructive coaching right next to the work it relates to.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-FDBK-BUS-001]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-003]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-SRQ-002]]
