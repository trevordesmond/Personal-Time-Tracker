---
document_type: requirement
id: SYR-PTT-CORE-DATA-001
layer: SYR
product: PTT
feature: CORE
type: DATA
number: "001"
title: "Canonical SQLite Vault Schema, Seed Taxonomy & Portable JSON/CSV Interchange Contract"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - CAP-PTT-CORE-DATA-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-PERF-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-SRQ-004
  - Q-SRQ-007
  - Q-ARC-002
  - Q-ARC-004
parameters:
  vault_db_filename: "ptt-vault.sqlite"
  attachments_dirname: "attachments"
  backup_schema_version: "ptt-vault-backup-v1"
  sqlite_journal_mode: "WAL"
  sqlite_foreign_keys: true
  default_primary_categories:
    - "Meetings"
    - "Project-Specific"
    - "Technical"
    - "Social/Community"
  default_unplanned_subtypes:
    - "Operational/KTLO"
    - "Mentoring/Citizenship"
    - "Ad-Hoc Interruption"
    - "Administrative Overhead"
acceptance_criteria:
  - id: SYR-PTT-CORE-DATA-001-AC01
    statement: "Initializing a vault directory creates ptt-vault.sqlite with PRAGMA journal_mode=WAL and PRAGMA foreign_keys=ON, creates the attachments/ subdirectory, records migration version in schema_migrations, and seeds the 4 default primary categories and 4 default unplanned-work sub-types."
  - id: SYR-PTT-CORE-DATA-001-AC02
    statement: "The relational schema persists performance_cycles, goals, goal_revisions, goal_milestones, categories, unplanned_subtypes, work_entries, goal_evidence_links, active_timer_state, challenges, challenge_links, feedback_entries, feedback_links, attachments, reflection_checkins, and ai_draft_suggestions with strict foreign-key constraints."
  - id: SYR-PTT-CORE-DATA-001-AC03
    statement: "Ingesting a local file or screenshot attachment copies the binary into <vault>/attachments/<sha256_prefix16>-<sanitized_filename>, records byte size, MIME type, SHA-256 digest, and relative path in attachments, and verifies digest integrity on backup restore."
  - id: SYR-PTT-CORE-DATA-001-AC04
    statement: "Exporting and restoring a full vault via ptt-vault-backup-v1.json (+ attachments/) round-trips 100% of canonical entities, IDs, timestamps (ISO-8601 UTC), and referential links across machines and across alternative stack implementations; tabular CSV export emits UTF-8 RFC-4180 files for work_entries, goals, challenges, and feedback_entries."
---

# SYR-PTT-CORE-DATA-001: Canonical SQLite Vault Schema, Seed Taxonomy & Portable JSON/CSV Interchange Contract

## Statement

When initializing, mutating, backing up, or restoring a user vault, `PTT` shall enforce a deterministic SQLite 3 schema (`ptt-vault.sqlite` in `WAL` mode with `PRAGMA foreign_keys = ON`), maintain copied evidence binaries inside `<vault>/attachments/`, seed the approved default primary categories and unplanned sub-types, and support lossless `ptt-vault-backup-v1.json` and RFC-4180 CSV interchange.

## Canonical Table Contract

