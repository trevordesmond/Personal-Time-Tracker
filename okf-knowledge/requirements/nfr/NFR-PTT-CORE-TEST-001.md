---
document_type: requirement
id: NFR-PTT-CORE-TEST-001
layer: NFR
product: PTT
feature: CORE
type: TEST
number: "001"
title: "100% Manifest-Driven SDET Contract Traceability & Cross-Stack Behavioral Determinism"
status: approved
priority: Critical
owner: "Architect"
upstream: []
downstream: []
constrains:
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-TIMELOG-SVC-001
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CHAL-SVC-001
  - CAP-PTT-FDBK-SVC-001
  - CAP-PTT-REPORT-DATA-001
  - SYR-PTT-CORE-INT-001
  - SYR-PTT-GOALS-FUNC-001
  - SYR-PTT-GOALS-INT-001
  - SYR-PTT-CHAL-FUNC-001
  - SYR-PTT-FDBK-FUNC-001
linked_adrs:
  - ADR-002
  - ADR-005
linked_questions:
  - Q-ARC-004
parameters:
  required_domain_syr_ac_coverage_pct: 100
  clock_injection_supported: true
acceptance_criteria:
  - id: NFR-PTT-CORE-TEST-001-AC01
    statement: "100% of domain/data/interface SYR acceptance criteria in sdet-requirements-manifest.json map to automated black-box test assertions in tests/sdet-contract/ executable against any stack's ptt-cli binary via --ptt-cli-bin <path>."
  - id: NFR-PTT-CORE-TEST-001-AC02
    statement: "ptt-cli supports deterministic timestamp/clock injection (via explicit payload timestamps or --now <ISO-8601-UTC>) so timer state transitions, sleep/idle recovery, and multi-year fiscal rollups execute reproducibly in sub-second automated test runs with zero wall-clock sleeps."
---

# NFR-PTT-CORE-TEST-001: 100% Manifest-Driven SDET Contract Traceability & Cross-Stack Behavioral Determinism

## Statement

`PTT` shall support deterministic clock injection on `ptt-cli` and maintain `100%` black-box acceptance-criteria test traceability against `sdet-requirements-manifest.json` so any target stack implementation can be verified identically in `tests/sdet-contract/` without wall-clock sleeps or internal code coupling.

## Traceability Links

- **Constrains:** [[CAP-PTT-CORE-DATA-001]], [[CAP-PTT-TIMELOG-SVC-001]], [[CAP-PTT-GOALS-SVC-001]], [[CAP-PTT-CHAL-SVC-001]], [[CAP-PTT-FDBK-SVC-001]], [[CAP-PTT-REPORT-DATA-001]], [[SYR-PTT-CORE-INT-001]], [[SYR-PTT-GOALS-FUNC-001]], [[SYR-PTT-CHAL-FUNC-001]], [[SYR-PTT-FDBK-FUNC-001]]
- **Governing ADRs:** [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-ARC-004]]
