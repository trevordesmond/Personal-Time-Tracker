---
document_type: requirement
id: BRQ-PTT-CHAL-BUS-001
layer: BRQ
product: PTT
feature: CHAL
type: BUS
number: "001"
title: "Multi-Dimensional Challenge & Knowledge-Gap Capture for Context and Growth"
status: provisional
priority: High
owner: "Product Owner"
upstream: []
downstream: []
constrained_by: []
linked_questions:
  - Q-DOM-006
  - Q-BUS-003
  - Q-BUS-005
acceptance_criteria:
  - id: BRQ-PTT-CHAL-BUS-001-AC01
    statement: "Users can capture and classify work challenges across distinct domains, including Technical/Operational disruptions (e.g., server outages, tooling failures), Educational/Knowledge gaps needing to be filled, and Communication/Coordination challenges."
  - id: BRQ-PTT-CHAL-BUS-001-AC02
    statement: "Captured challenges link to relevant time periods, work activities, or affected goals to provide objective retrospective context when delivery timelines or goal outcomes are impacted."
  - id: BRQ-PTT-CHAL-BUS-001-AC03
    statement: "Recurring challenges and logged knowledge gaps are surfaced for proactive follow-through—enabling users to turn knowledge gaps into personal learning actions/goals and escalate systemic technical or communication bottlenecks."
---

# BRQ-PTT-CHAL-BUS-001: Multi-Dimensional Challenge & Knowledge-Gap Capture for Context and Growth

## Statement

`PTT` shall enable individuals to record, categorize, and track challenges encountered in their work—including technical disruptions, educational or knowledge gaps, and communication challenges—so that users gain both objective retrospective context for goal reviews and actionable insight for personal skill building and blocker escalation.

## Rationale & Business Context

Work output alone never tells the whole story. An engineer or staff member may spend days blocked by unstable environments/servers going down, navigating cross-team communication bottlenecks, or ramping up through an unfamiliar technical or domain knowledge gap. Capturing challenges as first-class records delivers dual business value:
1. **Fair retrospective context:** Preserves factual evidence of headwinds and how they were navigated when reviewing goal attainment.
2. **Proactive self-improvement & escalation:** Turns repeated "knowledge gap" entries into concrete learning priorities and provides data to justify fixing recurring infrastructure or process friction.

## Traceability Links

- **Approved Scope Clarifications:** [[clarification-ledger#Q-DOM-006]]
- **Open Refinement Questions:** [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-005]]
