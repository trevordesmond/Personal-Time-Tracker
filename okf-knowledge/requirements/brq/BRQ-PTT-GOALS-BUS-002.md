---
document_type: requirement
id: BRQ-PTT-GOALS-BUS-002
layer: BRQ
product: PTT
feature: GOALS
type: BUS
number: "002"
title: "Continuous Goal-Evidence Accumulation & Unplanned Work Visibility"
status: approved
priority: Critical
owner: "Product Owner"
upstream: []
downstream:
  - SRQ-PTT-GOALS-USER-001
constrained_by: []
linked_questions:
  - Q-DOM-004
  - Q-BUS-001
  - Q-BUS-002
  - Q-BUS-007
acceptance_criteria:
  - id: BRQ-PTT-GOALS-BUS-002-AC01
    statement: "Each logged work item can link as incremental evidence toward zero, one, or multiple goals simultaneously (such as advancing a project delivery goal while also evidencing a personal learning goal) without double-counting total logged effort."
  - id: BRQ-PTT-GOALS-BUS-002-AC02
    statement: "Work performed outside assigned goals is explicitly surfaced and can be classified across unplanned work sub-types (such as Operational/Keep-the-Lights-On, Mentoring/Citizenship, Ad-Hoc Interruption, and Administrative Overhead, plus user-customizable unplanned buckets) while remaining optional during quick capture."
  - id: BRQ-PTT-GOALS-BUS-002-AC03
    statement: "Users can compare the proportion and composition of goal-aligned work against categorized unplanned/non-goal work across any review period to distinguish high-value unplanned contributions from preventable distractions."
---

# BRQ-PTT-GOALS-BUS-002: Continuous Goal-Evidence Accumulation & Unplanned Work Visibility

## Statement

`PTT` shall allow day-to-day work records and evidence to link toward one or multiple tracked goals without double-counting effort, while explicitly surfacing, quantifying, and categorizing work completed outside assigned goals.

## Rationale & Business Context

A major pain point in goal-driven environments is **invisible or unplanned work**: production support, unscheduled stakeholder requests, mentoring, code reviews, interviewing, community/social contributions, and urgent firefighting. Simultaneously, a single piece of work often advances both an assigned delivery objective and a personal growth goal. By separating **single-primary-category time accounting** from **multi-goal evidence linking**—and allowing unplanned work to be categorized into meaningful buckets—individuals spot scope drift early and retain defensible evidence of both goal and non-goal value delivered.

## Traceability Links

- **Approved Clarifications:** [[clarification-ledger#Q-DOM-004]], [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-002]], [[clarification-ledger#Q-BUS-007]]
