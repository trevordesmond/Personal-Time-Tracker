# Independent Black-Box SDET Contract Suite (`tests/sdet-contract/`)

## Purpose & Architectural Isolation

Governed by [ADR-005](../../okf-knowledge/adr/ADR-005-implementation-agnostic-sdet-contract-and-headless-cli.md) and [NFR-PTT-CORE-TEST-001](../../okf-knowledge/requirements/nfr/NFR-PTT-CORE-TEST-001.md), this suite verifies **Personal Time Tracker (`PTT`)** strictly through:
1. The headless `--vault <dir>` command-line boundary (`ptt-cli`) defined in [SYR-PTT-CORE-INT-001](../../okf-knowledge/requirements/syr/SYR-PTT-CORE-INT-001.md).
2. Direct SQLite (`ptt-vault.sqlite`) and file-system (`attachments/`, JSON/CSV/Markdown/HTML/PDF exports) inspection defined in [SYR-PTT-CORE-DATA-001](../../okf-knowledge/requirements/syr/SYR-PTT-CORE-DATA-001.md).
3. The compiled authoritative manifest [sdet-requirements-manifest.json](../../okf-knowledge/sdet-contract/sdet-requirements-manifest.json).

**Zero internal application code is imported.** Any technology stack (`apps/macos-swiftui/`, `apps/macos-electron/`, `apps/macos-tauri/`) can be verified identically by passing `--ptt-cli-bin <path>`.

---

## Commands

```bash
# 1. Audit 100% domain SYR acceptance-criteria coverage against sdet-requirements-manifest.json:
python3 tests/sdet-contract/run_sdet_contract.py --audit-coverage

# 2. Run full black-box SDET contract suite (RED until ptt-cli is built in Phase 6; GREEN once implemented):
python3 tests/sdet-contract/run_sdet_contract.py --ptt-cli-bin apps/macos-swiftui/.build/release/ptt-cli
```

---

## Canonical `ptt-cli` Wire Protocol Reference

Invocation form:
```bash
<ptt-cli-bin> --vault <vault_dir> [--now <ISO-8601-UTC>] <domain> <action> [--json '<payload>']
```

All responses write a single UTF-8 JSON object to `stdout`:
- Success (`exit 0`): `{"ok": true, "command": "<domain>.<action>", "data": { ... }}`
- Error (`exit != 0`): `{"ok": false, "command": "<domain>.<action>", "error": {"code": "PTT-ERR-*", "message": "..."}}`

