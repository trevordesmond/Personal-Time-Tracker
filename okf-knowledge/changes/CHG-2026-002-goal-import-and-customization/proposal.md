---
document_type: change_proposal
change_id: CHG-2026-002
title: "Personal Time Tracker v0.2.0 — Multi-Format Goal Import (.xlsx, SMART .md, .csv, .json), Interactive Staging Customization & Duplicate Revision Merge"
status: Released_v0.2.0
baseline_tag: "v0.1.0"
release_tag: "v0.2.0"
release_id: "REL-PTT-v0.2.0"
drift_report_id: "DRIFT-2026-002"
owner: "Architect"
target_stack_root: "apps/macos-swiftui"
linked_requirements:
  - BRQ-PTT-GOALS-BUS-001
  - SRQ-PTT-GOALS-USER-001
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CORE-UIUX-001
  - SYR-PTT-GOALS-INT-001
  - SYR-PTT-GOALS-UIUX-001
  - SYR-PTT-CORE-INT-001
  - NFR-PTT-CORE-PRIV-001
  - NFR-PTT-CORE-REL-001
  - NFR-PTT-CORE-ACC-001
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-001
  - ADR-002
  - ADR-003
  - ADR-005
linked_tasks:
  - TASK-0007
  - TASK-0008
---

# CHG-2026-002: Multi-Format Goal Import, Staging Customization & Duplicate Revision Merge (`v0.2.0`)

## 1. Intent & Baseline

Builds incrementally atop the signed-off `v0.1.0` baseline (`REL-PTT-v0.1.0`) to eliminate manual re-entry of goals from corporate/team spreadsheets and personal SMART-goal documents:
1. **Multi-Format Local Goal Parser & Headless CLI (`TASK-0007`):** Offline zero-dependency parsing of `.xlsx` OOXML workbooks (including 2-row merged headers and pillar divider rows), structured SMART `.md` documents (`**Period:** FY27 (September 2026 – August 2027)` fiscal cycle auto-detection, SMART sections, `Quarterly Milestones` tables), `.csv`, and `.json`, exposed via `ptt-cli goal import-preview` and `ptt-cli goal import-apply`.
2. **Interactive Staging, Subset Selection & Customization UI (`TASK-0008`):** Two-pane import preview modal enabling users to select only relevant rows from broad team spreadsheets, confirm/create suggested fiscal cycles, edit titles, goal kinds, priorities, descriptions, and `[Q1]`–`[Q4]` milestones, and merge duplicates into existing goals via immutable `goal_revisions` snapshots.

## 2. Task Topology

```mermaid
flowchart LR
    V01["v0.1.0 Baseline\n(TASK-0001..0006 Completed)"]
    T7["TASK-0007\nGoalImportService (.xlsx/.md/.csv/.json)\n& ptt-cli import-preview / import-apply"]
    T8["TASK-0008\nmacOS GoalImportSheet\nStaging, Subset Selection & Customization"]

    V01 --> T7
    T7 --> T8
```
