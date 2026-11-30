# Personal Time Tracker (`PTT`)

**Personal Time Tracker (`PTT`)** is a private, local-first macOS desktop application designed to help engineers and staff understand where their working time goes, accumulate concrete evidence toward evolving annual and personal growth goals, surface unplanned/non-goal work, capture technical/educational/communication challenges, record peer and management feedback, and synthesize weekly, monthly, quarterly, and year-end alignment summaries.

## Dual Purpose of This Repository

1. **Product Delivery (`main`):** Active specification, architecture, implementation, and verification of the `PTT` macOS desktop application.
2. **AI-PIPELINE Multi-Role Lifecycle Reference:** Tagged lifecycle checkpoints enabling Product Owners, Architects, UI/UX Leads, Agent Supervisors, SDETs, and Release Authorities to walk through or rehearse spec-driven gates from known baselines.

## Canonical Knowledge Vault (`okf-knowledge/`)

All product requirements, architecture decisions, nomenclature governance, and clarification ledgers live in [okf-knowledge/README.md](okf-knowledge/README.md):

- [Master Execution Plan, Phase Tracker & Session Handover Ledger](okf-knowledge/governance/execution-plan-and-handover-ledger.md) — **Read first when starting a new session or after context compaction**
- [Vault Overview & Traceability Matrix](okf-knowledge/README.md)
- [Controlled Nomenclature Registry (`PTT`)](okf-knowledge/governance/nomenclature-registry.yml)
- [Clarification & Decision Ledger (`OPEN` / `PROVISIONAL` / `APPROVED`)](okf-knowledge/governance/clarification-ledger.md)
- [Architecture Decision Records (`ADR-001`–`ADR-005`)](okf-knowledge/adr/)
- [System & Multi-Stack Architecture (`ARC-PTT-CORE-001`)](okf-knowledge/architecture/ARC-PTT-CORE-001-system-and-multi-stack-architecture.md)
- [Business Requirements (`BRQ`)](okf-knowledge/requirements/brq/)
- [Stakeholder Requirements (`SRQ`)](okf-knowledge/requirements/srq/)
- [Capability Requirements (`CAP`)](okf-knowledge/requirements/cap/)
- [System Requirements (`SYR`)](okf-knowledge/requirements/syr/)
- [Non-Functional Requirements (`NFR`)](okf-knowledge/requirements/nfr/)
- [Change Proposals (`CHG-2026-001` & `CHG-2026-002`)](okf-knowledge/changes/)
- [Bounded Agent Task Packets (`TASK-0001`–`TASK-0008`)](okf-knowledge/tasks/)
- [Stack-Agnostic SDET Manifest](okf-knowledge/sdet-contract/sdet-requirements-manifest.json)
- [Black-Box Multi-Stack SDET Contract Suite (`tests/sdet-contract/`)](tests/sdet-contract/README.md)
- [End-to-End Traceability & Drift Reconciliation Audits (`DRIFT-2026-001`, `DRIFT-2026-002`)](okf-knowledge/drift-reports/DRIFT-2026-002-v0.2.0-goal-import-reconciliation.md)
- [Release Sign-Off Records (`REL-PTT-v0.1.0`, `REL-PTT-v0.2.0`)](okf-knowledge/evidence/REL-PTT-v0.2.0-signoff.md)
- [Deterministic Gate & Multi-Stack Isolation Runner (`Gate 1`, `Gate 2`, `Gate 3`)](tools/pipeline_gate_runner.py)
- [Reproducible macOS Release Packager (`.app`, `.zip`, `.dmg`)](tools/package_macos_release.sh)

## Demo Lifecycle Checkpoints

Use annotated `demo/*` tags to launch a clean demo branch or Git worktree at a specific AI-SDLC stage without disturbing `main`:

