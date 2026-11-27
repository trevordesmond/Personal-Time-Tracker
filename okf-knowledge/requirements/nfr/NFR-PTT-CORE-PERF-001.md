---
document_type: requirement
id: NFR-PTT-CORE-PERF-001
layer: NFR
product: PTT
feature: CORE
type: PERF
number: "001"
title: "Quick-Capture Responsiveness, Single-Entry Write Latency & Multi-Year Rollup Budget"
status: approved
priority: High
owner: "Architect"
upstream: []
downstream: []
constrains:
  - CAP-PTT-CORE-UIUX-001
  - CAP-PTT-TIMELOG-SVC-001
  - CAP-PTT-REPORT-DATA-001
  - SYR-PTT-CORE-DATA-001
  - SYR-PTT-TIMELOG-FUNC-001
  - SYR-PTT-REPORT-FUNC-001
linked_adrs:
  - ADR-002
  - ADR-003
  - ADR-005
linked_questions:
  - Q-DOM-005
  - Q-BUS-004
  - Q-SRQ-001
  - Q-ARC-002
parameters:
  quick_capture_open_p95_ms: 150
  work_entry_write_p95_ms: 50
  year_end_rollup_25k_entries_p95_ms: 500
  synthetic_benchmark_entries: 25000
  synthetic_benchmark_years: 5
acceptance_criteria:
  - id: NFR-PTT-CORE-PERF-001-AC01
    statement: "Invoking the menu-bar / global-hotkey quick-capture surface renders an interactive focused input field within 150ms (p95) on Apple Silicon macOS."
  - id: NFR-PTT-CORE-PERF-001-AC02
    statement: "Committing a single work entry (excluding multi-megabyte external file copies) completes within 50ms (p95)."
  - id: NFR-PTT-CORE-PERF-001-AC03
    statement: "Generating a full fiscal year-end alignment summary (including category totals, multi-goal rollups, unplanned breakdown, challenges, feedback, and historical cycle deltas) against a 5-year / 25,000-entry benchmark vault completes within 500ms (p95) excluding optional LLM inference."
---

# NFR-PTT-CORE-PERF-001: Quick-Capture Responsiveness, Single-Entry Write Latency & Multi-Year Rollup Budget

## Statement

`PTT` shall open its quick-capture input surface within `150ms` (p95), commit individual work entries within `50ms` (p95), and compute deterministic year-end multi-year aggregations across a `25,000`-entry / `5`-year vault within `500ms` (p95).

## Traceability Links

- **Constrains:** [[CAP-PTT-CORE-UIUX-001]], [[CAP-PTT-TIMELOG-SVC-001]], [[CAP-PTT-REPORT-DATA-001]], [[SYR-PTT-CORE-DATA-001]], [[SYR-PTT-TIMELOG-FUNC-001]], [[SYR-PTT-REPORT-FUNC-001]]
- **Governing ADRs:** [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]], [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-005]], [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-SRQ-001]], [[clarification-ledger#Q-ARC-002]]
