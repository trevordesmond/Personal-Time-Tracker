---
document_type: requirement
id: BRQ-PTT-TIMELOG-BUS-001
layer: BRQ
product: PTT
feature: TIMELOG
type: BUS
number: "001"
title: "Categorized Time Allocation & Role-Adaptable Capture Granularity"
status: provisional
priority: Critical
owner: "Product Owner"
upstream: []
downstream: []
constrained_by: []
linked_questions:
  - Q-DOM-005
  - Q-DOM-007
  - Q-BUS-001
acceptance_criteria:
  - id: BRQ-PTT-TIMELOG-BUS-001-AC01
    statement: "Users can record and classify where their time goes across high-level work categories including Meetings, Project-Specific, Technical, and Social/Community activities."
  - id: BRQ-PTT-TIMELOG-BUS-001-AC02
    statement: "Category structures work effectively out-of-the-box for software engineers while remaining adaptable to non-engineering staff workflows."
  - id: BRQ-PTT-TIMELOG-BUS-001-AC03
    statement: "Users can record activities at low friction by default (summary effort blocks and outcome notes) or opt into finer time and sub-category granularity according to personal preference."
---

# BRQ-PTT-TIMELOG-BUS-001: Categorized Time Allocation & Role-Adaptable Capture Granularity

## Statement

`PTT` shall enable individuals to record work activities and classify where their time goes across high-level categories—such as Meetings, Project-Specific work, Technical tasks, and Social/Community items—with low-friction capture by default and optional deeper granularity tailored to engineering and general staff needs.

## Rationale & Business Context

Understanding *how* time is spent requires viewing work through consistent activity lenses rather than an unstructured stream of notes. When someone feels unproductive despite working long hours, high-level category distribution reveals whether deep project/technical focus is being fragmented by meetings, context switching, or social/administrative commitments. Keeping default capture lightweight while permitting power-user granularity ensures the tool adapts to different working styles across engineering and wider staff functions.

## Traceability Links

- **Approved Scope Clarifications:** [[clarification-ledger#Q-DOM-005]], [[clarification-ledger#Q-DOM-007]]
- **Open Refinement Questions:** [[clarification-ledger#Q-BUS-001]]
