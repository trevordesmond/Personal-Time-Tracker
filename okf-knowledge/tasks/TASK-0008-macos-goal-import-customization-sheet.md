---
document_type: task_packet
task_id: TASK-0008
change_id: CHG-2026-002
title: "Implement Interactive macOS Goal Import Staging, Subset Selection & Customization Sheet"
phase: "v0.2.0 — Native macOS Presentation"
status: completed
owner: "Agent Supervisor / Engineer"
target_repo: "apps/macos-swiftui"
depends_on_tasks:
  - TASK-0006
  - TASK-0007
linked_requirements:
  - SYR-PTT-GOALS-UIUX-001
  - NFR-PTT-CORE-ACC-001
linked_adrs:
  - ADR-002
blocking_questions:
  - Q-BUS-008
  - Q-SRQ-008
  - Q-UIUX-003
read_only_paths:
  - "okf-knowledge/requirements/**"
  - "okf-knowledge/adr/**"
  - "apps/macos-swiftui/Sources/PTTCore/**"
writable_paths:
  - "apps/macos-swiftui/Sources/PTTMacApp/**"
  - "apps/macos-swiftui/Tests/PTTMacAppTests/**"
prohibited_paths:
  - "okf-knowledge/**"
  - "tests/sdet-contract/**"
  - "tools/**"
verification_command: "python3 tools/pipeline_gate_runner.py --verify-task TASK-0008 && swift test --package-path apps/macos-swiftui"
execution_budget:
  max_retries: 3
  timeout_minutes: 45
---

# TASK-0008: Implement Interactive macOS Goal Import Staging, Subset Selection & Customization Sheet

## 1. Objective & Scope

Add interactive Goal Import & Customization to `PTTMacApp` (`GoalImportSheet.swift` + `AppViewModel.swift` + `DesktopWorkspaceView.swift`):
1. Provide **Import Goals (`.xlsx` / `.md` / `.csv` / `.json`)...** in `Goals & Cycles` (`⌘3` / `⇧⌘I`), opening a native file chooser and staging parsed candidates without modifying the vault until confirmed.
2. Render the two-pane `CANDIDATE_SELECTION_LIST` (checkboxes, Select All / None, pillar & duplicate badges) and `CANDIDATE_CUSTOMIZATION_EDITOR` (inline editing of `title`, `goal_kind`, `priority`, `duplicate_action` + target goal selector, Markdown `description`, and editable `[Q1]..[Q4]` milestones).
3. Surface a suggested fiscal cycle banner when parsed metadata (`FY27 Sep–Aug`, etc.) detects a cycle not yet active/created, allowing 1-click cycle creation/selection with live milestone target-date recalculation.
4. Verify `SYR-PTT-GOALS-UIUX-001-AC01..03` in `PTTMacAppStateContractTests.swift`.

## 2. Enforced Boundaries & Stop Conditions

- **Allowed Writes:** `apps/macos-swiftui/Sources/PTTMacApp/**`, `apps/macos-swiftui/Tests/PTTMacAppTests/**`.
- **Prohibited Writes:** `okf-knowledge/**`, `tests/sdet-contract/**`, `tools/**`.

## 3. Target Acceptance Criteria

- [x] `SYR-PTT-GOALS-UIUX-001-AC01`..`AC03`
- [x] `NFR-PTT-CORE-ACC-001-AC01`..`AC02`
