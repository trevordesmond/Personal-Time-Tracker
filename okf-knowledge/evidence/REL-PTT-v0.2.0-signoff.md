---
document_type: release_signoff
release_id: REL-PTT-v0.2.0
product: PTT
version: "0.2.0"
release_tag: "v0.2.0"
demo_checkpoint_tag: "demo/stage-10-goal-import-v0.2.0"
change_id: CHG-2026-002
drift_report_id: DRIFT-2026-002
status: Approved_And_Signed_Off
release_date: "2026-11-30"
owner: "Release Authority"
---

# Release Sign-Off Record: `REL-PTT-v0.2.0` (`Personal Time Tracker v0.2.0`)

## 1. Release Summary

**`Personal Time Tracker (PTT) v0.2.0`** is approved and signed off on macOS (`arm64`, macOS 14.0+), delivering **Multi-Format Goal Import, Subset Staging Customization & Duplicate Revision Merging** ([CHG-2026-002](../changes/CHG-2026-002-goal-import-and-customization/proposal.md)):

- **Zero-Dependency Local Goal Parsing (`GoalImportService`):**
  - **Excel `.xlsx` OOXML Workbooks:** Parses single-row and 2-row merged headers (`CATEGORY`, `GOALS`, `FROM`/`TO`, `MEASUREMENT`, `ACHIEVEMENT Q1..Q4`), automatically skips pillar/section divider rows (`BUSINESS GOAL`, `TALENT GOAL`) while preserving pillar labels, and extracts `[Q1]`–`[Q4]` achievement bullets as milestones.
  - **Structured SMART `.md` Documents:** Auto-detects fiscal period headers (e.g., `FY27 (September 2026 – August 2027)` -> `start_month=9, start_year=2026`), extracts `## Goal N:` SMART narratives & `Evidence Type` checklists, and converts `### Quarterly Milestones` tables into `[Q1]`–`[Q4]` milestones with deterministic fiscal quarter due dates.
  - **`.csv` & `.json` Tabular Files:** Full RFC-4180 CSV and JSON goal list ingestion.
- **Interactive Two-Pane Staging & Customization Modal (`GoalImportSheet`, `⇧⌘I`):**
  - Preview and select/deselect candidate rows before anything touches `ptt-vault.sqlite`.
  - One-click fiscal cycle creation/selection banner with live milestone target-date recalculation.
  - Inline editing of `title`, `goal_kind` (`assigned` vs. `personal_growth`), `priority`, `health_status`, Markdown `description`, and `[Q1]`–`[Q4]` milestones.
  - Per-goal duplicate handling (`create_new`, `skip`, or `revise_existing` — recording an immutable `goal_revisions` snapshot and preserving existing `goal_evidence_links`).
- **Headless CLI Parity (`ptt-cli`):** Added `goal import-preview` and `goal import-apply` subcommands verified by `tests/sdet-contract/test_06_goal_import_and_customization.py`.

---

## 2. Verification & Gate Evidence

- **Control-Plane Gates ([latest-gate-report.json](latest-gate-report.json)):** Check 1 `PASS` (`0` errors / `0` stack leaks), Gate 1 & 1b `PASS` (`31/31` approved clarifications), Gate 2 `PASS` (`37/37` = `100.0%` domain `SYR` ACs), Gate 3 `PASS` (`0` drift violations across `46` requirements -> `8` completed tasks -> `62/62` = `100.0%` `SYR`+`NFR` ACs -> `31` governed stack files).
- **Swift Core & UI Contract Suites:** `7 / 7` suites (`10 / 10` tests) `PASS`, `0` compiler warnings.
- **Black-Box Multi-Stack SDET Suite ([latest-sdet-report.json](latest-sdet-report.json)):** `14 / 14` contract tests `GREEN` against both `.build/release/ptt-cli` and packaged `Personal Time Tracker.app/Contents/MacOS/ptt-cli`.
- **Reproducible macOS Package ([latest-package-report.json](latest-package-report.json)):** Ad-hoc signed `Personal Time Tracker.app` (`v0.2.0`), `PersonalTimeTracker-v0.2.0-macos-arm64.zip`, and `PersonalTimeTracker-v0.2.0-macos-arm64.dmg` with `0` third-party dynamic libraries (`otool -L`).
