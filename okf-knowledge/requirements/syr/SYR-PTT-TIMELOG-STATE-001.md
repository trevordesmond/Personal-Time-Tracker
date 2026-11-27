---
document_type: requirement
id: SYR-PTT-TIMELOG-STATE-001
layer: SYR
product: PTT
feature: TIMELOG
type: STATE
number: "001"
title: "Live Focus Timer Singleton State Machine, Auto-Stop Handoff & Sleep/Idle Recovery"
status: approved
priority: High
owner: "Architect"
upstream:
  - CAP-PTT-TIMELOG-SVC-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-REL-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-SRQ-003
  - Q-UIUX-001
parameters:
  default_idle_threshold_seconds: 900
  timer_states:
    - "IDLE"
    - "RUNNING"
    - "SLEEP_IDLE_RECOVERY_PENDING"
    - "STOPPED_SAVED"
    - "DISCARDED"
  idle_resolution_actions:
    - "KEEP_ALL"
    - "TRIM_IDLE"
    - "DISCARD"
acceptance_criteria:
  - id: SYR-PTT-TIMELOG-STATE-001-AC01
    statement: "Starting a Live Focus Timer transitions active_timer_state from IDLE to RUNNING with title, primary_category_id, optional goal_ids, and UTC started_at persisted in SQLite so process restarts preserve the running session."
  - id: SYR-PTT-TIMELOG-STATE-001-AC02
    statement: "Starting a new timer while active_timer_state is RUNNING atomically stops and commits the prior running session as a saved live_timer work entry (rounded up to a minimum of 1 minute) before transitioning the new timer into RUNNING."
  - id: SYR-PTT-TIMELOG-STATE-001-AC03
    statement: "When macOS wakes from system sleep or user inactivity exceeds default_idle_threshold_seconds (900s, user-configurable) during a RUNNING session, active_timer_state transitions to SLEEP_IDLE_RECOVERY_PENDING recording detected_idle_seconds."
  - id: SYR-PTT-TIMELOG-STATE-001-AC04
    statement: "Resolving SLEEP_IDLE_RECOVERY_PENDING applies deterministic duration math: KEEP_ALL commits full elapsed time, TRIM_IDLE subtracts detected_idle_seconds from elapsed time (clamped to >= 1 minute if active time > 0, otherwise discarded), and DISCARD clears active_timer_state to IDLE without creating a work entry."
---

# SYR-PTT-TIMELOG-STATE-001: Live Focus Timer Singleton State Machine, Auto-Stop Handoff & Sleep/Idle Recovery

## Statement

The Live Focus Timer subsystem shall enforce a persistent singleton state machine (`IDLE`, `RUNNING`, `SLEEP_IDLE_RECOVERY_PENDING`, `STOPPED_SAVED`, `DISCARDED`) that automatically saves an existing `RUNNING` timer when a new timer starts and requires explicit deterministic resolution (`KEEP_ALL`, `TRIM_IDLE`, `DISCARD`) after system sleep or extended idle intervals.

## State Transition Diagram

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> RUNNING : timer.start
    RUNNING --> RUNNING : timer.start (auto-saves previous as work_entry)
    RUNNING --> STOPPED_SAVED : timer.stop (creates work_entry >= 1m)
    STOPPED_SAVED --> IDLE
    RUNNING --> SLEEP_IDLE_RECOVERY_PENDING : macOS wake / idle >= threshold
    SLEEP_IDLE_RECOVERY_PENDING --> STOPPED_SAVED : resolve(KEEP_ALL | TRIM_IDLE)
    SLEEP_IDLE_RECOVERY_PENDING --> DISCARDED : resolve(DISCARD)
    DISCARDED --> IDLE
```

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-TIMELOG-SVC-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-REL-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-003]], [[clarification-ledger#Q-UIUX-001]]
