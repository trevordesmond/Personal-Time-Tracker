---
document_type: adr
adr_id: ADR-003
title: "Embedded SQLite Vault in WAL Mode with Managed Attachments & Portable Export Schemas"
date: "2026-11-27"
status: Accepted
owner: "Architect"
linked_questions:
  - Q-ARC-002
  - Q-ARC-004
  - Q-SRQ-004
  - Q-SRQ-007
linked_requirements:
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-TIMELOG-SVC-001
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CHAL-SVC-001
  - CAP-PTT-FDBK-SVC-001
  - CAP-PTT-REPORT-DATA-001
---

# ADR-003: Embedded SQLite Vault in WAL Mode with Managed Attachments & Portable Export Schemas

## Metadata

- **ADR ID:** ADR-003
- **Title:** Embedded SQLite Vault in WAL Mode with Managed Attachments & Portable Export Schemas
- **Date:** 27 November 2026
- **Status:** Accepted
- **Owner:** Architect

## Context

`PTT` must enforce strict relational invariants across multi-year horizons:
- Every `WorkEntry` attributes time to **exactly one primary `Category`** while linking via many-to-many evidence associations to **zero, one, or multiple `Goal` records** (`Q-BUS-001`).
- Goals evolve mid-cycle with auditable `GoalRevision` history (`Q-DOM-004`) inside configurable fiscal/performance cycles (`Q-BUS-004`).
- `Challenge` and `FeedbackEntry` records link across goals and work entries and carry `Private / Exclude from Export` redaction flags (`Q-BUS-005`).
- Local file/screenshot evidence must survive `~/Downloads` cleanup and machine migrations (`Q-SRQ-007`).
- Because multiple tech stacks may implement `PTT` (`Q-ARC-004`), the local vault and backup format must be open, deterministic, and stack-portable.

## Decision

1. **Vault Directory Layout:** A `PTT` local vault is a self-contained directory (defaulting to the user's macOS Application Support directory, or user-chosen local folder) containing:
   - `ptt-vault.sqlite` — Canonical embedded SQLite 3 database running in `WAL` (Write-Ahead Logging) mode with `PRAGMA foreign_keys = ON`.
   - `attachments/` — App-managed directory storing copied local file and screenshot evidence named by deterministic SHA-256 / UUID metadata records so external file moves or deletions never break historical evidence (`Q-SRQ-007`).
2. **Schema-Versioned Portable Backups & Exports:** Every implementation shall support deterministic export/import of a schema-versioned `ptt-vault-backup-v1.json` (+ `attachments/` bundle), tabular `.csv` exports, and curated `.md` / `.html` / `.pdf` review reports.
3. **Cross-Stack Vault Compatibility:** SQLite table semantics and the `ptt-vault-backup-v1.json` interchange schema are specified at the `SYR-PTT-CORE-DATA-*` layer so vaults created in `apps/macos-swiftui/` can be imported or verified directly by alternative stack implementations.

## Consequences

- **Positive:** Fast sub-millisecond SQLite aggregations across multi-year fiscal windows, zero double-counting via relational constraints, and self-contained attachment backups.
- **Negative:** Requires explicit schema migration versioning (`schema_migrations` table) as future features evolve.
