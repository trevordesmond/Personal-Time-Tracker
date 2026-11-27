---
document_type: adr
adr_id: ADR-005
title: "Implementation-Agnostic SDET Requirements Contract & Headless CLI Verification Boundary"
date: "2026-11-27"
status: Accepted
owner: "Architect"
linked_questions:
  - Q-ARC-004
linked_requirements:
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-TIMELOG-SVC-001
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CHAL-SVC-001
  - CAP-PTT-FDBK-SVC-001
  - CAP-PTT-REPORT-DATA-001
---

# ADR-005: Implementation-Agnostic SDET Requirements Contract & Headless CLI Verification Boundary

## Metadata

- **ADR ID:** ADR-005
- **Title:** Implementation-Agnostic SDET Requirements Contract & Headless CLI Verification Boundary
- **Date:** 27 November 2026
- **Status:** Accepted
- **Owner:** Architect & SDET / QA Lead

## Context

To preserve the OKF control plane (`Q-ARC-004`) so `PTT` can be implemented—or demonstrated concurrently by multiple teams—across different technology stacks (e.g., Swift/SwiftUI in `apps/macos-swiftui/`, Electron/TypeScript in `apps/macos-electron/`, or Tauri/Rust in `apps/macos-tauri/`), automated acceptance verification must not couple itself to internal Swift types, React components, or framework-specific unit tests alone.

## Decision

1. **Compiled SDET Contract Manifest:** `tools/pipeline_gate_runner.py` compiles all `CAP`, `SYR`, and `NFR` specifications and acceptance criteria (`AC-##`) from `okf-knowledge/requirements/` into `okf-knowledge/sdet-contract/sdet-requirements-manifest.json`.
2. **Standardized Headless Domain CLI Boundary (`ptt-cli`):** Every stack implementation under `apps/<stack>/` shall expose a lightweight headless command-line interface (or test-runner adapter) accepting a vault directory path (`--vault <dir>`) and standard JSON command/query payloads for:
   - Goal creation, mid-cycle revision, and fiscal cycle configuration,
   - Work entry logging (single primary category + multi-goal links + unplanned sub-type),
   - Timer start/stop/sleep-recovery transitions,
   - Challenge & feedback capture (with `exclude_from_export` flags and attachment ingestion),
   - Weekly, monthly, quarterly, and year-end summary generation (both `full_vault` and `redacted_export` views in JSON/Markdown).
3. **Black-Box Multi-Stack SDET Suite (`tests/sdet-contract/`):** The independent SDET test suite reads `sdet-requirements-manifest.json` and executes behavioral parity assertions against any `apps/<stack>/` binary via `--vault` + `ptt-cli` and exported SQLite/JSON/Markdown artifacts, supplemented by stack-specific UI/accessibility checks for `UIUX` and `ACC` requirements.

## Consequences

- **Positive:** Prevents agents from writing tautological tests that merely mirror buggy implementation code.
- **Positive:** Enables a compelling AI-PIPELINE demo where two different tech stacks run against the exact same SDET verification suite and prove 100% functional parity.
