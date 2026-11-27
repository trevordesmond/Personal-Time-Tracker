---
document_type: adr
adr_id: ADR-001
title: "Adopt Markdown & Nomenclature v2 as Canonical Knowledge Format for Personal Time Tracker"
date: "2026-11-27"
status: Accepted
owner: "Product Owner"
linked_questions:
  - Q-DOM-001
  - Q-DOM-002
linked_requirements:
  - BRQ-PTT-CORE-BUS-001
---

# ADR-001: Adopt Markdown & Nomenclature v2 as Canonical Knowledge Format for Personal Time Tracker

## Metadata

- **ADR ID:** ADR-001
- **Title:** Adopt Markdown & Nomenclature v2 as Canonical Knowledge Format for Personal Time Tracker
- **Date:** 27 November 2026
- **Status:** Accepted
- **Owner:** Product Owner

## Context

The **Personal Time Tracker (`PTT`)** initiative targets a macOS desktop application for personal time awareness, goal-evidence tracking, unplanned work visibility, challenge/gap capture, and multi-horizon review reporting.

To maintain clear traceability from high-level business intent (`BRQ`) through stakeholder needs (`SRQ`), capabilities (`CAP`), system behavior (`SYR`), and quality constraints (`NFR`), the project adopts the **AI-PIPELINE Obsidian Knowledge Framework (OKF)** and **Requirements Nomenclature v2** conventions.

## Decision

1. **Canonical Knowledge Store:** Plain-text Markdown with structured YAML frontmatter under `okf-knowledge/` shall be the single canonical source of truth for requirements, architecture decisions, and governance ledgers.
2. **Nomenclature Standard:** All requirements shall follow `<PREFIX>-<PRODUCT>-<FEATURE>-<TYPE>-<NUMBER>` using product code `PTT` and controlled feature/type codes registered in [nomenclature-registry.yml](../governance/nomenclature-registry.yml).
3. **Fail-Closed Clarification Ledger:** Unresolved business, stakeholder, UX, and architectural questions shall be tracked as `open`, `provisional`, or `approved` in [clarification-ledger.md](../governance/clarification-ledger.md) rather than silently assumed by implementation agents.

## Consequences

- Every requirement remains human-readable in VS Code, Obsidian, and Git code reviews while remaining deterministically parseable by gate and traceability tooling.
- Open questions explicitly block premature downstream implementation handoff until signed off by the accountable owner.
