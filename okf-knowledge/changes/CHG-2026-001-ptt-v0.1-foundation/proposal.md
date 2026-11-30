---
document_type: change_proposal
change_id: CHG-2026-001
title: "Personal Time Tracker v0.1 Foundation — Multi-Stack SDET Contract & Native Swift/SwiftUI Target #1"
status: Released_v0.1.0
baseline_tag: "demo/stage-05-syr-nfr-contract-ready"
release_tag: "v0.1.0"
release_id: "REL-PTT-v0.1.0"
drift_report_id: "DRIFT-2026-001"
owner: "Architect"
target_stack_root: "apps/macos-swiftui"
linked_requirements:
  - CAP-PTT-CORE-UIUX-001
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-CORE-INT-001
  - CAP-PTT-TIMELOG-SVC-001
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CHAL-SVC-001
  - CAP-PTT-FDBK-SVC-001
  - CAP-PTT-REPORT-DATA-001
  - SYR-PTT-CORE-DATA-001
  - SYR-PTT-CORE-INT-001
  - SYR-PTT-CORE-INT-002
  - SYR-PTT-CORE-UIUX-001
  - SYR-PTT-TIMELOG-FUNC-001
  - SYR-PTT-TIMELOG-STATE-001
  - SYR-PTT-GOALS-FUNC-001
  - SYR-PTT-CHAL-FUNC-001
  - SYR-PTT-FDBK-FUNC-001
  - SYR-PTT-REPORT-FUNC-001
  - SYR-PTT-REPORT-UIUX-001
  - NFR-PTT-CORE-PRIV-001
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-PERF-001
  - NFR-PTT-CORE-USE-001
  - NFR-PTT-CORE-ACC-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-001
  - ADR-002
  - ADR-003
  - ADR-004
  - ADR-005
linked_tasks:
  - TASK-0001
  - TASK-0002
  - TASK-0003
  - TASK-0004
  - TASK-0005
  - TASK-0006
---

# CHG-2026-001: Personal Time Tracker v0.1 Foundation

## 1. Intent & Baseline

Implements the approved `demo/stage-05-syr-nfr-contract-ready` specification baseline for **Personal Time Tracker (`PTT`)**:
1. **Independent Black-Box SDET Contract Harness (`tests/sdet-contract/`):** Authored test-first (`RED`) in Phase 5 directly from `okf-knowledge/sdet-contract/sdet-requirements-manifest.json`, decoupled from any stack source code (`ADR-005`).
2. **Primary Target Stack #1 (`apps/macos-swiftui/`):** Native Swift & SwiftUI implementation (`ADR-002`) decomposed into six bounded agent task packets (`TASK-0001`–`TASK-0006`).

## 2. Dependency-Aware Task Topology

```mermaid
flowchart LR
    T1["TASK-0001\nSQLite WAL Vault, Attachments\n& Backup/CSV Interchange"]
    T2["TASK-0002\nFiscal Cycles, Goals\n& Revision History"]
    T3["TASK-0003\nWork Ledger & Idle-Safe\nLive Focus Timer"]
    T4["TASK-0004\nChallenges, Knowledge Gaps\n& Manual Feedback"]
    T5["TASK-0005\nAggregation, Redaction, Local AI\n& Headless ptt-cli (SDET GREEN)"]
    T6["TASK-0006\nmacOS Menu Bar & Desktop\nWorkspace UI (SwiftUI)"]

    T1 --> T2
    T1 --> T3
    T1 --> T4
    T2 --> T5
    T3 --> T5
    T4 --> T5
    T5 --> T6
```

- **Parallel Execution Guarantee:** `TASK-0002`, `TASK-0003`, and `TASK-0004` declare strictly disjoint `writable_paths` and share `TASK-0001` as their sole prerequisite, enabling safe concurrent agent execution.
- **Control-Plane Protection:** Every `TASK-####` explicitly prohibits writes to `okf-knowledge/**`, `tests/sdet-contract/**`, and `tools/**`.
