---
document_type: requirement
id: BRQ-PTT-GOALS-BUS-002
layer: BRQ
product: PTT
feature: GOALS
type: BUS
number: "002"
title: "Continuous Goal-Evidence Accumulation & Unplanned Work Visibility"
status: provisional
priority: Critical
owner: "Product Owner"
upstream: []
downstream: []
constrained_by: []
linked_questions:
  - Q-DOM-004
  - Q-BUS-001
  - Q-BUS-002
acceptance_criteria:
  - id: BRQ-PTT-GOALS-BUS-002-AC01
    statement: "Logged work items and time records can be linked directly as incremental evidence toward one or more tracked goals over the course of the year."
  - id: BRQ-PTT-GOALS-BUS-002-AC02
    statement: "Work performed outside assigned goals is explicitly captured, surfaced, and quantified rather than omitted or forced into unrelated goal buckets."
  - id: BRQ-PTT-GOALS-BUS-002-AC03
    statement: "Users can compare the proportion and nature of goal-aligned work against non-goal work across any review period to identify scope drift or invisible workload."
---

# BRQ-PTT-GOALS-BUS-002: Continuous Goal-Evidence Accumulation & Unplanned Work Visibility

## Statement

`PTT` shall allow day-to-day work records and evidence to build up incrementally against tracked goals while explicitly surfacing and quantifying work completed outside assigned goals.

## Rationale & Business Context

A major pain point in goal-driven environments is **invisible or unplanned work**: production support, unscheduled stakeholder requests, mentoring, code reviews, interviewing, community/social contributions, and urgent firefighting. When a significant share of a person's week goes to work outside their formal annual goals, two things need to happen:
1. The individual learns early that non-goal commitments are crowding out formal goals (enabling proactive time management or goal renegotiation with management).
2. Unplanned contributions are preserved as concrete, defensible evidence of value delivered rather than appearing as a mysterious shortfall on assigned goals.

## Traceability Links

- **Approved Scope Clarifications:** [[clarification-ledger#Q-DOM-004]]
- **Open Refinement Questions:** [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-002]]
