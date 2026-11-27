---
document_type: task_packet
task_id: TASK-0005
change_id: CHG-2026-001
title: "Implement Multi-Horizon Aggregation, Redaction Export Engine, LocalCoachingProvider & Headless ptt-cli"
phase: "Phase 6 — Core Domain & SDET GREEN"
status: ready_for_dispatch
owner: "Agent Supervisor / Engineer"
target_repo: "apps/macos-swiftui"
depends_on_tasks:
  - TASK-0002
  - TASK-0003
  - TASK-0004
linked_requirements:
  - SYR-PTT-REPORT-FUNC-001
  - SYR-PTT-CORE-INT-001
  - SYR-PTT-CORE-INT-002
  - NFR-PTT-CORE-PRIV-001
  - NFR-PTT-CORE-PERF-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-002
  - ADR-003
  - ADR-004
  - ADR-005
blocking_questions:
  - Q-DOM-001
  - Q-BUS-001
  - Q-BUS-002
  - Q-BUS-003
  - Q-BUS-004
  - Q-BUS-005
  - Q-BUS-006
  - Q-SRQ-004
  - Q-UIUX-002
  - Q-ARC-003
  - Q-ARC-004
read_only_paths:
  - "okf-knowledge/requirements/**"
  - "okf-knowledge/adr/**"
  - "okf-knowledge/sdet-contract/sdet-requirements-manifest.json"
  - "tests/sdet-contract/**"
writable_paths:
  - "apps/macos-swiftui/Sources/PTTCore/Services/ReportAndExportService.swift"
  - "apps/macos-swiftui/Sources/PTTCore/Services/LocalCoachingService.swift"
  - "apps/macos-swiftui/Sources/PTTCore/PTTContainer.swift"
  - "apps/macos-swiftui/Sources/ptt-cli/**"
  - "apps/macos-swiftui/Tests/PTTCoreTests/ReportAndCLITests.swift"
prohibited_paths:
  - "okf-knowledge/**"
  - "tests/sdet-contract/**"
  - "tools/**"
verification_command: "python3 tools/pipeline_gate_runner.py --verify-task TASK-0005 && swift build -c release --package-path apps/macos-swiftui && python3 tests/sdet-contract/run_sdet_contract.py --ptt-cli-bin apps/macos-swiftui/.build/release/ptt-cli"
execution_budget:
  max_retries: 3
  timeout_minutes: 45
---

# TASK-0005: Implement Multi-Horizon Aggregation, Redaction Export Engine, LocalCoachingProvider & Headless ptt-cli

## 1. Objective & Scope

Wire all domain services into `PTTContainer`, implement reporting/redaction, local-only coaching, and the `ptt-cli` contract executable so 100% of the black-box SDET suite (`tests/sdet-contract/`) turns **`GREEN`**:
1. `ReportAndExportService`: Compute `weekly`, `monthly`, `quarterly`, and `year_end` summaries enforcing the 100% category and goal-vs-unplanned invariants, cycle-over-cycle deltas, `reflection_checkins` persistence, zero-leak `redacted_export` mode with optional `Private / Unlisted Work ({hours}h)` reconciliation, and `Markdown` / `HTML` / `PDF` / `JSON` exporters (`<500ms` p95 on 25,000 entries).
2. `LocalCoachingService`: Default `disabled`; validate `ollama_loopback` strictly against `127.0.0.1` / `::1` / loopback `localhost` (rejecting external hosts with `PTT-ERR-PRIVACY-ENDPOINT`); strip `exclude_from_export=1` records on `redacted_export` prompts; persist outputs solely in `ai_draft_suggestions`; include macOS 26+ `apple_foundation_models` adapter.
3. `ptt-cli`: Expose the complete subcommand and JSON envelope surface in [[SYR-PTT-CORE-INT-001]] with `--vault` and `--now` clock injection.

## 2. Enforced Boundaries & Stop Conditions

- **Allowed Writes:** `ReportAndExportService.swift`, `LocalCoachingService.swift`, `PTTContainer.swift`, `Sources/ptt-cli/**`, `ReportAndCLITests.swift`.
- **Prohibited Writes:** Never alter `tests/sdet-contract/**` to make failing black-box assertions pass; fix the implementation in `apps/macos-swiftui/` instead.

## 3. Target Acceptance Criteria

- [ ] `SYR-PTT-REPORT-FUNC-001-AC01`..`AC04`
- [ ] `SYR-PTT-CORE-INT-001-AC01`..`AC03`
- [ ] `SYR-PTT-CORE-INT-002-AC01`..`AC04`
- [ ] `NFR-PTT-CORE-PRIV-001-AC01`..`AC03`
- [ ] `NFR-PTT-CORE-PERF-001-AC03`
- [ ] `NFR-PTT-CORE-TEST-001-AC01`..`AC02`
