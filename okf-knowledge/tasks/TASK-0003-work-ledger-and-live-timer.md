---
document_type: task_packet
task_id: TASK-0003
change_id: CHG-2026-001
title: "Implement Single-Primary-Category Work Ledger, Custom Categories & Idle-Safe Live Focus Timer"
phase: "Phase 6 — Core Domain & Storage"
status: ready_for_dispatch
owner: "Agent Supervisor / Engineer"
target_repo: "apps/macos-swiftui"
depends_on_tasks:
  - TASK-0001
linked_requirements:
  - SYR-PTT-TIMELOG-FUNC-001
  - SYR-PTT-TIMELOG-STATE-001
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-PERF-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-002
  - ADR-003
  - ADR-005
blocking_questions:
  - Q-BUS-001
  - Q-BUS-007
  - Q-SRQ-002
  - Q-SRQ-003
  - Q-SRQ-007
  - Q-UIUX-001
read_only_paths:
  - "okf-knowledge/requirements/**"
  - "okf-knowledge/adr/**"
  - "apps/macos-swiftui/Sources/PTTCore/Models/**"
  - "apps/macos-swiftui/Sources/PTTCore/Storage/**"
  - "tests/sdet-contract/**"
writable_paths:
  - "apps/macos-swiftui/Sources/PTTCore/Services/WorkLedgerService.swift"
  - "apps/macos-swiftui/Sources/PTTCore/Services/LiveTimerService.swift"
  - "apps/macos-swiftui/Tests/PTTCoreTests/WorkAndTimerTests.swift"
prohibited_paths:
  - "okf-knowledge/**"
  - "tests/sdet-contract/**"
  - "tools/**"
verification_command: "python3 tools/pipeline_gate_runner.py --verify-task TASK-0003 && swift test --package-path apps/macos-swiftui --filter WorkAndTimerTests"
execution_budget:
  max_retries: 3
  timeout_minutes: 30
---

# TASK-0003: Implement Single-Primary-Category Work Ledger, Custom Categories & Idle-Safe Live Focus Timer

## 1. Objective & Scope

Implement `WorkLedgerService` and `LiveTimerService` with injectable UTC clock support:
1. Validate `WorkEntry` creation/updates (`duration_minutes` `1..1440`, non-empty title, valid primary category, `PTT-ERR-VALIDATION` on violations).
2. Enforce single `primary_category_id` per entry alongside deduplicated `0..N` `goal_evidence_links` so category sums never double-count effort.
3. Implement custom primary category create/rename/reorder/archive (`PTT-ERR-CONFLICT` on duplicate active names; archived categories preserved on historical entries).
4. Implement persistent singleton `LiveTimerService` (`IDLE`, `RUNNING`, `SLEEP_IDLE_RECOVERY_PENDING`, `STOPPED_SAVED`, `DISCARDED`) with automatic stop-and-save handoff on concurrent start and deterministic `KEEP_ALL` / `TRIM_IDLE` / `DISCARD` idle recovery math.

## 2. Parallelism & Boundary Guarantee

- **Disjoint Writable Paths:** Writes only `WorkLedgerService.swift`, `LiveTimerService.swift`, and `WorkAndTimerTests.swift`—safe to execute concurrently with `TASK-0002` and `TASK-0004`.
- **Prohibited Writes:** `okf-knowledge/**`, `tests/sdet-contract/**`, `tools/**`.

## 3. Target Acceptance Criteria

- [ ] `SYR-PTT-TIMELOG-FUNC-001-AC01`..`AC04`
- [ ] `SYR-PTT-TIMELOG-STATE-001-AC01`..`AC04`
- [ ] `NFR-PTT-CORE-REL-001-AC02`..`AC03`
- [ ] `NFR-PTT-CORE-PERF-001-AC02`
