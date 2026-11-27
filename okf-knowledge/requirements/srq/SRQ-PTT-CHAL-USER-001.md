---
document_type: requirement
id: SRQ-PTT-CHAL-USER-001
layer: SRQ
product: PTT
feature: CHAL
type: USER
number: "001"
title: "Challenge & Knowledge-Gap Logging, Impact Metrics & Growth Action Conversion"
status: approved
priority: High
owner: "Product Owner"
upstream:
  - BRQ-PTT-CHAL-BUS-001
  - BRQ-PTT-GOALS-BUS-001
downstream:
  - CAP-PTT-CHAL-SVC-001
constrained_by: []
linked_questions:
  - Q-DOM-006
  - Q-BUS-003
  - Q-BUS-005
acceptance_criteria:
  - id: SRQ-PTT-CHAL-USER-001-AC01
    statement: "Users can log challenges across Technical/Operational, Educational/Knowledge-Gap, and Communication/Coordination dimensions (plus custom tags) with fast qualitative notes by default."
  - id: SRQ-PTT-CHAL-USER-001-AC02
    statement: "Users can optionally record blocked/lost duration, severity level, and recurrence links on challenges, associating them with affected work entries or goals."
  - id: SRQ-PTT-CHAL-USER-001-AC03
    statement: "Users can promote an identified Educational/Knowledge-Gap challenge into a tracked personal growth goal or learning milestone, and mark sensitive challenges 'Private / Exclude from Export'."
---

# SRQ-PTT-CHAL-USER-001: Challenge & Knowledge-Gap Logging, Impact Metrics & Growth Action Conversion

## Statement

`PTT` shall enable users to record technical, educational, and communication challenges with optional blocked-duration/severity/recurrence metrics, link them to impacted goals or activities, and convert logged knowledge gaps directly into tracked personal growth goals or milestones.

## Stakeholder Context

When servers go down, cross-team dependencies stall, or an engineer encounters an unfamiliar domain, capturing the event in seconds—and optionally tagging how much time was blocked—builds objective evidence for retrospectives and 1:1s. Promoting knowledge gaps directly into personal learning goals turns moments of friction into structured career growth.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-CHAL-BUS-001]], [[BRQ-PTT-GOALS-BUS-001]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-006]], [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-005]]
