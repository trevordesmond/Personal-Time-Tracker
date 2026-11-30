---
document_type: execution_plan_and_handover_ledger
id: GOV-PTT-PLAN-001
status: active
current_phase: "v0.2.0 Released & Signed Off (CHG-2026-002 Goal Import & Customization Complete)"
last_updated: "2026-11-30"
latest_demo_tag: "demo/stage-10-goal-import-v0.2.0"
latest_release_tag: "v0.2.0"
owner: "Product Owner & Agent Supervisor"
---

# Personal Time Tracker (`PTT`) — Master Execution Plan, Phase Tracker & Session Handover Ledger

> **Purpose:** This document is the authoritative **session-to-session continuity contract** for `Personal Time Tracker (PTT)`. Whenever a conversation approaches context-window limits or a new human/agent session starts, read this document first to restore full architectural, governance, and phase context without drift.

---

## 1. New Session Bootstrap Protocol (Read First After Any Context Reset)

Every new session **must** execute these four steps before authoring specifications or code:

1. **Inspect Current Phase & Latest Handover Entry:** Read **Section 2 (Current State Snapshot)** and the latest entry in **Section 6 (Append-Only Session Handover Ledger)** below.
2. **Verify Git & Tag State:** Confirm `git status` and `git tag -l "demo/*"` match the recorded baseline; **never** force-move or delete published `demo/stage-*` tags.
3. **Run the Deterministic Control-Plane Gate:**
   ```bash
   python3 tools/pipeline_gate_runner.py
   ```
   Confirm `0 errors` on Nomenclature v2, bidirectional link symmetry, and `ADR-002` stack-isolation linting before making changes.
4. **Load Only Relevant Context:** Read [okf-knowledge/README.md](../README.md), [clarification-ledger.md](clarification-ledger.md), and the specific `ADR`/`CAP`/`SYR`/`TASK` artifacts targeted by the active phase rather than dumping the entire repository into context.

---

## 2. Current State Snapshot

| Dimension | Current Value |
|---|---|
| **Active Phase** | **`v0.2.0` Released & Signed Off (`REL-PTT-v0.2.0` / `CHG-2026-002` Goal Import & Customization Complete)** |
| **Completed Phases** | Phase 1–7 (`v0.1` Foundation), Phase 9 (`REL-PTT-v0.1.0` Sign-Off), **`CHG-2026-002` (`v0.2.0` Multi-Format `.xlsx`/`.md`/`.csv`/`.json` Goal Import, Staging Customization & `REL-PTT-v0.2.0` Sign-Off)** *(Optional Phase 8 Deferred)* |
| **Latest Release & Demo Tags** | **`v0.2.0`** & **`demo/stage-10-goal-import-v0.2.0`** |
| **Prior Release & Demo Tags** | `demo/stage-01-brq-baseline` (`c2e9858`), `demo/stage-02-brq-approved` (`c636fd6`), `demo/stage-03-srq-baseline` (`e17d500`), `demo/stage-04-architecture-approved` (`84c936d`), `demo/stage-05-syr-nfr-contract-ready` (`ae5c0d5`), `demo/stage-06-sdet-red-and-task-packets` (`a0bc8be`), `demo/stage-07-domain-and-cli-green` (`388b6a2`), `demo/stage-08-macos-app-v0.1` (`2ff5122`), `demo/stage-09-release-v0.1.0` / `v0.1.0` (`b192144`) |
| **Requirements Inventory** | **46 Approved Total:** `10 BRQ`, `9 SRQ`, `8 CAP`, `13 SYR` (`47` ACs), `6 NFR` (`15` ACs) — **`62/62` (`100.0%`) Verifiable ACs Covered** |
| **Architecture, Tasks & SDET** | `5 ADRs`, `1 ARC`, `2 Change Proposals` (`CHG-2026-001` & `CHG-2026-002`), **`8/8 Tasks Completed` (`TASK-0001..0008` -> `31/31` Governed Files)**, **Black-Box SDET Suite: `GREEN` (`14/14` tests)** + **Swift Core & UI Contract Suites: `7/7` suites (`10/10` tests) passing** |
| **Deterministic Gate Status** | **Gate 1 `PASS` (`31/31` Clarifications), Gate 1b `PASS`, Gate 2 `PASS`, Gate 3 `PASS` (`0` Drift Violations), Swift Build `0` Warnings, Signed `v0.2.0` `.app`/`.zip`/`.dmg` Verified** |
| **Primary Target Implementation** | `apps/macos-swiftui/` (`PTTCore`, `ptt-cli`, and `PTTMacApp` packaged via `tools/package_macos_release.sh`) |

---

## 3. Non-Negotiable Domain & Architectural Invariants (Anti-Drift Rules)

Future sessions and coding agents **must never** violate these approved invariants without a Product Owner / Architect clarification update and ADR amendment:

1. **Nomenclature v2 & Bidirectional Symmetry ([ADR-001](../adr/ADR-001-markdown-canonical-knowledge-format.md)):**
   - Format: `<PREFIX>-PTT-<FEATURE>-<TYPE>-<###>` using registered features (`CORE`, `GOALS`, `TIMELOG`, `CHAL`, `FDBK`, `REPORT`) in [nomenclature-registry.yml](nomenclature-registry.yml).
   - Every `upstream` reference must have a matching `downstream` reference in the target file (enforced by `tools/pipeline_gate_runner.py`).
