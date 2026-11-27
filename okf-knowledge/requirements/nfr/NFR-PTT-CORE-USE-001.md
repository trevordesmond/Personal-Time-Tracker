---
document_type: requirement
id: NFR-PTT-CORE-USE-001
layer: NFR
product: PTT
feature: CORE
type: USE
number: "001"
title: "Low-Friction Quick-Log Interaction Budget & Export Redaction Clarity"
status: approved
priority: High
owner: "UI/UX Lead"
upstream: []
downstream: []
constrains:
  - CAP-PTT-CORE-UIUX-001
  - CAP-PTT-TIMELOG-SVC-001
  - SYR-PTT-CORE-UIUX-001
  - SYR-PTT-REPORT-UIUX-001
linked_adrs:
  - ADR-002
linked_questions:
  - Q-DOM-005
  - Q-SRQ-001
  - Q-UIUX-002
parameters:
  max_mandatory_quick_log_fields: 3
  max_keyboard_tab_stops_to_submit: 4
acceptance_criteria:
  - id: NFR-PTT-CORE-USE-001-AC01
    statement: "Submitting a default Quick Log requires at most 3 user inputs (title/summary, primary category—pre-populated with smart last-used default—and effort duration preset/minutes) and at most 4 keyboard tab stops from open to submit."
  - id: NFR-PTT-CORE-USE-001-AC02
    statement: "Every export confirmation view displays explicit counts of included vs. redacted items and reconciled total hours prior to writing to clipboard or disk."
---

# NFR-PTT-CORE-USE-001: Low-Friction Quick-Log Interaction Budget & Export Redaction Clarity

## Statement

`PTT` shall constrain default Quick Log entry to at most `3` required inputs and `<= 4` keyboard focus stops (with pre-populated defaults), and shall present explicit included/redacted item counts and hour totals prior to any external export.

## Traceability Links

- **Constrains:** [[CAP-PTT-CORE-UIUX-001]], [[CAP-PTT-TIMELOG-SVC-001]], [[SYR-PTT-CORE-UIUX-001]], [[SYR-PTT-REPORT-UIUX-001]]
- **Governing ADRs:** [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-005]], [[clarification-ledger#Q-SRQ-001]], [[clarification-ledger#Q-UIUX-002]]
