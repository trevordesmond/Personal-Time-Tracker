---
document_type: task_packet
task_id: TASK-0007
change_id: CHG-2026-002
title: "Implement Multi-Format Goal Importer (.xlsx, SMART .md, .csv, .json), Cycle Auto-Detection, Duplicate Revision Merge & ptt-cli Subcommands"
phase: "v0.2.0 — Core Domain & Headless CLI"
status: completed
owner: "Agent Supervisor / Engineer"
target_repo: "apps/macos-swiftui"
depends_on_tasks:
  - TASK-0005
linked_requirements:
  - SYR-PTT-GOALS-INT-001
  - SYR-PTT-CORE-INT-001
  - NFR-PTT-CORE-PRIV-001
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-002
  - ADR-003
  - ADR-005
blocking_questions:
  - Q-BUS-008
  - Q-SRQ-008
  - Q-ARC-005
read_only_paths:
  - "okf-knowledge/requirements/**"
  - "okf-knowledge/adr/**"
  - "okf-knowledge/sdet-contract/sdet-requirements-manifest.json"
  - "tests/sdet-contract/**"
writable_paths:
  - "apps/macos-swiftui/Sources/PTTCore/Models/DomainModels.swift"
  - "apps/macos-swiftui/Sources/PTTCore/Services/GoalImportService.swift"
  - "apps/macos-swiftui/Sources/PTTCore/PTTContainer.swift"
  - "apps/macos-swiftui/Sources/ptt-cli/main.swift"
  - "apps/macos-swiftui/Tests/PTTCoreTests/GoalImportTests.swift"
prohibited_paths:
  - "okf-knowledge/**"
  - "tests/sdet-contract/**"
  - "tools/**"
verification_command: "python3 tools/pipeline_gate_runner.py --verify-task TASK-0007 && swift test --package-path apps/macos-swiftui --filter GoalImportTests && swift build -c release --package-path apps/macos-swiftui && python3 tests/sdet-contract/run_sdet_contract.py --ptt-cli-bin apps/macos-swiftui/.build/release/ptt-cli"
execution_budget:
  max_retries: 3
  timeout_minutes: 45
---

# TASK-0007: Implement Multi-Format Goal Importer (`.xlsx`, SMART `.md`, `.csv`, `.json`), Cycle Auto-Detection, Duplicate Revision Merge & `ptt-cli` Subcommands

## 1. Objective & Scope

Implement `GoalImportService` in `PTTCore` and wire headless `ptt-cli` subcommands (`goal import-preview` and `goal import-apply`) with zero third-party SDK dependencies:
1. Parse `.xlsx` OOXML workbooks (`xl/workbook.xml`, `xl/sharedStrings.xml`, `xl/worksheets/sheet*.xml`) including 1-row and 2-row merged headers (`CATEGORY`, `GOALS`, `FROM`/`TO`, `MEASUREMENT`, `ACHIEVEMENT Q1..Q4`) and pillar/section divider rows (`BUSINESS GOAL`, `TALENT GOAL`, etc.).
2. Parse structured SMART `.md` documents (`**Period:** FY27 (September 2026 – August 2027)` header metadata, `## Goal N: <Title>`, SMART sections, `### Quarterly Milestones` `Q1..Q4` table, and `### Evidence Type`).
3. Parse `.csv` and `.json` goal lists.
4. Compute deterministic `[Q1]..[Q4]` milestone `target_date` values from the target or suggested fiscal cycle window, detect duplicate goal titles in the target cycle, and commit selected customized candidates transactionally with `create_new` / `skip` / `revise_existing` semantics.

## 2. Enforced Boundaries & Stop Conditions

- **Allowed Writes:** `DomainModels.swift`, `GoalImportService.swift`, `PTTContainer.swift`, `Sources/ptt-cli/main.swift`, `Tests/PTTCoreTests/GoalImportTests.swift`.
- **Prohibited Writes:** `okf-knowledge/**`, `tests/sdet-contract/**`, `tools/**`.

## 3. Target Acceptance Criteria

- [x] `SYR-PTT-GOALS-INT-001-AC01`..`AC04`
- [x] `SYR-PTT-CORE-INT-001-AC02`
