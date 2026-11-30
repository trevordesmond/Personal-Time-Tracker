---
document_type: requirement
id: SYR-PTT-GOALS-UIUX-001
layer: SYR
product: PTT
feature: GOALS
type: UIUX
number: "001"
title: "Gate 1b UI State Contract for Interactive Goal Import Staging, Subset Selection, Inline Customization & Cycle Auto-Suggestion"
status: approved
priority: High
owner: "UI/UX Lead"
upstream:
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CORE-UIUX-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-ACC-001
linked_adrs:
  - ADR-002
linked_questions:
  - Q-BUS-008
  - Q-SRQ-008
  - Q-UIUX-003
parameters:
  import_modal_panes:
    - "CANDIDATE_SELECTION_LIST"
    - "CANDIDATE_CUSTOMIZATION_EDITOR"
  duplicate_resolution_modes:
    - "create_new"
    - "revise_existing"
    - "skip"
acceptance_criteria:
  - id: SYR-PTT-GOALS-UIUX-001-AC01
    statement: "Loading an external goal file (.xlsx, .md, .csv, or .json) opens an interactive two-pane staging view (CANDIDATE_SELECTION_LIST and CANDIDATE_CUSTOMIZATION_EDITOR) without writing to the vault until explicit user confirmation, allowing bulk or individual candidate selection so users can import only relevant rows from broad team spreadsheets."
  - id: SYR-PTT-GOALS-UIUX-001-AC02
    statement: "When the parsed file contains fiscal period metadata (e.g., FY27 September–August) that does not yet exist in performance_cycles, the staging view surfaces a suggested cycle banner allowing one-step creation/selection of that cycle and recalculates staged Q1–Q4 milestone target dates accordingly."
  - id: SYR-PTT-GOALS-UIUX-001-AC03
    statement: "Before committing, users can edit any staged candidate's title, goal_kind ('assigned' | 'personal_growth'), priority, Markdown description, extracted milestones, and duplicate resolution ('create_new' | 'revise_existing' | 'skip'); confirming commit refreshes DESKTOP_WORKSPACE and MENU_BAR_QUICK_CAPTURE goal pickers immediately."
---

# SYR-PTT-GOALS-UIUX-001: Gate 1b UI State Contract for Interactive Goal Import Staging, Subset Selection, Inline Customization & Cycle Auto-Suggestion

## Statement

The desktop goal workspace shall present an interactive two-pane Goal Import Staging & Customization view whenever a user imports an external `.xlsx`, `.md`, `.csv`, or `.json` file—enabling subset selection, one-click fiscal cycle creation from detected metadata, inline field/milestone editing, and duplicate merge control prior to vault persistence.

## Traceability Links

- **Upstream Capabilities:** [[CAP-PTT-GOALS-SVC-001]], [[CAP-PTT-CORE-UIUX-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-ACC-001]]
- **Governing ADRs:** [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]]
- **Approved Clarifications:** [[clarification-ledger#Q-BUS-008]], [[clarification-ledger#Q-SRQ-008]], [[clarification-ledger#Q-UIUX-003]]
