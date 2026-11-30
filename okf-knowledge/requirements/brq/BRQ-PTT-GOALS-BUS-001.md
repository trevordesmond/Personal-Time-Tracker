---
document_type: requirement
id: BRQ-PTT-GOALS-BUS-001
layer: BRQ
product: PTT
feature: GOALS
type: BUS
number: "001"
title: "Dynamic Annual & Personal Growth Goal Lifecycle"
status: approved
priority: Critical
owner: "Product Owner"
upstream: []
downstream:
  - SRQ-PTT-GOALS-USER-001
  - SRQ-PTT-CHAL-USER-001
constrained_by: []
linked_questions:
  - Q-DOM-004
  - Q-BUS-004
  - Q-BUS-008
acceptance_criteria:
  - id: BRQ-PTT-GOALS-BUS-001-AC01
    statement: "Users can record their assigned annual goals at the start of a configurable performance/fiscal review cycle (defaulting to January–December, adaptable to any start month) with clear target outcomes and priorities."
  - id: BRQ-PTT-GOALS-BUS-001-AC02
    statement: "Users can evolve goals mid-cycle—adding new goals, adjusting scope/priority, or retiring superseded goals—while preserving the history and evidence already accumulated against changed goals."
  - id: BRQ-PTT-GOALS-BUS-001-AC03
    statement: "Users can define and track self-directed personal or educational growth goals alongside formally assigned organizational goals, and retain completed review cycles across multiple years."
  - id: BRQ-PTT-GOALS-BUS-001-AC04
    statement: "Users can import and tailor relevant goals and quarterly milestones from external team goal spreadsheets and personal SMART-goal documents instead of re-entering them manually."
---

# BRQ-PTT-GOALS-BUS-001: Dynamic Annual & Personal Growth Goal Lifecycle

## Statement

`PTT` shall enable individuals to define their assigned goals within configurable annual/fiscal performance cycles, adapt those goals mid-cycle as priorities evolve, maintain self-directed personal development goals alongside formal objectives, and retain multi-year goal history without losing continuity.

## Rationale & Business Context

Although organizations assign formal goals on annual cycles (which often follow fiscal rather than calendar start months, such as April–March or July–June), engineering and business realities frequently change mid-year due to re-orgs, shifting product roadmaps, urgent technical initiatives, or newly discovered skill needs. Supporting configurable performance cycles, mid-year goal evolution with preserved evidence, and multi-year retention ensures pivots and personal growth targets are accurately represented year after year.

## Traceability Links

- **Approved Clarifications:** [[clarification-ledger#Q-DOM-004]], [[clarification-ledger#Q-BUS-004]]
