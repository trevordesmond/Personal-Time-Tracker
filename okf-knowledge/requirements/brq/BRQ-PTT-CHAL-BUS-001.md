---
document_type: requirement
id: BRQ-PTT-CHAL-BUS-001
layer: BRQ
product: PTT
feature: CHAL
type: BUS
number: "001"
title: "Multi-Dimensional Challenge & Knowledge-Gap Capture for Context and Growth"
status: approved
priority: High
owner: "Product Owner"
upstream: []
downstream:
  - SRQ-PTT-CHAL-USER-001
constrained_by: []
linked_questions:
  - Q-DOM-006
  - Q-BUS-003
  - Q-BUS-005
acceptance_criteria:
  - id: BRQ-PTT-CHAL-BUS-001-AC01
    statement: "Users can capture and classify work challenges across distinct domains, including Technical/Operational disruptions (e.g., server outages, tooling failures), Educational/Knowledge gaps needing to be filled, and Communication/Coordination challenges."
  - id: BRQ-PTT-CHAL-BUS-001-AC02
    statement: "Challenge entries require only qualitative context by default, while optionally capturing quantitative impact—blocked/lost duration, severity, and recurrence—linked to affected time periods, activities, or goals."
  - id: BRQ-PTT-CHAL-BUS-001-AC03
    statement: "Recurring challenges and logged knowledge gaps are surfaced for proactive follow-through—enabling users to turn knowledge gaps into personal learning actions/goals and quantify systemic bottlenecks—while supporting 'Private / Exclude from Export' redaction on sensitive entries."
---

# BRQ-PTT-CHAL-BUS-001: Multi-Dimensional Challenge & Knowledge-Gap Capture for Context and Growth

## Statement

`PTT` shall enable individuals to record, categorize, and optionally quantify the impact of challenges encountered in their work—including technical disruptions, educational or knowledge gaps, and communication challenges—supporting both retrospective review context (with privacy redaction controls) and proactive skill building or systemic blocker escalation.

## Rationale & Business Context

Work output alone never tells the whole story. An engineer or staff member may spend days blocked by unstable environments/servers going down, navigating cross-team communication bottlenecks, or ramping up through an unfamiliar technical or domain knowledge gap. Combining low-friction qualitative notes with optional blocked-duration, severity, and recurrence tracking—plus privacy redaction for candid personal notes—gives users both quantitative proof of operational headwinds and a safe space to turn personal skill gaps into growth plans.

## Traceability Links

- **Approved Clarifications:** [[clarification-ledger#Q-DOM-006]], [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-005]]
