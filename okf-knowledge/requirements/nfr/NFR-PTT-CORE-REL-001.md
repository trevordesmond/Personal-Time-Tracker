---
document_type: requirement
id: NFR-PTT-CORE-REL-001
layer: NFR
product: PTT
feature: CORE
type: REL
number: "001"
title: "Transactional SQLite WAL Durability, Atomic Attachment Copy & Crash-Safe Timer Recovery"
status: approved
priority: Critical
owner: "Architect"
upstream: []
downstream: []
constrains:
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-TIMELOG-SVC-001
  - SYR-PTT-CORE-DATA-001
  - SYR-PTT-GOALS-INT-001
  - SYR-PTT-TIMELOG-FUNC-001
  - SYR-PTT-TIMELOG-STATE-001
linked_adrs:
  - ADR-003
linked_questions:
  - Q-SRQ-007
  - Q-UIUX-001
  - Q-ARC-002
parameters:
  sqlite_journal_mode: "WAL"
  sqlite_synchronous_min: "NORMAL"
  foreign_key_enforcement: true
  orphan_attachment_tolerance_on_rollback: 0
acceptance_criteria:
  - id: NFR-PTT-CORE-REL-001-AC01
    statement: "All database connections enforce PRAGMA journal_mode=WAL, PRAGMA synchronous>=NORMAL, PRAGMA busy_timeout>=5000, and PRAGMA foreign_keys=ON so concurrent menu-bar and desktop-window accesses never corrupt ptt-vault.sqlite."
  - id: NFR-PTT-CORE-REL-001-AC02
    statement: "If attachment file copying or database validation fails mid-operation, the transaction rolls back cleanly leaving 0 partial database rows and cleaning up any uncommitted staged attachment copy."
  - id: NFR-PTT-CORE-REL-001-AC03
    statement: "Terminating and relaunching the application process while a Live Focus Timer is in RUNNING or SLEEP_IDLE_RECOVERY_PENDING state restores the exact persisted timer start timestamp and metadata with 0 lost sessions."
---

# NFR-PTT-CORE-REL-001: Transactional SQLite WAL Durability, Atomic Attachment Copy & Crash-Safe Timer Recovery

## Statement

`PTT` shall guarantee crash-safe local persistence across concurrent UI/CLI vault operations via SQLite `WAL` mode, foreign-key enforcement, atomic attachment staging/rollback, and persistent live-timer state recovery across unexpected process termination.

## Traceability Links

- **Constrains:** [[CAP-PTT-CORE-DATA-001]], [[CAP-PTT-TIMELOG-SVC-001]], [[SYR-PTT-CORE-DATA-001]], [[SYR-PTT-TIMELOG-FUNC-001]], [[SYR-PTT-TIMELOG-STATE-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-007]], [[clarification-ledger#Q-UIUX-001]], [[clarification-ledger#Q-ARC-002]]