| Table | Primary Key & Core Columns | Key Relational Invariant |
|---|---|---|
| `schema_migrations` | `version INTEGER PRIMARY KEY`, `applied_at TEXT NOT NULL` | Monotonic forward migration tracking |
| `performance_cycles` | `id TEXT PK`, `label TEXT`, `start_month INTEGER CHECK(start_month BETWEEN 1 AND 12)`, `start_date TEXT`, `end_date TEXT`, `is_active INTEGER` | Defines fiscal/review cycle boundaries |
| `categories` | `id TEXT PK`, `name TEXT UNIQUE`, `slug TEXT UNIQUE`, `is_default INTEGER`, `is_archived INTEGER`, `sort_order INTEGER` | Seeded with `Meetings`, `Project-Specific`, `Technical`, `Social/Community` |
| `unplanned_subtypes` | `id TEXT PK`, `name TEXT UNIQUE`, `slug TEXT UNIQUE`, `is_default INTEGER`, `is_archived INTEGER` | Seeded with `Operational/KTLO`, `Mentoring/Citizenship`, `Ad-Hoc Interruption`, `Administrative Overhead` |
| `goals` | `id TEXT PK`, `cycle_id TEXT FK`, `title TEXT`, `description TEXT`, `goal_kind TEXT CHECK(goal_kind IN ('assigned','personal_growth'))`, `health_status TEXT CHECK(health_status IN ('on_track','at_risk','blocked','completed','retired'))`, `priority INTEGER`, `origin_challenge_id TEXT NULL FK`, `created_at TEXT`, `updated_at TEXT` | Current goal state within a performance cycle |
| `goal_revisions` | `id TEXT PK`, `goal_id TEXT FK`, `revision_number INTEGER`, `previous_snapshot_json TEXT`, `change_Summary TEXT`, `changed_at TEXT` | Immutable audit trail on every mid-cycle goal edit |
| `goal_milestones` | `id TEXT PK`, `goal_id TEXT FK`, `title TEXT`, `is_completed INTEGER`, `completed_at TEXT NULL` | Optional sub-goal progress checkpoints |
| `work_entries` | `id TEXT PK`, `title TEXT`, `notes_md TEXT`, `capture_mode TEXT CHECK(capture_mode IN ('quick_log','detailed_entry','live_timer'))`, `primary_category_id TEXT NOT NULL FK`, `unplanned_subtype_id TEXT NULL FK`, `duration_minutes INTEGER CHECK(duration_minutes > 0)`, `occurred_date TEXT`, `started_at TEXT NULL`, `ended_at TEXT NULL`, `external_urls_json TEXT`, `exclude_from_export INTEGER NOT NULL DEFAULT 0`, `created_at TEXT`, `updated_at TEXT` | Exactly one `primary_category_id` per entry |
| `goal_evidence_links` | `(work_entry_id TEXT FK, goal_id TEXT FK) PRIMARY KEY` | Many-to-many goal attribution without duplicating `duration_minutes` |
| `active_timer_state` | `singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1)`, `title TEXT`, `primary_category_id TEXT FK`, `goal_ids_json TEXT`, `state TEXT`, `started_at TEXT`, `accumulated_active_seconds INTEGER`, `idle_started_at TEXT NULL`, `detected_idle_seconds INTEGER DEFAULT 0` | Enforces at most one active timer |
| `challenges` | `id TEXT PK`, `title TEXT`, `dimension TEXT CHECK(dimension IN ('technical','educational','communication','custom'))`, `custom_tag TEXT NULL`, `notes_md TEXT`, `blocked_minutes INTEGER NULL CHECK(blocked_minutes IS NULL OR blocked_minutes >= 0)`, `severity TEXT NULL CHECK(severity IN ('low','medium','high','critical'))`, `recurrence_key TEXT NULL`, `occurred_date TEXT`, `work_entry_id TEXT NULL FK`, `exclude_from_export INTEGER NOT NULL DEFAULT 0`, `created_at TEXT` | Qualitative by default; optional quantified impact |
| `challenge_links` | `(challenge_id TEXT FK, goal_id TEXT FK) PRIMARY KEY` | Links headwinds to impacted goals |
| `feedback_entries` | `id TEXT PK`, `source_name TEXT`, `source_role TEXT CHECK(source_role IN ('peer','manager','stakeholder','self_other'))`, `received_date TEXT`, `notes_md TEXT`, `external_urls_json TEXT`, `exclude_from_export INTEGER NOT NULL DEFAULT 0`, `created_at TEXT` | Standalone manual feedback record |
| `feedback_links` | `id TEXT PK`, `feedback_id TEXT FK`, `target_type TEXT CHECK(target_type IN ('goal','work_entry','challenge'))`, `target_id TEXT` | Associates feedback with goals, work, or growth gaps |
| `attachments` | `id TEXT PK`, `owner_type TEXT CHECK(owner_type IN ('work_entry','feedback','challenge'))`, `owner_id TEXT`, `original_filename TEXT`, `vault_rel_path TEXT`, `mime_type TEXT`, `byte_size INTEGER`, `sha256_hex TEXT`, `created_at TEXT` | Managed vault copies |
| `reflection_checkins` | `id TEXT PK`, `cycle_id TEXT FK`, `horizon TEXT CHECK(horizon IN ('weekly','monthly','quarterly','year_end'))`, `period_start TEXT`, `period_end TEXT`, `prompts_and_responses_json TEXT`, `updated_at TEXT` | Deterministic periodic self-reflection records |
| `ai_draft_suggestions` | `id TEXT PK`, `horizon TEXT`, `period_start TEXT`, `period_end TEXT`, `audience_scope TEXT CHECK(audience_scope IN ('personal_coaching','redacted_export'))`, `provider_id TEXT`, `model_name TEXT`, `draft_markdown TEXT`, `created_at TEXT` | Non-destructive AI drafts isolated from user tables |

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-CORE-DATA-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-REL-001]], [[NFR-PTT-CORE-PERF-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-SRQ-004]], [[clarification-ledger#Q-SRQ-007]], [[clarification-ledger#Q-ARC-002]], [[clarification-ledger#Q-ARC-004]]
