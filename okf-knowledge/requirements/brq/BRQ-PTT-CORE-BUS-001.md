---
document_type: requirement
id: BRQ-PTT-CORE-BUS-001
layer: BRQ
product: PTT
feature: CORE
type: BUS
number: "001"
title: "Educational Personal Time Awareness & Sustainable Work Recording"
status: approved
priority: Critical
owner: "Product Owner"
upstream: []
downstream:
  - SRQ-PTT-CORE-UIUX-001
  - SRQ-PTT-CORE-ACC-001
  - SRQ-PTT-REPORT-USER-001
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
    statement: "Educational guidance in v1 combines objective visual time/goal drift analytics, structured periodic self-reflection prompts, and optional local LLM summarization/coaching without punitive timesheet enforcement."
  - id: BRQ-PTT-CORE-BUS-001-AC03
    statement: "Terminology, default categories, and examples serve software engineers out-of-the-box while remaining general and user-customizable for non-engineering staff roles."
---

# BRQ-PTT-CORE-BUS-001: Educational Personal Time Awareness & Sustainable Work Recording

## Statement

**Personal Time Tracker (`PTT`)** shall provide a macOS desktop educational productivity tool—tailored primarily for engineering professionals while remaining adaptable for any staff role—that combines objective visual analytics, structured reflection prompts, and optional local LLM coaching/summarization so individuals can understand where their working time goes and build sustainable habits for recording their work.

## Rationale & Business Context

Many professionals finish weeks, quarters, and performance cycles struggling to recall what they delivered, why planned objectives shifted, or where capacity was absorbed. Traditional corporate timesheets optimize for billing or management surveillance rather than personal learning, leading to resentment or inaccurate "friday afternoon guesswork."

`PTT` addresses this gap from an **educational and self-coaching perspective**: empowering individuals to build objective awareness of their time investment, reflect regularly through guided prompts, optionally leverage local on-device AI to synthesize raw notes into clear insights, and make deliberate adjustments to how they manage their time.

## Traceability Links

- **Governing Decisions:** [[ADR-001-markdown-canonical-knowledge-format|ADR-001]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-001]], [[clarification-ledger#Q-DOM-005]], [[clarification-ledger#Q-DOM-007]], [[clarification-ledger#Q-BUS-006]]
