---
document_type: task_packet
task_id: TASK-0004
change_id: CHG-2026-001
title: "Implement Multi-Dimensional Challenge Tracker, Growth-Goal Promotion & Manual Feedback Repository"
phase: "Phase 6 — Core Domain & Storage"
status: ready_for_dispatch
owner: "Agent Supervisor / Engineer"
target_repo: "apps/macos-swiftui"
depends_on_tasks:
  - TASK-0001
linked_requirements:
  - SYR-PTT-CHAL-FUNC-001
  - SYR-PTT-FDBK-FUNC-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-002
  - ADR-003
  - ADR-005
blocking_questions:
  - Q-DOM-003
  - Q-DOM-006
  - Q-BUS-003
  - Q-BUS-005
  - Q-SRQ-002
read_only_paths:
  - "okf-knowledge/requirements/**"
  - "okf-knowledge/adr/**"
  - "apps/macos-swiftui/Sources/PTTCore/Models/**"
  - "apps/macos-swiftui/Sources/PTTCore/Storage/**"
  - "tests/sdet-contract/**"
writable_paths:
  - "apps/macos-swiftui/Sources/PTTCore/Services/ChallengeService.swift"
  - "apps/macos-swiftui/Sources/PTTCore/Services/FeedbackService.swift"
  - "apps/macos-swiftui/Tests/PTTCoreTests/ChallengeAndFeedbackTests.swift"
prohibited_paths:
  - "okf-knowledge/**"
  - "tests/sdet-contract/**"
  - "tools/**"
verification_command: "python3 tools/pipeline_gate_runner.py --verify-task TASK-0004 && swift test --package-path apps/macos-swiftui --filter ChallengeAndFeedbackTests"
execution_budget:
  max_retries: 3
  timeout_minutes: 25
---

# TASK-0004: Implement Multi-Dimensional Challenge Tracker, Growth-Goal Promotion & Manual Feedback Repository

## 1. Objective & Scope

Implement `ChallengeService` and `FeedbackService`:
1. Log and query `technical`, `educational`, `communication`, and `custom` challenges with optional `blocked_minutes`, `severity`, `recurrence_key` grouping, goal/work links, attachments, and `exclude_from_export`.
2. Implement atomic `promoteToGoal` converting a challenge into either a new `personal_growth` goal (`origin_challenge_id` populated) or a new `goal_milestone` on an existing goal.
3. Persist manual `peer`, `manager`, `stakeholder`, and `self_other` feedback entries with validated cross-entity `feedback_links` (`PTT-ERR-NOT-FOUND` on invalid target IDs), attachments, and `exclude_from_export` filtering.

## 2. Parallelism & Boundary Guarantee

- **Disjoint Writable Paths:** Writes only `ChallengeService.swift`, `FeedbackService.swift`, and `ChallengeAndFeedbackTests.swift`—safe to execute concurrently with `TASK-0002` and `TASK-0003`.
- **Prohibited Writes:** `okf-knowledge/**`, `tests/sdet-contract/**`, `tools/**`.

## 3. Target Acceptance Criteria

- [ ] `SYR-PTT-CHAL-FUNC-001-AC01`..`AC03`
- [ ] `SYR-PTT-FDBK-FUNC-001-AC01`..`AC03`
- [ ] `NFR-PTT-CORE-TEST-001-AC01`