2. **Control-Plane Multi-Stack Isolation ([ADR-002](../adr/ADR-002-target-stack-swiftui-and-multi-stack-isolation.md), `Q-ARC-004`):**
   - Canonical requirements (`BRQ`, `SRQ`, `CAP`, `SYR`, `NFR`) **must remain 100% stack-agnostic** (zero `SwiftUI`, `MenuBarExtra`, `AppKit`, `Electron`, `React`, `Tauri` terms in requirement prose or ACs).
   - Stack-specific code lives strictly under `apps/<stack-name>/` (`apps/macos-swiftui/` is Primary Target #1).
3. **Single Primary Category + Multi-Goal Evidence Linking (`Q-BUS-001`, `Q-BUS-007`):**
   - Every `WorkEntry` logs effort (`duration_minutes`) against **exactly one** primary `Category` so category and period totals never double-count effort.
   - Each `WorkEntry` can link as evidence to **zero, one, or multiple** `Goal` records simultaneously.
   - Shipped primary categories (`Meetings`, `Project-Specific`, `Technical`, `Social/Community`) and unplanned sub-types (`Operational/KTLO`, `Mentoring/Citizenship`, `Ad-Hoc Interruption`, `Administrative Overhead`) are customizable by end users.
4. **Configurable Fiscal Cycles & Auditable Goal Evolution (`Q-DOM-004`, `Q-BUS-004`, `Q-SRQ-006`):**
   - Performance cycles support any configurable start month (defaulting to January–December) and multi-year history retention.
   - Mid-cycle goal edits append immutable `GoalRevision` snapshots; goals track qualitative health (`On Track`, `At Risk`, `Blocked`, `Completed`, `Retired`) + optional milestones.
5. **Idle-Safe Single Active Timer (`Q-UIUX-001`):**
   - At most one Live Focus Timer runs at a time (starting a new timer auto-stops and saves the prior one).
   - System sleep or extended idle triggers a recovery prompt (`Keep all time`, `Trim idle time`, `Discard`).
6. **Local Relational Vault & Managed Attachments ([ADR-003](../adr/ADR-003-local-sqlite-vault-and-managed-attachments.md), `Q-SRQ-007`):**
   - Local vault directory holds `ptt-vault.sqlite` (`WAL` mode + `PRAGMA foreign_keys = ON`) + `attachments/` (copied files/screenshots with SHA-256 metadata) + portable `ptt-vault-backup-v1.json` / CSV / Markdown / HTML / PDF exports.
7. **Privacy Redaction & Aggregate Reconciliation (`Q-BUS-005`, `Q-UIUX-002`):**
   - Work entries, challenges, and feedback support `exclude_from_export`.
   - Before export/copy, UI displays a side-by-side `Full Vault vs. Redacted Export` preview; redacted exports omit private narratives while preserving true primary-category hour totals and optionally emitting an anonymized `Private / Unlisted Work (Xh)` reconciliation row.
8. **Local-Only Optional AI Coaching ([ADR-004](../adr/ADR-004-pluggable-local-llm-coaching-and-privacy-boundary.md), `Q-ARC-003`):**
   - Defaults to offline deterministic mode. Optional providers are restricted to loopback `Ollama` (`127.0.0.1` / `::1`) and on-device `Apple Foundation Models` (macOS 26+). Outputs are stored strictly as non-destructive `DraftSuggestion` records.
9. **Headless CLI & Black-Box SDET Contract ([ADR-005](../adr/ADR-005-implementation-agnostic-sdet-contract-and-headless-cli.md)):**
   - Every `apps/<stack>/` implementation exposes a headless `ptt-cli --vault <dir>` contract so `tests/sdet-contract/` can verify any stack identically against `sdet-requirements-manifest.json`.

---

## 4. End-to-End Multi-Phase Execution Plan

| Phase | Scope & Key Deliverables | Primary RBAC Roles | Demo Tag Checkpoint | Status |
|---|---|---|---|---|
| **Phase 1** | **Round 1 Business Requirements (`BRQ`) & Gate 1:** Author 10 `BRQ`s, Nomenclature Registry, `ADR-001`, resolve `Q-DOM-001..007` & `Q-BUS-001..007`. | Product Owner | `demo/stage-01-brq-baseline`<br>`demo/stage-02-brq-approved` | **DONE** |
| **Phase 2** | **Round 2 Stakeholder Requirements (`SRQ`):** Author 9 `SRQ`s wired to `BRQ`s; route multi-role clarifications (`Q-SRQ-007`, `Q-UIUX-*`, `Q-ARC-*`). | Product Owner, UI/UX Lead | `demo/stage-03-srq-baseline` | **DONE** |
| **Phase 3** | **Architecture, Gate 1b & Capability (`CAP`) Layer:** Resolve multi-role questions; author `ADR-002..005`, `ARC-PTT-CORE-001`, 8 stack-agnostic `CAP`s, and `tools/pipeline_gate_runner.py`. | Architect, UI/UX Lead | `demo/stage-04-architecture-approved` | **DONE** |
| **Phase 4** | **System (`SYR`) & Non-Functional (`NFR`) Specifications:** Author stack-agnostic `SYR`s (SQLite/JSON schemas, `ptt-cli` JSON protocol, fiscal/category/redaction math, timer & goal state machines, Gate 1b UI state contracts) and measurable `NFR`s (`PRIV`, `REL`, `PERF`, `USE`, `ACC`, `TEST`). | Architect, UI/UX Lead, SDET Lead | `demo/stage-05-syr-nfr-contract-ready` | **DONE** |
| **Phase 5** | **Change Control, Task Decomposition & Test-First (`RED`) SDET Suite:** Author `CHG-2026-001`, bounded `TASK-0001..N` packets (explicit read/write paths & stop conditions), and build the black-box `tests/sdet-contract/` Python `unittest` harness failing `RED` until an app binary exists. | Agent Supervisor, SDET Lead | `demo/stage-06-sdet-red-and-task-packets` | **DONE** |
| **Phase 6** | **Core Domain Engine & Headless CLI (`GREEN` on `apps/macos-swiftui/`):** Implement Swift package `PTTCore` + `ptt-cli` (`TASK-0001`–`TASK-0005`: SQLite WAL migrations, attachment store, goals/revisions, work/timer engine, challenges/feedback, fiscal reports/redaction, local LLM adapters) and pass 100% of `tests/sdet-contract/`. | Agent Supervisor / Engineer, SDET Lead | `demo/stage-07-domain-and-cli-green` | **DONE** |
| **Phase 7** | **Native macOS Desktop & Menu-Bar App (`apps/macos-swiftui/`):** Build SwiftUI `MenuBarExtra` + global hotkey popover, full Desktop Window workspace, Swift Charts analytics, reflection check-ins, side-by-side redaction preview, Markdown/HTML/PDF export, opt-in notifications, and UI/accessibility tests (`TASK-0006`). | Agent Supervisor / Engineer, UI/UX Lead | `demo/stage-08-macos-app-v0.1` | **DONE** |
| **Phase 8** | *(Optional Demo Track)* **Multi-Stack Parity Proof (`apps/macos-electron/` or `apps/macos-tauri/`):** Implement a competing stack from the identical `CAP`/`SYR`/`NFR` control plane, pass the same `tests/sdet-contract/` suite, and demonstrate cross-stack vault portability. | Multi-Role Demo Teams | `demo/stage-09-multistack-parity` | **DEFERRED (OPTIONAL)** |
| **Phase 9** | **Reconciliation Audit, Packaging & Release Sign-Off (`REL-PTT-v0.1.0`):** Run full traceability & drift reconciliation across `BRQ -> SRQ -> CAP -> SYR/NFR -> TASK -> TEST -> CODE`, package signed macOS `.app`/`.zip`/`.dmg`, produce release evidence in `okf-knowledge/evidence/`, and sign off `v0.1.0`. | Release Authority | `demo/stage-09-release-v0.1.0`<br>`v0.1.0` | **DONE** |

---

## 5. Detailed Breakdown of Next Immediate Phase (Phase 4 Checklist)

When starting or continuing **Phase 4**, author the following stack-agnostic specifications and wire bidirectional links to the 8 `CAP` files:

### 5.1 System Requirements (`okf-knowledge/requirements/syr/`)
1. `SYR-PTT-CORE-DATA-001` (`DATA`) — Canonical SQLite table definitions (`performance_cycles`, `goals`, `goal_revisions`, `goal_milestones`, `categories`, `unplanned_subtypes`, `work_entries`, `goal_evidence_links`, `challenges`, `feedback_entries`, `attachments`, `reflection_checkins`, `ai_draft_suggestions`, `schema_migrations`) and `ptt-vault-backup-v1.json` interchange schema.
2. `SYR-PTT-CORE-INT-001` (`INT`) — Headless `ptt-cli --vault <path>` JSON command/response contract (`ADR-005`) for automated multi-stack SDET execution.
3. `SYR-PTT-CORE-INT-002` (`INT`) — `LocalCoachingProvider` adapter contract, loopback IP/host validation (`127.0.0.1` / `::1` enforcement, external host rejection), redaction-aware prompt assembly, and non-destructive draft persistence.
4. `SYR-PTT-CORE-UIUX-001` (`UIUX`) — Gate 1b UI state contract for dual-surface synchronization (Menu Bar quick-capture <-> Desktop Window), keyboard navigation shortcuts, and opt-in notification scheduling states.
5. `SYR-PTT-TIMELOG-FUNC-001` (`FUNC`) — Work entry validation, single-primary-category attribution invariant, custom category CRUD/archival rules, and managed attachment SHA-256 copy behavior.
6. `SYR-PTT-TIMELOG-STATE-001` (`STATE`) — Live Focus Timer state machine (`IDLE`, `RUNNING`, `SLEEP_IDLE_RECOVERY_PENDING`, `STOPPED_SAVED`, `DISCARDED`), auto-stop-on-new-timer transition, and `Keep all` / `Trim idle` / `Discard` math.
7. `SYR-PTT-GOALS-FUNC-001` (`FUNC`) — Fiscal cycle boundary date math (arbitrary start month `1..12`, fiscal quarter derivation), immutable `GoalRevision` snapshot creation on mid-cycle edits, multi-goal evidence linking without effort multiplication, and unplanned sub-type tagging.
8. `SYR-PTT-CHAL-FUNC-001` (`FUNC`) — Challenge & knowledge-gap CRUD, optional impact metrics (`blocked_minutes`, `severity`, `recurrence_group`), and one-step promotion of knowledge-gap challenges into linked personal growth goals.
9. `SYR-PTT-FDBK-FUNC-001` (`FUNC`) — Manual peer/stakeholder/manager feedback CRUD, multi-entity linking, attachment references, and `exclude_from_export` flagging.
10. `SYR-PTT-REPORT-FUNC-001` (`FUNC`) — Deterministic weekly, monthly, quarterly, and year-end aggregation rules, historical cycle-over-cycle delta calculations, and `Full Vault` vs. `Redacted Export` reconciliation math (including optional `Private / Unlisted Work (Xh)` line item).
11. `SYR-PTT-REPORT-UIUX-001` (`UIUX`) — Gate 1b UI state contract for the interactive review workspace, structured reflection check-ins, side-by-side redaction export preview, and `DraftSuggestion` AI badge states.

### 5.2 Non-Functional Requirements (`okf-knowledge/requirements/nfr/`)
1. `NFR-PTT-CORE-PRIV-001` (`PRIV`) — Zero unsolicited external network egress; loopback-only socket constraint for local HTTP LLM providers; verified redaction absence in exported Markdown/HTML/PDF byte streams.
2. `NFR-PTT-CORE-REL-001` (`REL`) — SQLite `WAL` + `FULL`/`NORMAL` durability, foreign-key enforcement, atomic attachment copy-before-commit, and active timer crash/restart recovery without data loss.
3. `NFR-PTT-CORE-PERF-001` (`PERF`) — Quick-capture ready latency (`< 150 ms`), single work-entry write latency (`< 50 ms`), and full year-end aggregation query latency (`< 500 ms` on a 5-year / 25,000-entry synthetic vault).
4. `NFR-PTT-CORE-USE-001` (`USE`) & `NFR-PTT-CORE-ACC-001` (`ACC`) — Keyboard-only Quick Log completion in `<= 4` field stops, screen-reader label completeness, and Light/Dark/High-Contrast token compliance.
5. `NFR-PTT-CORE-TEST-001` (`TEST`) — 100% of `SYR` and `NFR` acceptance criteria represented in `sdet-requirements-manifest.json` and executable headlessly via `ptt-cli` without GUI flakiness.

### 5.3 Active Phase 5 Checklist (Change Control, Bounded Task Packets & `RED` SDET Suite)
1. **Change Proposal (`okf-knowledge/changes/CHG-2026-001-ptt-v0.1-foundation/proposal.md`):**
   - Bind baseline tag `demo/stage-05-syr-nfr-contract-ready`, impacted `CAP`/`SYR`/`NFR` IDs, and primary stack target `apps/macos-swiftui/`.
2. **Bounded Agent Task Packets (`okf-knowledge/tasks/TASK-0001..0006`):**
   - `TASK-0001`: SQLite `WAL` vault engine, migrations, seeded taxonomy, SHA-256 attachment store, and JSON/CSV backup/restore (`SYR-PTT-CORE-DATA-001`, `NFR-PTT-CORE-REL-001`).
   - `TASK-0002`: Fiscal cycle date math, goal CRUD, immutable `goal_revisions` snapshots, milestones, and unplanned sub-type engine (`SYR-PTT-GOALS-FUNC-001`).
   - `TASK-0003`: Single-primary-category work ledger, custom categories, and singleton sleep/idle-safe live timer state machine (`SYR-PTT-TIMELOG-FUNC-001`, `SYR-PTT-TIMELOG-STATE-001`).
   - `TASK-0004`: Challenge & knowledge-gap tracker (with `promote-to-goal`) and manual peer/manager feedback repository (`SYR-PTT-CHAL-FUNC-001`, `SYR-PTT-FDBK-FUNC-001`).
   - `TASK-0005`: Multi-horizon aggregation/redaction reconciliation engine, Markdown/HTML/PDF exporters, `LocalCoachingProvider` loopback/on-device adapters, and `ptt-cli` binary (`SYR-PTT-CORE-INT-001`, `SYR-PTT-CORE-INT-002`, `SYR-PTT-REPORT-FUNC-001`).
   - `TASK-0006`: Native macOS Desktop Workspace + Menu Bar quick-capture app in `apps/macos-swiftui/` (`SYR-PTT-CORE-UIUX-001`, `SYR-PTT-REPORT-UIUX-001`, `NFR-PTT-CORE-USE-001`, `NFR-PTT-CORE-ACC-001`).
3. **Test-First (`RED`) Black-Box SDET Suite (`tests/sdet-contract/`):**
   - Author Python `pytest` suite parameterized by `--ptt-cli-bin` that loads `okf-knowledge/sdet-contract/sdet-requirements-manifest.json`, asserts 100% domain `SYR-*-AC##` & `NFR` coverage mappings, and fails `RED` cleanly until `ptt-cli` is built in Phase 6.
   - Enhance `tools/pipeline_gate_runner.py` (Gate 2) to validate `TASK-####` read/write/prohibited path boundaries and SDET test-to-AC coverage.

---

## 6. Session Handover Update Protocol

Before ending a session, tagging a milestone, or handing off due to context-window growth:
1. Run `python3 tools/pipeline_gate_runner.py` and ensure all checks pass (or explicitly document intentional `open` demo blockers if creating a Fail-Closed demo checkpoint).
2. Update the YAML frontmatter (`current_phase`, `last_updated`, `latest_demo_tag`) and **Section 2 (Current State Snapshot)** at the top of this file.
3. Append a new dated entry to **Section 7 (Append-Only Session Handover Log)** listing:
   - Commits & tags created,
   - Decisions / artifacts completed,
   - Uncommitted work (ideally none — commit clean state before handover),
   - Exact first step for the next session.

---

## 7. Append-Only Session Handover Log

### Handover Entry `SH-001` — 2026-11-27 (Session 01: Project Inception through Approved Architecture & `CAP` Baseline)

- **Active Roles Exercised:** Product Owner -> UI/UX Lead -> Architect
- **Commits & Demo Tags Published to `origin` (`main`):**
  1. `c2e9858` (`demo/stage-01-brq-baseline`) — Initialized OKF vault, `nomenclature-registry.yml` (`PTT`), `ADR-001`, 10 `provisional` `BRQ`s, and 6 `open` Gate 1 questions (`Q-BUS-001..006`).
  2. `c636fd6` (`demo/stage-02-brq-approved`) — Resolved `Q-BUS-001..007` and promoted all 10 `BRQ`s to `approved` (Gate 1 PASS).
  3. `e17d500` (`demo/stage-03-srq-baseline`) — Authored 9 `SRQ`s bidirectionally linked to `BRQ`s with 6 multi-role `open` questions (`Q-SRQ-007`, `Q-UIUX-001..002`, `Q-ARC-001..003`).
  4. `84c936d` (`demo/stage-04-architecture-approved`) — Resolved all 6 multi-role questions + `Q-ARC-004` (multi-stack isolation); promoted all `SRQ`s to `approved`; authored `ADR-002`..`ADR-005`, `ARC-PTT-CORE-001`, 8 stack-agnostic `CAP`s, `tools/pipeline_gate_runner.py`, and compiled `sdet-requirements-manifest.json`.
- **Key Decisions Locked:**
  - Native Swift & SwiftUI (`apps/macos-swiftui/`) is Primary Stack #1, while `okf-knowledge/` remains strictly stack-agnostic (`ADR-002`) and verifies implementations via a shared SQLite/JSON vault (`ADR-003`) + headless `ptt-cli` (`ADR-005`).
  - Optional v1 AI coaching uses pluggable local-only providers (`Ollama 127.0.0.1` + `Apple Foundation Models` on macOS 26+) with an offline deterministic default (`ADR-004`).
- **Next Immediate Action for Next Session (`Phase 4`):**
  - Execute **Section 5 (Phase 4 Checklist)**: author the 11 `SYR` files in `okf-knowledge/requirements/syr/` and 6 `NFR` files in `okf-knowledge/requirements/nfr/`, wire bidirectional `CAP <-> SYR` and `constrained_by` `NFR` links, re-run `python3 tools/pipeline_gate_runner.py` to compile the full `SYR`/`NFR` SDET manifest, and tag `demo/stage-05-syr-nfr-contract-ready`.

### Handover Entry `SH-002` — 2026-11-27 (Phase 4 Completed: Full Stack-Agnostic `SYR` & `NFR` Contract Baseline)

- **Active Roles Exercised:** Architect -> UI/UX Lead -> SDET / QA Lead
- **Artifacts Completed:**
  1. Authored all **11 System Requirements (`SYR`)** in `okf-knowledge/requirements/syr/` covering the SQLite WAL schema & `ptt-vault-backup-v1.json` interchange (`SYR-PTT-CORE-DATA-001`), headless `ptt-cli` JSON envelope (`SYR-PTT-CORE-INT-001`), `LocalCoachingProvider` loopback/redaction contract (`SYR-PTT-CORE-INT-002`), Gate 1b UI state contracts (`SYR-PTT-CORE-UIUX-001`, `SYR-PTT-REPORT-UIUX-001`), single-primary-category work entry & custom category lifecycle (`SYR-PTT-TIMELOG-FUNC-001`), live timer singleton & sleep/idle state machine (`SYR-PTT-TIMELOG-STATE-001`), fiscal cycle date math & immutable goal revisions (`SYR-PTT-GOALS-FUNC-001`), challenge impact & gap-to-goal promotion (`SYR-PTT-CHAL-FUNC-001`), manual feedback persistence (`SYR-PTT-FDBK-FUNC-001`), and multi-horizon aggregation + redaction reconciliation math (`SYR-PTT-REPORT-FUNC-001`).
  2. Authored all **6 Non-Functional Requirements (`NFR`)** in `okf-knowledge/requirements/nfr/` with machine-readable `parameters` budgets (`NFR-PTT-CORE-PRIV-001`, `NFR-PTT-CORE-REL-001`, `NFR-PTT-CORE-PERF-001`, `NFR-PTT-CORE-USE-001`, `NFR-PTT-CORE-ACC-001`, `NFR-PTT-CORE-TEST-001`).
  3. Wired 100% symmetrical `CAP <-> SYR` (`upstream`/`downstream`) and `NFR <-> CAP/SYR` (`constrains`/`constrained_by`) links, and enhanced `tools/pipeline_gate_runner.py` to enforce `constrains`/`constrained_by` symmetry and export `parameters` into `sdet-requirements-manifest.json`.
  4. Committed and tagged Phase 4 baseline on `main` as `demo/stage-05-syr-nfr-contract-ready` (`0` uncommitted files).
- **Next Immediate Action (`Phase 5`):**
  1. Execute **Section 5.3 (Active Phase 5 Checklist)**: author `okf-knowledge/changes/CHG-2026-001-ptt-v0.1-foundation/proposal.md` and bounded agent task packets `TASK-0001`..`TASK-0006` in `okf-knowledge/tasks/`.
  2. Implement the stack-agnostic black-box `tests/sdet-contract/` Python `pytest` suite reading `sdet-requirements-manifest.json` and targeting `--ptt-cli-bin`, verifying `RED` failure state prior to Phase 6 implementation (`demo/stage-06-sdet-red-and-task-packets`).

### Handover Entry `SH-003` — 2026-11-27 (Phase 5 Completed: `CHG-2026-001`, Bounded `TASK-0001..0006` & `RED` Black-Box SDET Suite)

- **Active Roles Exercised:** Agent Supervisor -> SDET / QA Lead
- **Artifacts Completed:**
  1. Authored [CHG-2026-001](../changes/CHG-2026-001-ptt-v0.1-foundation/proposal.md) and **6 bounded agent task packets** (`TASK-0001`–`TASK-0006`) in `okf-knowledge/tasks/`, with `TASK-0002`, `TASK-0003`, and `TASK-0004` structured as parallelizable siblings with strictly disjoint `writable_paths` and protected `prohibited_paths` (`okf-knowledge/**`, `tests/sdet-contract/**`, `tools/**`).
  2. Authored the zero-dependency Python 3 `unittest` **Black-Box Multi-Stack SDET Contract Suite** (`tests/sdet-contract/`):
     - Documented exact `ptt-cli` JSON wire protocol in `tests/sdet-contract/README.md`.
     - Implemented 5 contract test modules (`test_01`..`test_05`) covering **33 / 33 (`100%`)** of domain `SYR` acceptance criteria + 10 headless `NFR` ACs (`43` total `@verifies_ac` mappings), including SQLite WAL/FK/table inspection, SHA-256 attachment rollback safety, April–March fiscal quarter math, goal revision snapshots, single-category multi-goal zero-double-counting, live timer sleep/idle recovery with `--now` clock injection, loopback Ollama prompt redaction, external AI host `PTT-ERR-PRIVACY-ENDPOINT` blocking, zero-leak Markdown/HTML/PDF/JSON exports, and the 25,000-entry / 5-year `<500ms` year-end rollup benchmark.
     - Verified `TDD State: RED` (`okf-knowledge/evidence/latest-sdet-report.json`) prior to any application code.
  3. Upgraded `tools/pipeline_gate_runner.py` with **Gate 2** (`evaluate_gate2_tasks_and_sdet`), deterministically verifying task requirement/ADR links, protected control-plane paths, parallel writable-path disjointness, and 100% SDET manifest AC coverage (`PASS`).
  4. Committed and tagged Phase 5 baseline on `main` as `demo/stage-06-sdet-red-and-task-packets` (`0` uncommitted files).
- **Next Immediate Action (`Phase 6`):**
  1. Execute **Phase 6** in `apps/macos-swiftui/`: implement `TASK-0001`, then `TASK-0002` + `TASK-0003` + `TASK-0004` (in parallel or sequence respecting boundaries), then `TASK-0005` (`ptt-cli`), and run `python3 tests/sdet-contract/run_sdet_contract.py --ptt-cli-bin apps/macos-swiftui/.build/release/ptt-cli` until 100% **`GREEN`**.

### Handover Entry `SH-004` — 2026-11-27 (Phase 6 Completed: `PTTCore` & `ptt-cli` Built — Black-Box SDET Suite `100% GREEN`)

- **Active Roles Exercised:** Agent Supervisor / Engineer -> SDET / QA Lead
- **Artifacts & Code Completed (`apps/macos-swiftui/`):**
  1. **`TASK-0001` (`completed`):** Bootstrapped `Package.swift` (Swift 6, zero third-party network dependencies), `PTTError`, `ClockProvider` / `PTTDateCodec`, `DomainModels`, `SQLiteDatabase` (`WAL`, `synchronous=NORMAL`, `busy_timeout=5000`, `foreign_keys=ON`, nested `SAVEPOINT` transactions), and `VaultStorage` (17-table schema, seeded categories & unplanned sub-types, SHA-256 atomic `attachments/` staging + rollback cleanup, `ptt-vault-backup-v1.json` backup/restore with SHA-256 digest verification, and RFC-4180 CSV export).
  2. **`TASK-0002` (`completed`):** Implemented `FiscalCalendar` (arbitrary `1..12` start month + `Q1..Q4` derivation) and `GoalService` (`assigned`/`personal_growth` goals, health badges, milestones, immutable `goal_revisions` snapshots, custom unplanned sub-types).
  3. **`TASK-0003` (`completed`):** Implemented `WorkLedgerService` (single-primary-category 100% math, multi-goal links, custom category CRUD/archival, fast `batchLogWork`) and `LiveTimerService` (`IDLE` / `RUNNING` / `SLEEP_IDLE_RECOVERY_PENDING` singleton state machine, auto-stop handoff, `KEEP_ALL` / `TRIM_IDLE` / `DISCARD` math).
  4. **`TASK-0004` (`completed`):** Implemented `ChallengeService` (`recurrence_key` grouping, `promoteToGoal` into `personal_growth` goal or milestone) and `FeedbackService` (validated cross-entity `feedback_links`, attachments, `exclude_from_export`).
  5. **`TASK-0005` (`completed`):** Implemented `ReportAndExportService` (weekly/monthly/quarterly/year-end summaries, cycle-over-cycle deltas, `Private / Unlisted Work ({hours}h)` redaction reconciliation, Markdown/HTML/CoreGraphics-PDF/JSON exporters), `LocalCoachingService` (`disabled` default, strict `127.0.0.1`/`::1` loopback enforcement on `ollama_loopback`, redaction-aware prompts, non-destructive `ai_draft_suggestions`), `PTTContainer`, and `ptt-cli`.
- **Verification Evidence:**
  - `swift test --package-path apps/macos-swiftui`: **5 / 5 suites passed** (`0` warnings, `0.025s`).
  - `python3 tests/sdet-contract/run_sdet_contract.py --ptt-cli-bin apps/macos-swiftui/.build/release/ptt-cli`: **13 / 13 black-box contract tests `OK` (`TDD State: GREEN` in `2.82s`)**, including the 25,000-entry / 5-year year-end benchmark (`<500ms` budget) — **with zero modifications to `tests/sdet-contract/**` or `okf-knowledge/requirements/**`**.
- **Next Immediate Action (`Phase 7`):**
  1. Commit and tag `demo/stage-07-domain-and-cli-green` if desired.
  2. Execute **`TASK-0006`** (`apps/macos-swiftui/Sources/PTTMacApp/**` & `Tests/PTTMacAppTests/**`): implement the native SwiftUI dual-surface macOS application (`MenuBarExtra` + global hotkey quick-capture popover, full Desktop Workspace window with `Swift Charts`, reflection check-ins, side-by-side `FULL_VAULT_SOURCE` vs. `REDACTED_EXPORT_OUTPUT` preview, `LOCAL_AI_DRAFT_UNREVIEWED` badges, and opt-in notification scheduler).

### Handover Entry `SH-005` — 2026-11-27 (Stage 07 Tagged + Phase 7 Completed: Native macOS SwiftUI Dual-Surface App `PTTMacApp`)

- **Active Roles Exercised:** Agent Supervisor / Engineer -> UI/UX Lead -> SDET / QA Lead
- **Commits & Demo Tags Published:**
  - Committed and pushed Phase 6 on `main` at `388b6a2` and tagged `demo/stage-07-domain-and-cli-green`.
- **Phase 7 Artifacts & Code Completed (`TASK-0006` — `apps/macos-swiftui/Sources/PTTMacApp/` & `Tests/PTTMacAppTests/`):**
  1. [PTTMacApp.swift](../../apps/macos-swiftui/Sources/PTTMacApp/PTTMacApp.swift) — Dual-scene macOS app declaring `WindowGroup("Personal Time Tracker", id: "desktop-workspace")` with `⌘1`–`⌘5` & `⇧⌘E` shortcuts alongside `MenuBarExtra` (`menuBarTitleText` + `menuBarSystemImage` live status badge).
  2. [AppViewModel.swift](../../apps/macos-swiftui/Sources/PTTMacApp/AppViewModel.swift) — `@MainActor @Observable` state coordinator synchronizing live vault mutations across `MENU_BAR_QUICK_CAPTURE` and `DESKTOP_WORKSPACE`, smart last-used category defaults, `NSWorkspace` sleep/wake idle detection, side-by-side preview generation, and `COACHING_DISABLED` / `LOCAL_AI_DRAFT_UNREVIEWED` / `USER_EDITED_DRAFT` transitions.
  3. [MenuBarQuickCaptureView.swift](../../apps/macos-swiftui/Sources/PTTMacApp/MenuBarQuickCaptureView.swift) — Auto-focused `QUICK_LOG` (`<=3` mandatory fields, `<=4` tab stops, `⌘↩` submit), `LIVE_TIMER` (with `Trim Idle` / `Keep All` / `Discard` recovery banner), and `FAST_CHALLENGE` popover.
  4. [DesktopWorkspaceView.swift](../../apps/macos-swiftui/Sources/PTTMacApp/DesktopWorkspaceView.swift) & [ExportRedactionPreviewSheet.swift](../../apps/macos-swiftui/Sources/PTTMacApp/ExportRedactionPreviewSheet.swift) — Six-section desktop workspace (`Overview`, `Time & Categories`, `Goals & Cycles`, `Challenges & Feedback`, `Reviews & Export` with `Swift Charts` & Reflection Check-Ins, and `Privacy & Vault`) plus the two-pane `FULL_VAULT_SOURCE` vs. `REDACTED_EXPORT_OUTPUT` confirmation modal.
  5. [NotificationScheduler.swift](../../apps/macos-swiftui/Sources/PTTMacApp/NotificationScheduler.swift) — Silent-by-default (`DISABLED_SILENT`) reminder scheduler suppressing duplicate daily/weekly reminders once logged/reflected.
  6. [PTTMacAppStateContractTests.swift](../../apps/macos-swiftui/Tests/PTTMacAppTests/PTTMacAppStateContractTests.swift) — Verifies all 7 Gate 1b `UIUX` acceptance criteria (`SYR-PTT-CORE-UIUX-001-AC01..04`, `SYR-PTT-REPORT-UIUX-001-AC01..03`).
- **Verification Evidence:**
  - `swift test --package-path apps/macos-swiftui`: **6 / 6 suites (`7 / 7` tests) passed, `0` compiler warnings**.
  - `python3 tests/sdet-contract/run_sdet_contract.py --ptt-cli-bin apps/macos-swiftui/.build/release/ptt-cli`: **13 / 13 black-box contract tests `GREEN`**.
  - `python3 tools/pipeline_gate_runner.py`: **Gate 1 `PASS` & Gate 2 `PASS`**.
  - Committed and tagged Phase 7 baseline on `main` as `demo/stage-08-macos-app-v0.1` (`0` uncommitted files).
- **Next Immediate Action (`Phase 8` or `Phase 9`):**
  1. Choose between **Phase 8 *(Optional Multi-Stack Parity Demo Track — e.g., `apps/macos-electron/` passing the identical `tests/sdet-contract/` suite)*** or proceeding directly to **Phase 9 *(Full End-to-End Traceability & Drift Reconciliation Report + `v0.1.0` Release Sign-Off)***.

### Handover Entry `SH-006` — 2026-11-30 (Phase 9 Completed: End-to-End Reconciliation, macOS Packaging & `v0.1.0` Release Sign-Off)

- **Active Roles Exercised:** Architect -> SDET / QA Lead -> Release Authority
- **Scope Decision:** Optional Phase 8 (`Multi-Stack Parity Demo Track`) explicitly deferred per Product Owner instruction while preserving 100% stack-agnostic control-plane isolation (`ADR-002`, `ADR-005`).
- **Phase 9 Artifacts & Release Engineering Completed:**
  1. **100% Verifiable AC Test Coverage (`55 / 55` `SYR` + `NFR` ACs):** Expanded [PTTMacAppStateContractTests.swift](../../apps/macos-swiftui/Tests/PTTMacAppTests/PTTMacAppStateContractTests.swift) (`8 / 8` Swift tests across `6 / 6` suites) with machine-auditable `@Test` verification for `NFR-PTT-CORE-PERF-001-AC01` (`NSHostingView` Quick-Capture open/layout p95 `<150ms`), `NFR-PTT-CORE-USE-001-AC01..02`, and `NFR-PTT-CORE-ACC-001-AC01..02`, complementing the `43` `@verifies_ac` mappings in `tests/sdet-contract/`.
  2. **Gate 3 End-to-End Reconciliation Engine ([pipeline_gate_runner.py](../../tools/pipeline_gate_runner.py)):** Added `evaluate_gate3_end_to_end_reconciliation` verifying vertical `BRQ -> SRQ -> CAP -> SYR/NFR` reachability (`0` orphans), `6/6` `TASK-####` completion, `28/28` stack source/test files governed by declared `writable_paths` (`0` unowned code drift), and `55/55` (`100.0%`) `SYR`+`NFR` AC automated test coverage, emitting [release-reconciliation-matrix.json](../evidence/release-reconciliation-matrix.json).
  3. **Reproducible macOS Release Packager ([package_macos_release.sh](../../tools/package_macos_release.sh)):** Assembled and ad-hoc signed `Personal Time Tracker.app` (`com.ptt.macos.PersonalTimeTracker`, `NSAllowsArbitraryLoads=false`, bundled `PTTMacApp` + `ptt-cli`), `PersonalTimeTracker-v0.1.0-macos-arm64.zip` (`~1.19 MB`), `PersonalTimeTracker-v0.1.0-macos-arm64.dmg` (`~2.08 MB`), and `otool -L` dynamic library privacy audit (`0` non-Apple dynamic libraries) in [latest-package-report.json](../evidence/latest-package-report.json).
  4. **Governance & Release Sign-Off Records:** Authored [DRIFT-2026-001](../drift-reports/DRIFT-2026-001-v0.1.0-reconciliation-audit.md) and [REL-PTT-v0.1.0](../evidence/REL-PTT-v0.1.0-signoff.md); promoted [CHG-2026-001](../changes/CHG-2026-001-ptt-v0.1-foundation/proposal.md) to `Released_v0.1.0`.
- **Verification & Release Tags:**
  - `python3 tools/pipeline_gate_runner.py`: **Check 1 `PASS`, Gate 1 `PASS`, Gate 2 `PASS`, Gate 3 `PASS` (`0` drift violations)**.
  - `swift test --package-path apps/macos-swiftui`: **6 / 6 suites (`8 / 8` tests) `PASS`, `0` warnings**.
  - `python3 tests/sdet-contract/run_sdet_contract.py`: **13 / 13 black-box tests `GREEN`** against both `.build/release/ptt-cli` and packaged `Personal Time Tracker.app/Contents/MacOS/ptt-cli`.
  - Tagged and pushed **`v0.1.0`** and **`demo/stage-09-release-v0.1.0`** on `main`.
- **Next Immediate Action (Future Sessions):**
  - `v0.1.0` lifecycle is complete. Any future enhancement (`v0.2.0` Change Proposal `CHG-2026-002`) or optional Phase 8 multi-stack parity demonstration (`apps/macos-electron/` or `apps/macos-tauri/`) can branch cleanly from `v0.1.0` following the **Section 1 Bootstrap Protocol**.

### Handover Entry `SH-007` — 2026-11-30 (`CHG-2026-002` Completed: Multi-Format Goal Import, Staging Customization & `v0.2.0` Release Sign-Off)

- **Active Roles Exercised:** Product Owner -> UI/UX Lead -> Architect -> Agent Supervisor / Engineer -> SDET / QA Lead -> Release Authority
- **Governance, Requirements & Change Control Completed:**
  1. Recorded and approved `Q-BUS-008`, `Q-SRQ-008`, `Q-UIUX-003`, and `Q-ARC-005` (`31` total `approved` clarifications, `0` `open`/`provisional`).
  2. Updated `BRQ-PTT-GOALS-BUS-001`, `SRQ-PTT-GOALS-USER-001`, `CAP-PTT-GOALS-SVC-001`, `CAP-PTT-CORE-UIUX-001`, `SYR-PTT-CORE-INT-001`, and constraining `NFR`s; authored stack-agnostic [SYR-PTT-GOALS-INT-001](../requirements/syr/SYR-PTT-GOALS-INT-001.md) (`AC01..04`) and [SYR-PTT-GOALS-UIUX-001](../requirements/syr/SYR-PTT-GOALS-UIUX-001.md) (`AC01..03`).
  3. Authored [CHG-2026-002](../changes/CHG-2026-002-goal-import-and-customization/proposal.md), bounded task packets [TASK-0007](../tasks/TASK-0007-multi-format-goal-importer-and-cli.md) & [TASK-0008](../tasks/TASK-0008-macos-goal-import-customization-sheet.md), and test-first (`RED -> GREEN`) black-box suite [test_06_goal_import_and_customization.py](../../tests/sdet-contract/test_06_goal_import_and_customization.py).
- **Code & Packaging Completed (`apps/macos-swiftui/`):**
  1. [GoalImportService.swift](../../apps/macos-swiftui/Sources/PTTCore/Services/GoalImportService.swift) — Zero-dependency local `.xlsx` OOXML parser (handling 2-row merged headers + pillar divider rows), SMART `.md` parser (extracting `FY27 (September 2026 – August 2027)` cycle metadata, SMART fields, `Evidence Type`, and `Quarterly Milestones` tables), `.csv`/`.json` parsers, deterministic `[Q1]..[Q4]` target-date calculation, and transactional `create_new` / `skip` / `revise_existing` merge engine; exposed on `ptt-cli goal import-preview` & `goal import-apply`.
  2. [GoalImportSheet.swift](../../apps/macos-swiftui/Sources/PTTMacApp/GoalImportSheet.swift) — Interactive two-pane `CANDIDATE_SELECTION_LIST` & `CANDIDATE_CUSTOMIZATION_EDITOR` modal (`⇧⌘I` or **Import Goals (`.xlsx` / `.md` / `.csv`)...** in `Goals & Cycles`) with subset selection, 1-click suggested fiscal cycle creation, inline editing of title/kind/priority/description/milestones, and target-goal duplicate merge picker.
  3. Authored [DRIFT-2026-002](../drift-reports/DRIFT-2026-002-v0.2.0-goal-import-reconciliation.md) and [REL-PTT-v0.2.0](../evidence/REL-PTT-v0.2.0-signoff.md); rebuilt signed `v0.2.0` `Personal Time Tracker.app`, `.zip`, and `.dmg`.
- **Verification & Release Tags:**
  - `python3 tools/pipeline_gate_runner.py`: **Check 1 `PASS`, Gate 1 `PASS`, Gate 2 `PASS`, Gate 3 `PASS` (`0` drift violations across `46` requirements -> `8` tasks -> `62/62` = `100.0%` ACs -> `31` governed stack files)**.
  - `swift test --package-path apps/macos-swiftui`: **7 / 7 suites (`10 / 10` tests) `PASS`, `0` warnings**.
  - `python3 tests/sdet-contract/run_sdet_contract.py`: **14 / 14 black-box tests `GREEN`**.
  - Tagged and pushed **`v0.2.0`** and **`demo/stage-10-goal-import-v0.2.0`** on `main`.
