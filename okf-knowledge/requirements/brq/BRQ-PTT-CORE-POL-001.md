---
document_type: requirement
id: BRQ-PTT-CORE-POL-001
layer: BRQ
product: PTT
feature: CORE
type: POL
number: "001"
title: "Individual Data Ownership & Non-Surveillance Privacy Governance"
status: provisional
priority: Critical
owner: "Product Owner"
upstream: []
downstream: []
constrained_by: []
linked_questions:
  - Q-DOM-003
  - Q-BUS-005
acceptance_criteria:
  - id: BRQ-PTT-CORE-POL-001-AC01
    statement: "All recorded time entries, work evidence, challenge logs, knowledge gaps, and peer/manager feedback notes remain locally stored and privately owned by the individual user on macOS by default."
  - id: BRQ-PTT-CORE-POL-001-AC02
    statement: "No recorded activity, category breakdown, or challenge entry is transmitted to managers, peers, or organizational systems without explicit user-initiated export or sharing."
  - id: BRQ-PTT-CORE-POL-001-AC03
    statement: "Users retain editorial control over what level of detail is included when generating shareable summaries for 1:1s or formal performance reviews."
---

# BRQ-PTT-CORE-POL-001: Individual Data Ownership & Non-Surveillance Privacy Governance

## Statement

`PTT` shall enforce a strict individual-owned, local-first data governance model in which all logged activities, time records, challenges, knowledge gaps, and feedback notes remain private to the user by default and are shared externally only through user-curated summaries or exports.

## Rationale & Business Context

For an educational time and evidence tracker to succeed, users must feel safe recording **unvarnished reality**—including personal knowledge gaps that need filling, interpersonal or cross-team communication challenges, heavy meeting loads, social/non-project time, and unplanned detours. If the tool behaves as automated management telemetry, users will self-censor or abandon honest logging, defeating the primary educational objective.

## Traceability Links

- **Approved Scope Clarifications:** [[clarification-ledger#Q-DOM-003]]
- **Open Refinement Questions:** [[clarification-ledger#Q-BUS-005]]
