---
document_type: requirement
id: BRQ-PTT-TIMELOG-BUS-001
layer: BRQ
product: PTT
feature: TIMELOG
type: BUS
number: "001"
title: "Categorized Time Allocation & Role-Adaptable Capture Granularity"
status: approved
priority: Critical
owner: "Product Owner"
upstream: []
downstream:
  - SRQ-PTT-TIMELOG-USER-001
constrained_by: []
linked_questions:
  - Q-DOM-005
  - Q-DOM-007
  - Q-BUS-001
  - Q-BUS-007
acceptance_criteria:
  - id: BRQ-PTT-TIMELOG-BUS-001-AC01
    statement: "Every logged work item attributes its time/effort to exactly one primary category so category totals are mutually exclusive and never double-counted, even when the item links to multiple goals."
  - id: BRQ-PTT-TIMELOG-BUS-001-AC02
    statement: "Out-of-the-box primary categories cover Meetings, Project-Specific, Technical, and Social/Community activities—serving software engineers immediately while remaining role-general."
  - id: BRQ-PTT-TIMELOG-BUS-001-AC03
    statement: "End users can customize categories by creating, renaming, and organizing custom category buckets beyond the shipped defaults."
  - id: BRQ-PTT-TIMELOG-BUS-001-AC04
    statement: "Users can record activities at low friction by default (summary effort blocks and outcome notes) or opt into finer time and sub-category granularity according to personal preference."
---

# BRQ-PTT-TIMELOG-BUS-001: Categorized Time Allocation & Role-Adaptable Capture Granularity

## Statement

`PTT` shall enable individuals to record work activities against a single primary category per entry—shipping with defaults such as Meetings, Project-Specific, Technical, and Social/Community items while supporting full end-user category customization and user-selectable capture granularity.

## Rationale & Business Context

Understanding *how* time is spent requires viewing work through consistent, non-overlapping primary category buckets rather than an unstructured stream of notes. Assigning one primary category per logged entry ensures category time summaries always reconcile cleanly to 100% of logged effort, while user-created custom buckets and optional finer granularity let both software engineers and non-engineering staff tailor the taxonomy to their exact role.

## Traceability Links

- **Approved Clarifications:** [[clarification-ledger#Q-DOM-005]], [[clarification-ledger#Q-DOM-007]], [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-007]]
