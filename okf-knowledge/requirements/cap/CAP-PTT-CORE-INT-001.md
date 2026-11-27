---
document_type: requirement
id: CAP-PTT-CORE-INT-001
layer: CAP
product: PTT
feature: CORE
type: INT
number: "001"
title: "Pluggable Local-Only LLM Coaching & Non-Destructive Summarization Adapter"
status: approved
priority: High
owner: "Architect"
upstream:
  - SRQ-PTT-CORE-SEC-001
  - SRQ-PTT-REPORT-USER-001
downstream:
  - SYR-PTT-CORE-INT-002
  - SYR-PTT-REPORT-UIUX-001
constrained_by:
  - NFR-PTT-CORE-PRIV-001
linked_adrs:
  - ADR-004
  - ADR-005
linked_questions:
  - Q-BUS-006
  - Q-ARC-003
  - Q-DOM-003
acceptance_criteria:
  - id: CAP-PTT-CORE-INT-001-AC01
    statement: "The system provides a pluggable local coaching interface supporting a default disabled/deterministic mode alongside local-only LLM adapters (loopback localhost endpoints on 127.0.0.1 / ::1 and macOS on-device foundation models)."
  - id: CAP-PTT-CORE-INT-001-AC02
    statement: "Non-loopback external network endpoints are rejected by validation, and prompt construction honors user 'Private / Exclude from Export' redaction boundaries when drafting external review narratives."
  - id: CAP-PTT-CORE-INT-001-AC03
    statement: "Generated coaching observations and narrative summaries are stored strictly as attributed, editable draft records and never overwrite canonical user-authored entries."
---

# CAP-PTT-CORE-INT-001: Pluggable Local-Only LLM Coaching & Non-Destructive Summarization Adapter

## Statement

`PTT` shall provide a pluggable, local-only AI coaching and summarization integration capability that defaults to deterministic offline operation, restricts optional model execution to loopback or on-device runtimes, honors privacy redaction rules, and stores outputs strictly as non-destructive drafts.

## Architectural Boundary

Governed by [[ADR-004-pluggable-local-llm-coaching-and-privacy-boundary|ADR-004]], ensuring every core feature of `PTT` remains 100% usable when local AI is disabled or unavailable.

## Traceability Links

- **Upstream Stakeholder Requirements:** [[SRQ-PTT-CORE-SEC-001]], [[SRQ-PTT-REPORT-USER-001]]
- **Governing ADRs:** [[ADR-004-pluggable-local-llm-coaching-and-privacy-boundary|ADR-004]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-003]], [[clarification-ledger#Q-BUS-006]], [[clarification-ledger#Q-ARC-003]]
