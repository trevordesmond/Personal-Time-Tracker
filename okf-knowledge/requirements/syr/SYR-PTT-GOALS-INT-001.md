---
document_type: requirement
id: SYR-PTT-GOALS-INT-001
layer: SYR
product: PTT
feature: GOALS
type: INT
number: "001"
title: "Multi-Format Goal Document Parsing (.xlsx, .md, .csv, .json), Fiscal Period Detection, Milestone Mapping & Duplicate Revision Merge"
status: approved
priority: High
owner: "Architect"
upstream:
  - CAP-PTT-GOALS-SVC-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-PRIV-001
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-003
  - ADR-005
linked_questions:
  - Q-BUS-008
  - Q-SRQ-008
  - Q-ARC-005
parameters:
  supported_import_formats:
    - "xlsx"
    - "md"
    - "csv"
    - "json"
  duplicate_actions:
    - "create_new"
    - "skip"
    - "revise_existing"
  milestone_quarter_prefix_template: "[Q{quarter}] {text}"
acceptance_criteria:
  - id: SYR-PTT-GOALS-INT-001-AC01
    statement: "Invoking goal import-preview on an OOXML .xlsx spreadsheet (including multi-row merged headers and section/pillar divider rows) or tabular .csv/.json file parses goal rows offline without mutating the database, preserving pillar/category context, FROM/TO baselines, and measurement KPIs in structured Markdown descriptions while skipping non-goal divider rows."
  - id: SYR-PTT-GOALS-INT-001-AC02
    statement: "Invoking goal import-preview on a structured SMART .md document extracts Goal sections (Specific, Measurable, Achievable, Relevant, Time-bound, Evidence Type), parses Quarterly Milestones (Q1..Q4) into staged milestone items prefixed [Q1]..[Q4], and detects fiscal period headers (such as 'FY27 (September 2026 - August 2027)' or FY labels) into a suggested_cycle descriptor (label, start_year, start_month)."
  - id: SYR-PTT-GOALS-INT-001-AC03
    statement: "When a target cycle_id (or suggested_cycle window) is supplied, staged quarterly milestones receive deterministic target_date values equal to the corresponding fiscal quarter end_date (Q1..Q4), and candidate rows matching an existing goal title in that cycle report matched_existing_goal_id."
  - id: SYR-PTT-GOALS-INT-001-AC04
    statement: "Invoking goal import-apply commits only selected candidates transactionally (optionally upserting suggested_cycle first), applies inline customizations (title, goal_kind, priority, description, milestones), and honors per-candidate duplicate_action: 'skip' leaves existing goals untouched, 'create_new' inserts an independent goal, and 'revise_existing' appends an immutable goal_revisions snapshot while preserving existing goal_evidence_links and adding only non-duplicate milestones."
---

# SYR-PTT-GOALS-INT-001: Multi-Format Goal Document Parsing (`.xlsx`, `.md`, `.csv`, `.json`), Fiscal Period Detection, Milestone Mapping & Duplicate Revision Merge

## Statement

The goal import subsystem shall parse local `.xlsx` OOXML workbooks, structured SMART `.md` documents, `.csv` sheets, and `.json` goal arrays offline with zero network egress—returning staged, customizable goal candidates with fiscal cycle suggestions, `[Q1]`–`[Q4]` milestone deliverables, and transactional `create_new` / `skip` / `revise_existing` commit semantics.

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-GOALS-SVC-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-PRIV-001]], [[NFR-PTT-CORE-REL-001]], [[NFR-PTT-CORE-TEST-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-BUS-008]], [[clarification-ledger#Q-SRQ-008]], [[clarification-ledger#Q-ARC-005]]
