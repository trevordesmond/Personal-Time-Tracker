---
document_type: requirement
id: CAP-PTT-CHAL-SVC-001
layer: CAP
product: PTT
feature: CHAL
type: SVC
number: "001"
title: "Multi-Dimensional Challenge & Knowledge-Gap Tracker with Growth-Goal Promotion"
status: approved
priority: High
owner: "Architect"
upstream:
  - SRQ-PTT-CHAL-USER-001
downstream:
  - SYR-PTT-CHAL-FUNC-001
  - SYR-PTT-CORE-INT-001
constrained_by:
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-DOM-006
  - Q-BUS-003
  - Q-BUS-005
acceptance_criteria:
  - id: CAP-PTT-CHAL-SVC-001-AC01
    statement: "The challenge service records and queries challenges classified across Technical/Operational, Educational/Knowledge-Gap, and Communication/Coordination dimensions (plus custom tags), requiring only qualitative notes by default."
  - id: CAP-PTT-CHAL-SVC-001-AC02
    statement: "Challenge records optionally store blocked/lost duration, severity level, recurrence grouping, links to impacted work entries or goals, and 'Private / Exclude from Export' redaction flags."
  - id: CAP-PTT-CHAL-SVC-001-AC03
    statement: "The service supports promoting an Educational/Knowledge-Gap challenge into a linked personal growth goal or milestone while retaining traceability back to the originating challenge."
---

# CAP-PTT-CHAL-SVC-001: Multi-Dimensional Challenge & Knowledge-Gap Tracker with Growth-Goal Promotion

## Statement

`PTT` shall provide a challenge-tracking capability that captures technical, educational, and communication headwinds—with optional blocked-duration, severity, recurrence, and privacy redaction metadata—and converts identified knowledge gaps into linked personal growth goals or milestones.

## Traceability Links

- **Upstream Stakeholder Requirements:** [[SRQ-PTT-CHAL-USER-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-006]], [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-005]]
