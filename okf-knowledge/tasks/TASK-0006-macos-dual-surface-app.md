---
document_type: task_packet
task_id: TASK-0006
change_id: CHG-2026-001
title: "Implement Native macOS SwiftUI Dual-Surface Desktop Workspace & Menu-Bar Quick Capture App"
phase: "Phase 7 — Native macOS Presentation"
status: ready_for_dispatch
owner: "Agent Supervisor / Engineer"
target_repo: "apps/macos-swiftui"
depends_on_tasks:
  - TASK-0005
linked_requirements:
  - SYR-PTT-CORE-UIUX-001
  - SYR-PTT-REPORT-UIUX-001
  - NFR-PTT-CORE-USE-001
  - NFR-PTT-CORE-ACC-001
  - NFR-PTT-CORE-PERF-001
linked_adrs:
  - ADR-002
  - ADR-004
blocking_questions:
  - Q-DOM-005
  - Q-DOM-007
  - Q-BUS-005
  - Q-BUS-006
  - Q-SRQ-001
  - Q-SRQ-005
  - Q-UIUX-001
  - Q-UIUX-002
  - Q-ARC-001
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
verification_command: "python3 tools/pipeline_gate_runner.py --verify-task TASK-0006 && swift test --package-path apps/macos-swiftui"
execution_budget:
  max_retries: 3
  timeout_minutes: 45
---

# TASK-0006: Implement Native macOS SwiftUI Dual-Surface Desktop Workspace & Menu-Bar Quick Capture App

## 1. Objective & Scope

Implement the native macOS SwiftUI desktop and menu-bar application (`PTTMacApp`) atop `PTTCore`:
1. `MENU_BAR_QUICK_CAPTURE` (`MenuBarExtra` + global hotkey): `QUICK_LOG` (`<=3` mandatory inputs, `<=4` tab stops, smart last-used category default), `LIVE_TIMER` (with active/attention menu-bar badge and sleep/idle wake resolution sheet), and `FAST_CHALLENGE` capture—propagating state live to open desktop views.
2. `DESKTOP_WORKSPACE` main window:
   - Goals & Fiscal Cycles view (health badges, milestones, revision history timeline).
   - Work & Custom Categories ledger (attachments, multi-goal tags, unplanned buckets).
   - Challenges & Manual Feedback view (one-click `Promote to Growth Goal`).
   - Multi-Horizon Review & Analytics view (`Swift Charts` category & goal-vs-unplanned breakdowns, structured reflection check-ins, `LOCAL_AI_DRAFT_UNREVIEWED` / `USER_EDITED_DRAFT` coaching panel, and two-pane `FULL_VAULT_SOURCE` vs. `REDACTED_EXPORT_OUTPUT` preview with clipboard/Markdown/HTML/PDF export).
3. Opt-in `NotificationScheduler` (`DISABLED_SILENT` default, suppressing reminders when period log/reflection is already satisfied) and full VoiceOver / Keyboard / Light-Dark-High-Contrast compliance.

## 2. Enforced Boundaries & Stop Conditions

- **Allowed Writes:** `apps/macos-swiftui/Sources/PTTMacApp/**`, `apps/macos-swiftui/Tests/PTTMacAppTests/**`.
- **Prohibited Writes:** `okf-knowledge/**`, `tests/sdet-contract/**`, `tools/**`.

## 3. Target Acceptance Criteria

- [ ] `SYR-PTT-CORE-UIUX-001-AC01`..`AC04`
- [ ] `SYR-PTT-REPORT-UIUX-001-AC01`..`AC03`
- [ ] `NFR-PTT-CORE-USE-001-AC01`..`AC02`
- [ ] `NFR-PTT-CORE-ACC-001-AC01`..`AC02`
- [ ] `NFR-PTT-CORE-PERF-001-AC01`
