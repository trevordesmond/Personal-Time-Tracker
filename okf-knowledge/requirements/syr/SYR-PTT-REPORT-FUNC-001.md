---
document_type: requirement
id: SYR-PTT-REPORT-FUNC-001
layer: SYR
product: PTT
feature: REPORT
type: FUNC
number: "001"
title: "Multi-Horizon Aggregation Invariants, Redaction Reconciliation Math & Export Rendering"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - CAP-PTT-REPORT-DATA-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-PRIV-001
  - NFR-PTT-CORE-PERF-001
linked_adrs:
  - ADR-003
  - ADR-004
  - ADR-005
linked_questions:
  - Q-DOM-001
  - Q-BUS-001
  - Q-BUS-002
  - Q-BUS-003
  - Q-BUS-004
  - Q-BUS-005
  - Q-SRQ-004
  - Q-UIUX-002
parameters:
  supported_horizons:
    - "weekly"
    - "monthly"
    - "quarterly"
    - "year_end"
  export_formats:
    - "markdown"
    - "html"
    - "pdf"
    - "json"
  redacted_reconciliation_label_template: "Private / Unlisted Work ({hours}h)"
acceptance_criteria:
  - id: SYR-PTT-REPORT-FUNC-001-AC01
    statement: "For any weekly, monthly, fiscal-quarterly, or fiscal-year-end window, sum(category_minutes) across primary categories equals total_logged_minutes (100% invariant), and goal_aligned_minutes + unplanned_minutes equals total_logged_minutes without double-counting multi-goal work entries."
  - id: SYR-PTT-REPORT-FUNC-001-AC02
    statement: "Per-goal alignment rollups report linked_entry_count, supporting_evidence_minutes (attributing each linked entry's duration to that goal's individual evidence view while marking shared multi-goal entries clearly so cross-goal sums are never mistaken for additive total hours), goal health status, milestone completion ratio, revision history, linked feedback, and linked challenges."
  - id: SYR-PTT-REPORT-FUNC-001-AC03
    statement: "Generating a report in view_mode='redacted_export' omits titles, notes, URLs, and attachments of all work_entries, challenges, and feedback_entries with exclude_from_export=1, preserves exact total_logged_minutes and per-primary-category minute totals, and—when include_unlisted_reconciliation_line=true (default true)—emits an anonymized reconciliation line 'Private / Unlisted Work ({hours}h)' equal to sum(duration_minutes where exclude_from_export=1)."
  - id: SYR-PTT-REPORT-FUNC-001-AC04
    statement: "Historical cycle comparison computes percentage-point and minute deltas for primary categories, unplanned work share, and total blocked_minutes against a selected prior period or prior performance cycle; curated exports render deterministically to Markdown, standalone HTML, and PDF."
---

# SYR-PTT-REPORT-FUNC-001: Multi-Horizon Aggregation Invariants, Redaction Reconciliation Math & Export Rendering

## Statement

The reporting and export engine shall compute mathematically consistent `weekly`, `monthly`, `quarterly`, and `year_end` summaries across configured fiscal cycles—preserving the 100% primary-category and goal-vs-unplanned accounting invariants, supporting historical cycle-over-cycle delta comparisons, enforcing zero-leak redaction with optional `Private / Unlisted Work ({hours}h)` reconciliation, and rendering clean `Markdown`, `HTML`, `PDF`, and `JSON` outputs.

## Mathematical Reconciliation Invariants

For any date window $[T_{\text{start}}, T_{\text{end}}]$ with work entries $W$:
1. **Total Effort:** $M_{\text{total}} = \sum_{w \in W} w.\text{duration\_minutes}$
2. **Primary Category Partition:** $\sum_{c \in C} \left(\sum_{w \in W,\, w.\text{cat}=c} w.\text{duration\_minutes}\right) = M_{\text{total}}$
3. **Goal vs. Unplanned Partition:** Let $W_{\text{goal}} = \{w \in W \mid |\text{goals}(w)| \ge 1\}$ and $W_{\text{unplanned}} = \{w \in W \mid |\text{goals}(w)| = 0\}$. Then $\sum_{w \in W_{\text{goal}}} w.\text{duration\_minutes} + \sum_{w \in W_{\text{unplanned}}} w.\text{duration\_minutes} = M_{\text{total}}$.
4. **Redacted Export Reconciliation:** Let $W_{\text{priv}} = \{w \in W \mid w.\text{exclude\_from\_export} = 1\}$ and $W_{\text{pub}} = W \setminus W_{\text{priv}}$. Visible line items render only $W_{\text{pub}}$, category summary tables retain full $M_{\text{total}}$, and when `include_unlisted_reconciliation_line = true` & $M_{\text{priv}} > 0$, a single anonymized line `Private / Unlisted Work ({hours}h)` accounts for $M_{\text{priv}} = M_{\text{total}} - M_{\text{pub}}$.

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-REPORT-DATA-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-PRIV-001]], [[NFR-PTT-CORE-PERF-001]]
- **Governing ADRs:** [[ADR-003-local-sqlite-vault-and-managed-attachments|ADR-003]], [[ADR-004-pluggable-local-llm-coaching-and-privacy-boundary|ADR-004]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-001]], [[clarification-ledger#Q-BUS-001]], [[clarification-ledger#Q-BUS-002]], [[clarification-ledger#Q-BUS-003]], [[clarification-ledger#Q-BUS-004]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-SRQ-004]], [[clarification-ledger#Q-UIUX-002]]
