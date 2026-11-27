---
document_type: requirement
id: BRQ-PTT-CORE-POL-001
layer: BRQ
product: PTT
feature: CORE
type: POL
number: "001"
title: "Individual Data Ownership & Non-Surveillance Privacy Governance"
status: approved
priority: Critical
owner: "Product Owner"
upstream: []
downstream:
  - SRQ-PTT-CORE-SEC-001
  - SRQ-PTT-CORE-DATA-001
constrained_by: []
linked_questions:
  - Q-DOM-003
  - Q-BUS-005
  - Q-BUS-006
acceptance_criteria:
  - id: BRQ-PTT-CORE-POL-001-AC01
    statement: "All recorded time entries, work evidence, challenge logs, knowledge gaps, and peer/manager feedback notes remain locally stored and privately owned by the individual user on macOS by default."
  - id: BRQ-PTT-CORE-POL-001-AC02
    statement: "No recorded activity, category breakdown, challenge entry, or AI prompt payload is transmitted to managers, peers, or external cloud services without explicit user-initiated action."
  - id: BRQ-PTT-CORE-POL-001-AC03
    statement: "Users can flag specific notes, challenges, knowledge gaps, or feedback items as 'Private / Exclude from Export' so curated external summaries omit sensitive narrative details while preserving accurate aggregate time and category totals."
  - id: BRQ-PTT-CORE-POL-001-AC04
    statement: "Optional LLM summarization and coaching capabilities operate locally on the user's macOS machine (or user-designated local endpoint) so private work logs remain within the user's trust boundary."
---

# BRQ-PTT-CORE-POL-001: Individual Data Ownership & Non-Surveillance Privacy Governance

## Statement

`PTT` shall enforce a strict individual-owned, local-first data governance model—including local-only execution for optional AI coaching/summarization and item-level `Private / Exclude from Export` redaction controls—so that all logged activities, challenges, knowledge gaps, and feedback remain private by default and are shared externally only as user-curated summaries.

## Rationale & Business Context

For an educational time and evidence tracker to succeed, users must feel safe recording **unvarnished reality**—including personal knowledge gaps that need filling, interpersonal or cross-team communication challenges, heavy meeting loads, social/non-project time, and unplanned detours. Protecting local-first storage, keeping optional LLM coaching on-device, and providing per-item export redaction (without distorting aggregate category/time totals) ensures users can keep candid personal notes in the same vault used to generate manager-ready reports.

## Traceability Links

- **Approved Clarifications:** [[clarification-ledger#Q-DOM-003]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-BUS-006]]
