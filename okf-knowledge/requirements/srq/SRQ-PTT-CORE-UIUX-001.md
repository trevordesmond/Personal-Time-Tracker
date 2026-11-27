---
document_type: requirement
id: SRQ-PTT-CORE-UIUX-001
layer: SRQ
product: PTT
feature: CORE
type: UIUX
number: "001"
title: "Dual-Surface macOS Experience (Menu-Bar Quick Capture & Full Workspace) with Gentle Nudges"
status: approved
priority: Critical
owner: "UI/UX Lead"
upstream:
  - BRQ-PTT-CORE-BUS-001
  - BRQ-PTT-CORE-RISK-001
downstream:
  - CAP-PTT-CORE-UIUX-001
constrained_by: []
linked_questions:
  - Q-SRQ-001
  - Q-SRQ-005
acceptance_criteria:
  - id: SRQ-PTT-CORE-UIUX-001-AC01
    statement: "Users can invoke a lightweight macOS Menu Bar popover or configurable global keyboard shortcut from any active application to log work evidence, challenges, or timer actions without opening the main window."
  - id: SRQ-PTT-CORE-UIUX-001-AC02
    statement: "Users can open a full macOS Desktop Window workspace to manage goals and categories, inspect visual analytics, complete reflection prompts, and curate/export periodic or year-end summaries."
  - id: SRQ-PTT-CORE-UIUX-001-AC03
    statement: "Users can opt into user-scheduled macOS notifications (such as an end-of-day quick-log reminder or weekly reflection prompt), and the application emits zero unscheduled or nagging notifications when reminders are disabled."
---

# SRQ-PTT-CORE-UIUX-001: Dual-Surface macOS Experience (Menu-Bar Quick Capture & Full Workspace) with Gentle Nudges

## Statement

`PTT` shall provide macOS users with a dual-surface interaction model—combining a global-hotkey/Menu-Bar quick-capture utility for in-the-flow logging with a full Desktop Window workspace for deep review and goal planning—supported by strictly opt-in, user-scheduled macOS habit reminders.

## Stakeholder Context

Software engineers and busy staff lose momentum when logging an accomplishment or outage requires hunting for a window, navigating nested menus, and breaking concentration in an IDE or browser. Separating **fast capture** (seconds in a Menu Bar popover) from **reflective synthesis** (dedicated desktop workspace) keeps daily friction near zero while offering rich visual clarity during weekly, monthly, quarterly, and year-end reviews.

## Traceability Links

- **Upstream Business Requirements:** [[BRQ-PTT-CORE-BUS-001]], [[BRQ-PTT-CORE-RISK-001]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-001]], [[clarification-ledger#Q-SRQ-005]]
