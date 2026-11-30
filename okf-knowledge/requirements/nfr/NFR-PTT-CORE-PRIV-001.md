---
document_type: requirement
id: NFR-PTT-CORE-PRIV-001
layer: NFR
product: PTT
feature: CORE
type: PRIV
number: "001"
title: "Zero External Network Egress, Loopback-Only AI Boundary & Zero-Leak Export Redaction"
status: approved
priority: Critical
owner: "Architect"
upstream: []
downstream: []
constrains:
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-CORE-INT-001
  - CAP-PTT-REPORT-DATA-001
  - SYR-PTT-CORE-INT-002
  - SYR-PTT-GOALS-INT-001
  - SYR-PTT-REPORT-FUNC-001
  - SYR-PTT-REPORT-UIUX-001
linked_adrs:
  - ADR-003
  - ADR-004
  - ADR-005
linked_questions:
  - Q-DOM-003
  - Q-BUS-005
  - Q-BUS-006
  - Q-ARC-003
parameters:
  external_telemetry_connections_allowed: 0
  allowed_ai_network_cidrs:
    - "127.0.0.0/8"
    - "::1/128"
  redacted_substring_leak_tolerance: 0
acceptance_criteria:
  - id: NFR-PTT-CORE-PRIV-001-AC01
    statement: "Under normal operation, backup/restore, and periodic summary generation, the application initiates 0 outbound non-loopback network connections (0 analytics, telemetry, crash-reporting, or cloud-sync endpoints)."
  - id: NFR-PTT-CORE-PRIV-001-AC02
    statement: "When optional local HTTP LLM coaching is enabled, outbound sockets are restricted strictly to 127.0.0.0/8 or ::1/128; any configured external IP or non-loopback DNS hostname is rejected prior to connection establishment."
  - id: NFR-PTT-CORE-PRIV-001-AC03
    statement: "Exported Markdown, HTML, PDF, and redacted JSON outputs contain 0 occurrences of title, notes_md, external_urls, source_name, or attachment filenames belonging to records marked exclude_from_export=1."
---

# NFR-PTT-CORE-PRIV-001: Zero External Network Egress, Loopback-Only AI Boundary & Zero-Leak Export Redaction

## Statement

`PTT` shall initiate zero non-loopback outbound network connections across all workflows, restrict optional local HTTP AI adapters strictly to `127.0.0.0/8` and `::1/128`, and guarantee zero byte/substring leakage of `exclude_from_export=1` narrative fields in redacted exports.

## Traceability Links

- **Constrains:** [[CAP-PTT-CORE-DATA-001]], [[CAP-PTT-CORE-INT-001]], [[CAP-PTT-REPORT-DATA-001]], [[SYR-PTT-CORE-INT-002]], [[SYR-PTT-REPORT-FUNC-001]], [[SYR-PTT-REPORT-UIUX-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-004-pluggable-local-llm-coaching-and-privacy-boundary|ADR-004]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-003]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-BUS-006]], [[clarification-ledger#Q-ARC-003]]