| Domain & Action | Request `--json` Fields | Key `data` Response Fields |
|---|---|---|
| `vault init` | `{}` | `vault_path`, `db_path`, `attachments_dir`, `schema_version`, `categories`, `unplanned_subtypes` |
| `vault backup` | `{"output_dir": "..."}` | `backup_json_path`, `attachments_copied` |
| `vault restore` | `{"input_dir": "..."}` | `restored_counts`, `verified_attachments` |
| `vault export-csv` | `{"output_dir": "..."}` | `files` (`work_entries`, `goals`, `challenges`, `feedback_entries`) |
| `cycle upsert` | `{"id"?, "label", "start_year", "start_month", "is_active"?}` | `cycle` (`id`, `start_date`, `end_date`, `quarters`: `[Q1..Q4]`) |
| `cycle list` | `{}` | `cycles` |
| `category create` | `{"name", "sort_order"?}` | `category` (`id`, `name`, `is_default`, `is_archived`) |
| `category update` | `{"id", "name"?, "sort_order"?}` | `category` |
| `category archive` | `{"id"}` | `category` (`is_archived`: `true`) |
| `category list` | `{"include_archived"?: false}` | `categories` |
| `unplanned-subtype create` | `{"name"}` | `unplanned_subtype` |
| `unplanned-subtype list` | `{"include_archived"?: false}` | `unplanned_subtypes` |
| `goal create` | `{"cycle_id", "title", "description"?, "goal_kind", "health_status"?, "priority"?}` | `goal` |
| `goal revise` | `{"id", "title"?, "description"?, "health_status"?, "priority"?, "change_summary"}` | `goal`, `revision` (`revision_number`, `previous_snapshot`) |
| `goal add-milestone` | `{"goal_id", "title"}` | `milestone` |
| `goal toggle-milestone` | `{"milestone_id", "is_completed"}` | `milestone` |
| `goal list` | `{"cycle_id"?}` | `goals` (with `revisions`, `milestones`) |
| `goal import-preview` | `{"file_path", "cycle_id"?}` | `source_format`, `suggested_cycle` (nullable), `candidates` (`candidate_id`, `selected`, `pillar`, `title`, `description`, `goal_kind`, `priority`, `matched_existing_goal_id`, `duplicate_action`, `milestones`: `[{"quarter", "title", "target_date"}]`) |
| `goal import-apply` | `{"cycle_id"?, "create_suggested_cycle"?, "suggested_cycle"?, "candidates": [...]}` | `cycle`, `created_goals`, `revised_goals`, `skipped_count`, `milestones_added_count` |
| `work log` | `{"title", "capture_mode"?, "primary_category_id", "duration_minutes", "occurred_date", "goal_ids"?, "unplanned_subtype_id"?, "notes_md"?, "external_urls"?, "attachment_paths"?, "exclude_from_export"?}` | `work_entry` |
| `work batch-log` | `{"entries": [...]}` | `inserted_count` (used for 25k-entry benchmark setup) |
| `work update` | `{"id", ...fields}` | `work_entry` |
| `work list` | `{"start_date"?, "end_date"?}` | `work_entries` |
| `timer start` | `{"title", "primary_category_id", "goal_ids"?}` | `timer_state`, `auto_saved_entry` (nullable) |
| `timer status` | `{}` | `timer_state` (`state`, `title`, `started_at`, `detected_idle_seconds`) |
| `timer simulate-idle-wake` | `{"idle_seconds", "idle_threshold_seconds"?}` | `timer_state` |
| `timer resolve-idle` | `{"action": "KEEP_ALL" \| "TRIM_IDLE" \| "DISCARD"}` | `timer_state`, `saved_entry` (nullable) |
| `timer stop` | `{"notes_md"?}` | `timer_state`, `saved_entry` |
| `challenge log` | `{"title", "dimension", "occurred_date", "custom_tag"?, "notes_md"?, "blocked_minutes"?, "severity"?, "recurrence_key"?, "work_entry_id"?, "goal_ids"?, "attachment_paths"?, "exclude_from_export"?}` | `challenge` |
| `challenge promote-to-goal` | `{"challenge_id", "cycle_id"?, "target_goal_id"?, "title"?}` | `promoted_kind` (`"personal_growth_goal"` \| `"goal_milestone"`), `goal` or `milestone` |
| `challenge list` | `{"start_date"?, "end_date"?}` | `challenges`, `recurrence_groups` |
| `feedback log` | `{"source_name", "source_role", "received_date", "notes_md", "links"?, "external_urls"?, "attachment_paths"?, "exclude_from_export"?}` | `feedback_entry` |
| `feedback list` | `{"include_private"?: true}` | `feedback_entries` |
| `reflection save` | `{"cycle_id", "horizon", "period_start", "period_end", "prompts_and_responses"}` | `reflection_checkin` |
| `reflection get` | `{"cycle_id", "horizon", "period_start", "period_end"}` | `reflection_checkin` |
| `coach configure` | `{"mode": "disabled" \| "ollama_loopback" \| "apple_foundation_models", "endpoint"?, "model_name"?}` | `config` |
| `coach generate-draft` | `{"horizon", "period_start", "period_end", "audience_scope": "personal_coaching" \| "redacted_export"}` | `draft` (`id`, `provider_id`, `model_name`, `audience_scope`, `draft_markdown`, `badge`: `"LOCAL_AI_DRAFT_UNREVIEWED"`) |
| `coach list-drafts` | `{}` | `drafts` |
| `report summary` | `{"cycle_id", "horizon", "period_start"?, "period_end"?, "quarter"?, "view_mode"?: "full_vault" \| "redacted_export", "include_unlisted_reconciliation_line"?: true, "compare_period_start"?, "compare_period_end"?}` | `summary` (`total_logged_minutes`, `category_totals`, `goal_aligned_minutes`, `unplanned_minutes`, `unplanned_breakdown`, `goal_rollups`, `visible_entries`, `unlisted_reconciliation`, `challenges`, `recurrence_groups`, `feedback_entries`, `reflection_checkin`, `comparison_deltas`) |
| `report export` | `{"cycle_id", "horizon", "period_start"?, "period_end"?, "quarter"?, "view_mode": "full_vault" \| "redacted_export", "include_unlisted_reconciliation_line"?: true, "format": "markdown" \| "html" \| "pdf" \| "json", "output_path"}` | `output_path`, `byte_size`, `included_entry_count`, `redacted_entry_count` |
