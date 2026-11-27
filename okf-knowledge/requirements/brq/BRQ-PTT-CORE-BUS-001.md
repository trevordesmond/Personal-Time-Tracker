---
document_type: requirement
id: BRQ-PTT-CORE-BUS-001
layer: BRQ
product: PTT
feature: CORE
type: BUS
number: "001"
title: "Educational Personal Time Awareness & Sustainable Work Recording"
status: provisional
priority: Critical
owner: "Product Owner"
upstream: []
downstream: []
constrained_by: []
linked_questions:
  - Q-DOM-001
  - Q-DOM-005
  - Q-DOM-007
  - Q-BUS-006
acceptance_criteria:
  - id: BRQ-PTT-CORE-BUS-001-AC01
    statement: "Personal Time Tracker operates as a dedicated macOS desktop application enabling an individual contributor to record work activities, effort, and outcomes across their working week."
  - id: BRQ-PTT-CORE-BUS-001-AC02
    statement: "Default capture and review workflows are educational rather than punitive, helping the user observe discrepancies between intended priorities and actual time spent."
  - id: BRQ-PTT-CORE-BUS-001-AC03
    statement: "Terminology, default categories, and examples serve software engineers out-of-the-box while remaining general and customizable enough for non-engineering staff roles."
---

# BRQ-PTT-CORE-BUS-001: Educational Personal Time Awareness & Sustainable Work Recording

## Statement

**Personal Time Tracker (`PTT`)** shall provide a macOS desktop educational productivity tool—tailored primarily for engineering professionals while remaining adaptable for any staff role—so that individuals can understand where their working time actually goes and develop consistent, sustainable habits for recording the work they perform.

## Rationale & Business Context

Many professionals finish weeks, quarters, and performance cycles struggling to recall what they delivered, why planned objectives shifted, or where capacity was absorbed. Traditional corporate timesheets optimize for billing or management surveillance rather than personal learning, leading to resentment or inaccurate "friday afternoon guesswork."

`PTT` addresses this gap from an **educational and self-coaching perspective**: empowering individuals to build objective awareness of their time investment, capture concrete evidence of achievements as they happen, and make deliberate adjustments to how they manage their time.

## Traceability Links

- **Governing Decisions:** [[ADR-001-markdown-canonical-knowledge-format|ADR-001]]
- **Approved Scope Clarifications:** [[clarification-ledger#Q-DOM-001]], [[clarification-ledger#Q-DOM-005]], [[clarification-ledger#Q-DOM-007]]
- **Open Refinement Questions:** [[clarification-ledger#Q-BUS-006]]
