---
document_type: requirement
id: CAP-PTT-CORE-DATA-001
layer: CAP
product: PTT
feature: CORE
type: DATA
number: "001"
title: "Local Relational Vault, Managed Attachment Store & Portable Multi-Year Backup Engine"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - SRQ-PTT-CORE-DATA-001
  - SRQ-PTT-CORE-SEC-001
downstream:
  - SYR-PTT-CORE-DATA-001
  - SYR-PTT-CORE-INT-001
constrained_by:
  - NFR-PTT-CORE-PRIV-001
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-SRQ-004
  - Q-SRQ-007
  - Q-ARC-002
  - Q-ARC-004
acceptance_criteria:
  - id: CAP-PTT-CORE-DATA-001-AC01
    statement: "The system persists all goals, revisions, categories, work entries, evidence links, challenges, feedback, reflections, and AI drafts in a local relational vault enforcing foreign-key integrity and versioned schema migrations."
  - id: CAP-PTT-CORE-DATA-001-AC02
    statement: "Attached local files and screenshots are copied into an app-managed vault attachments directory with integrity metadata so archives never break if external source files move or are deleted."
  - id: CAP-PTT-CORE-DATA-001-AC03
    statement: "The system exports and restores complete multi-year vaults via schema-versioned JSON (bundled with managed attachments) and tabular CSV exports, with zero background network synchronization."
---

# CAP-PTT-CORE-DATA-001: Local Relational Vault, Managed Attachment Store & Portable Multi-Year Backup Engine

## Statement

`PTT` shall provide a self-contained local relational vault with an app-managed attachment store and schema-versioned JSON/CSV backup and restore capabilities.

## Architectural Boundary

Per [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]] and [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]], the vault directory layout and interchange schemas serve as a portable contract across macOS machines and across alternative technology-stack implementations.

## Traceability Links

- **Upstream Stakeholder Requirements:** [[SRQ-PTT-CORE-DATA-001]], [[SRQ-PTT-CORE-SEC-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-004]], [[clarification-ledger#Q-SRQ-007]], [[clarification-ledger#Q-ARC-002]], [[clarification-ledger#Q-ARC-004]]
