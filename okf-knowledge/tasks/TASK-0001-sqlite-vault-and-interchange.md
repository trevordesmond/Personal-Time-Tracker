---
document_type: task_packet
task_id: TASK-0001
change_id: CHG-2026-001
title: "Bootstrap Swift Package & Implement SQLite WAL Vault, Seed Taxonomy, Managed Attachments & JSON/CSV Interchange"
phase: "Phase 6 — Core Domain & Storage"
status: ready_for_dispatch
owner: "Agent Supervisor / Engineer"
target_repo: "apps/macos-swiftui"
depends_on_tasks: []
linked_requirements:
  - SYR-PTT-CORE-DATA-001
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-PERF-001
  - NFR-PTT-CORE-PRIV-001
linked_adrs:
  - ADR-002
  - ADR-003
  - ADR-005
blocking_questions:
  - Q-SRQ-004
  - Q-SRQ-007
  - Q-ARC-001
  - Q-ARC-002
  - Q-ARC-004
read_only_paths:
  - "okf-knowledge/requirements/**"
  - "okf-knowledge/adr/**"
  - "okf-knowledge/sdet-contract/sdet-requirements-manifest.json"
  - "tests/sdet-contract/**"
writable_paths:
  - "apps/macos-swiftui/Package.swift"
  - "apps/macos-swiftui/Sources/PTTCore/Models/**"
  - "apps/macos-swiftui/Sources/PTTCore/Storage/**"
  - "apps/macos-swiftui/Tests/PTTCoreTests/StorageTests.swift"
prohibited_paths:
  - "okf-knowledge/**"
  - "tests/sdet-contract/**"
  - "tools/**"
verification_command: "python3 tools/pipeline_gate_runner.py --verify-task TASK-0001 && swift test --package-path apps/macos-swiftui --filter StorageTests"
execution_budget:
  max_retries: 3
  timeout_minutes: 30
---

# TASK-0001: Bootstrap Swift Package & Implement SQLite WAL Vault, Seed Taxonomy, Managed Attachments & JSON/CSV Interchange

## 1. Objective & Scope

Initialize `apps/macos-swiftui/Package.swift` and implement the foundational SQLite 3 storage engine (`ptt-vault.sqlite` using macOS system `SQLite3` C library with zero external telemetry/cloud dependencies):
1. Configure `PRAGMA journal_mode=WAL`, `PRAGMA synchronous=NORMAL`, `PRAGMA busy_timeout=5000`, and `PRAGMA foreign_keys=ON`.
2. Create all 17 canonical tables defined in [[SYR-PTT-CORE-DATA-001]] and track schema versions in `schema_migrations`.
3. Seed the 4 default primary categories (`Meetings`, `Project-Specific`, `Technical`, `Social/Community`) and 4 default unplanned sub-types (`Operational/KTLO`, `Mentoring/Citizenship`, `Ad-Hoc Interruption`, `Administrative Overhead`).
4. Implement atomic SHA-256 attachment copy into `<vault>/attachments/<sha256_prefix16>-<sanitized_filename>` with staged rollback cleanup on failure.
5. Implement `ptt-vault-backup-v1.json` (+ `attachments/`) export/restore with SHA-256 integrity verification and RFC-4180 CSV export.

## 2. Enforced Boundaries & Stop Conditions

- **Allowed Writes:** Strictly `apps/macos-swiftui/Package.swift`, `Sources/PTTCore/Models/**`, `Sources/PTTCore/Storage/**`, and `Tests/PTTCoreTests/StorageTests.swift`.
- **Prohibited Writes:** Never modify `okf-knowledge/**`, `tests/sdet-contract/**`, or `tools/**`.
- **Stop Conditions:** Stop immediately if any linked clarification transitions out of `approved` or if schema requirements conflict with [[SYR-PTT-CORE-DATA-001]].

## 3. Target Acceptance Criteria

- [ ] `SYR-PTT-CORE-DATA-001-AC01`..`AC04`
- [ ] `NFR-PTT-CORE-REL-001-AC01`..`AC02`
- [ ] `NFR-PTT-CORE-PRIV-001-AC01`
