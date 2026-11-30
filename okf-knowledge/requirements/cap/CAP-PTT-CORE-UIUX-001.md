---
document_type: requirement
id: CAP-PTT-CORE-UIUX-001
layer: CAP
product: PTT
feature: CORE
type: UIUX
number: "001"
title: "Dual-Surface Desktop & Quick-Capture Shell with Keyboard-Complete Accessibility & Gentle Nudges"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - SRQ-PTT-CORE-UIUX-001
  - SRQ-PTT-CORE-ACC-001
downstream:
  - SYR-PTT-CORE-UIUX-001
  - SYR-PTT-REPORT-UIUX-001
  - SYR-PTT-GOALS-UIUX-001
constrained_by:
  - NFR-PTT-CORE-PERF-001
  - NFR-PTT-CORE-USE-001
  - NFR-PTT-CORE-ACC-001
linked_adrs:
  - ADR-002
linked_questions:
  - Q-SRQ-001
  - Q-SRQ-005
  - Q-UIUX-003
  - Q-ARC-001
  - Q-ARC-004
acceptance_criteria:
  - id: CAP-PTT-CORE-UIUX-001-AC01
    statement: "The application provides a persistent macOS menu-bar / global-hotkey quick-capture surface alongside a full desktop workspace window sharing the same live local vault state."
  - id: CAP-PTT-CORE-UIUX-001-AC02
    statement: "All capture, navigation, and review controls support keyboard-complete operation, screen-reader accessibility labels, and macOS Light/Dark/High-Contrast appearance modes."
  - id: CAP-PTT-CORE-UIUX-001-AC03
    statement: "An opt-in local notification scheduler delivers user-configured habit and reflection reminders and emits zero notifications when disabled."
---

# CAP-PTT-CORE-UIUX-001: Dual-Surface Desktop & Quick-Capture Shell with Keyboard-Complete Accessibility & Gentle Nudges

## Statement

`PTT` shall provide a dual-surface macOS application shell—comprising an instant global-shortcut / menu-bar quick-capture utility, a full desktop analytical/review workspace, keyboard-complete accessible controls, and an opt-in local reminder scheduler—operating coherently against the user's local vault.

## Architectural Boundary

Per [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]], this capability defines the required desktop presentation and interaction surfaces independent of the underlying UI framework implementation.

## Traceability Links

- **Upstream Stakeholder Requirements:** [[SRQ-PTT-CORE-UIUX-001]], [[SRQ-PTT-CORE-ACC-001]]
- **Governing ADRs:** [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-001]], [[clarification-ledger#Q-SRQ-005]], [[clarification-ledger#Q-ARC-001]], [[clarification-ledger#Q-ARC-004]]