| Tag | Lifecycle Stage | Gate State |
|---|---|---|
| `demo/stage-01-brq-baseline` | Round 1 Provisional Business Requirements (`BRQ`) + 6 Open `Q-BUS-*` Clarifications | Pre-Gate 1 (Fail-Closed Hold) |
| `demo/stage-02-brq-approved` | Gate 1 Approved Business Requirements (`BRQ`) + 14 Approved Clarifications (`Q-DOM-*`, `Q-BUS-*`) | Gate 1 Passed (Ready for `SRQ` & Architecture) |
| `demo/stage-03-srq-baseline` | Round 2 Stakeholder Requirements (`9 SRQ`s wired to `10 BRQ`s) + 6 Multi-Role Open Clarifications (`Product Owner`, `UI/UX Lead`, `Architect`) | Multi-Role Hold (`SRQ` / Gate 1b / Architecture) |
| `demo/stage-04-architecture-approved` | Approved `SRQ`s, `ADR-002..005`, `ARC-PTT-CORE-001`, 8 Stack-Agnostic `CAP`s, SDET Manifest & Gate Runner | Architecture & Gate 1b Cleared (Ready for `SYR`/`NFR` & Multi-Stack Build) |
| `demo/stage-05-syr-nfr-contract-ready` | Complete 5-Layer Requirement Baseline (`10 BRQ`, `9 SRQ`, `8 CAP`, `11 SYR`, `6 NFR`) + Compiled 25-Spec Stack-Agnostic SDET Contract | Full Spec & Contract Frozen (Ready for `TASK-####` & Test-First `RED` SDET Suite) |
| `demo/stage-06-sdet-red-and-task-packets` | `CHG-2026-001`, 6 Bounded `TASK-####` Packets (Parallelizable DAG), Gate 2 Verifier & Black-Box SDET Suite (`33/33` Domain `SYR` ACs, TDD `RED`) | Gate 1 & Gate 2 Passed — Pre-Code TDD `RED` Baseline (Ready for Phase 6 Implementation) |
| `demo/stage-07-domain-and-cli-green` | Native Swift `PTTCore` + `ptt-cli` (`TASK-0001..0005` Completed) Passing `13/13` Black-Box SDET Contract Tests (`TDD GREEN`) | Domain & Headless Contract `100% GREEN` (Ready for Phase 7 macOS SwiftUI UI) |
| `demo/stage-08-macos-app-v0.1` | Full Native SwiftUI macOS App `PTTMacApp` (`TASK-0006` Completed: `MenuBarExtra` + Desktop Workspace, `Swift Charts`, Side-by-Side Redaction Preview & Gate 1b UI Tests) | All `6/6` Tasks Completed & Verified (`7/7` Swift Tests + `13/13` Black-Box SDET `GREEN`) |
| `demo/stage-09-release-v0.1.0` / `v0.1.0` | Phase 9 Release Reconciliation & Sign-Off (`REL-PTT-v0.1.0`, `DRIFT-2026-001`, Gate 3 `55/55` AC Matrix, Signed macOS `.app`/`.zip`/`.dmg` Packager) | Gate 1, Gate 1b, Gate 2 & Gate 3 `PASS` — Production `v0.1.0` Signed Off (`0` Drift Violations) |
| `demo/stage-10-goal-import-v0.2.0` / `v0.2.0` | `CHG-2026-002` Multi-Format Goal Import (`.xlsx`, SMART `.md`, `.csv`, `.json`), Interactive Staging Customization (`⇧⌘I`), Cycle Auto-Detection & Duplicate Revision Merge (`TASK-0007..0008`) | `46` Approved Specs, `62/62` (`100%`) ACs Verified (`14/14` SDET + `10/10` Swift), Production `v0.2.0` Signed Off |

```bash
# Spin up an isolated branch from the Round 1 BRQ demo checkpoint:
git switch -c demo-session demo/stage-01-brq-baseline
```

## Building, Running & Verifying (`apps/macos-swiftui/`)

```bash
# 1. Run deterministic OKF Control-Plane Gates (Nomenclature v2, Symmetry, Stack-Isolation, Gate 1 & Gate 2):
python3 tools/pipeline_gate_runner.py

# 2. Run all Swift Core + Gate 1b macOS UI State Contract Tests:
swift test --package-path apps/macos-swiftui

# 3. Build release binaries (ptt-cli & PTTMacApp) and run the independent Black-Box SDET Contract Suite:
swift build -c release --package-path apps/macos-swiftui
python3 tests/sdet-contract/run_sdet_contract.py --ptt-cli-bin apps/macos-swiftui/.build/release/ptt-cli

# 4. Launch the Native macOS Desktop Workspace + Menu Bar Application:
swift run --package-path apps/macos-swiftui PTTMacApp

# 5. Assemble ad-hoc signed macOS bundle ('Personal Time Tracker.app'), .zip, .dmg & SHA-256 evidence in dist/:
./tools/package_macos_release.sh 0.2.0 2
```
