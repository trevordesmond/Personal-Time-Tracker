---
document_type: task_packet
task_id: TASK-0002
change_id: CHG-2026-001
title: "Implement Fiscal Cycle Date Math, Goal Lifecycle, Immutable Revisions & Unplanned Sub-Types"
phase: "Phase 6 — Core Domain & Storage"
status: ready_for_dispatch
owner: "Agent Supervisor / Engineer"
target_repo: "apps/macos-swiftui"
depends_on_tasks:
  - TASK-0001
linked_requirements:
  - SYR-PTT-GOALS-FUNC-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-002
  - ADR-003
  - ADR-005
blocking_questions:
  - Q-DOM-004
  - Q-BUS-001
  - Q-BUS-002
  - Q-BUS-004
  - Q-BUS-007
  - Q-SRQ-006
read_only_paths:
  - "okf-knowledge/requirements/**"
  - "okf-knowledge/adr/**"
  - "apps/macos-swiftui/Sources/PTTCore/Models/**"
  - "apps/macos-swiftui/Sources/PTTCore/Storage/**"
  - "tests/sdet-contract/**"
writable_paths:
  - "apps/macos-swiftui/Sources/PTTCore/Services/FiscalCalendar.swift"
  - "apps/macos-swiftui/Sources/PTTCore/Services/GoalService.swift"
  - "apps/macos-swiftui/Tests/PTTCoreTests/GoalServiceTests.swift"
prohibited_paths:
  - "okf-knowledge/**"
  - "tests/sdet-contract/**"
  - "tools/**"
verification_command: "python3 tools/pipeline_gate_runner.py --verify-task TASK-0002 && swift test --package-path apps/macos-swiftui --filter GoalServiceTests"
execution_budget:
  max_retries: 3
  timeout_minutes: 25
---

# TASK-0002: Implement Fiscal Cycle Date Math, Goal Lifecycle, Immutable Revisions & Unplanned Sub-Types

## 1. Objective & Scope

Implement `FiscalCalendar` and `GoalService` on top of `TASK-0001`'s SQLite storage layer:
1. Deterministic 12-month cycle window and `Q1..Q4` fiscal quarter derivation for any `start_month` (`1..12`), supporting multi-year cycle coexistence.
2. CRUD for `assigned` and `personal_growth` goals with `on_track`, `at_risk`, `blocked`, `completed`, and `retired` health statuses plus `goal_milestones`.
3. Immutable `goal_revisions` snapshot creation whenever a goal's title, description, priority, or health status changes mid-cycle, preserving all existing `goal_evidence_links`.
4. Custom `unplanned_subtypes` CRUD/archival and mutual-exclusivity validation between linked goals and `unplanned_subtype_id`.

## 2. Parallelism & Boundary Guarantee

- **Disjoint Writable Paths:** Writes only `FiscalCalendar.swift`, `GoalService.swift`, and `GoalServiceTests.swift`—safe to execute concurrently with `TASK-0003` and `TASK-0004`.
- **Prohibited Writes:** `okf-knowledge/**`, `tests/sdet-contract/**`, `tools/**`.

## 3. Target Acceptance Criteria

- [ ] `SYR-PTT-GOALS-FUNC-001-AC01`..`AC04`
- [ ] `NFR-PTT-CORE-TEST-001-AC01`..`AC02`
