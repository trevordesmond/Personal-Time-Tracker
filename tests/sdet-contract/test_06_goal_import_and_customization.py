"""
Black-box SDET contract tests for Multi-Format Goal Import (.xlsx, SMART .md, .csv, .json),
Fiscal Period Auto-Detection, Quarterly Milestone Extraction, Subset Customization,
and Duplicate Goal Revision Merge (SYR-PTT-GOALS-INT-001).
"""

from __future__ import annotations

import zipfile
from pathlib import Path
from xml.sax.saxutils import escape

from conftest_harness import SDETContractTestCase, verifies_ac


def _build_synthetic_team_xlsx(dest_path: Path) -> None:
    """Create a minimal valid OOXML .xlsx with a 2-row merged header, pillar divider rows, and Q1..Q4 bullets."""
    rows_data = [
        # Row 1 & Row 2: 2-tier organizational spreadsheet header
        ["CATEGORY", "GOALS", "MEASURES FOR SUCCESS", "", "MEASUREMENT", "ACHIEVEMENTS", "", "", ""],
        ["", "", "FROM", "TO", "", "ACHIEVEMENT Q1", "ACHIEVEMENT Q2", "ACHIEVEMENT Q3", "ACHIEVEMENT Q4"],
        # Row 3: Section / Pillar divider row (no C..I values -> must be skipped as a goal row, captured as pillar)
        ["BUSINESS GOAL", "Platform & Workstream Delivery", "", "", "", "", "", "", ""],
        # Row 4: Concrete Goal 1
        [
            "Engineering",
            "Next-Gen Controls Architecture",
            "- Legacy control loop baseline",
            "- Deliver modular next-gen control plane MVP",
            "- 100% core squad roles staffed\n- >=80% committed milestones delivered",
            "- Mobilise squad and governance cadence\n- Confirm initial POC scope",
            "- Sign off MVP architecture\n- Deliver initial POC increment",
            "- Deliver early automated platform spike",
            "- Demonstrate FY27 MVP increment",
        ],
        # Row 5: Concrete Goal 2 (unselected departmental goal in team sheet)
        [
            "Engineering",
            "Departmental OpEx Budget Tracking",
            "- Manual quarterly spreadsheet",
            "- Monthly OpEx variance review",
            "- 12 monthly finance packs reviewed",
            "- Confirm FY27 cost categories",
            "- Review H1 actuals",
            "- Refresh full-year forecast",
            "- Close FY27 within budget",
        ],
        # Row 6: Second Pillar divider
        ["TALENT GOAL", "Technical Capability & Growth", "", "", "", "", "", "", ""],
        # Row 7: Concrete Goal 3
        [
            "Engineering",
            "AI-Enabled SDLC Workflow Adoption",
            "- Ad-hoc individual prompting",
            "- Standardised spec-driven AI workflow across squad",
            "- 1 standard workflow published by Q2\n- >=80% squad adoption by Q3",
            "- Baseline current cycle-time metrics",
            "- Publish standard AI-assisted workflow",
            "- Achieve >=80% squad adoption",
            "- Report year-end productivity outcomes",
        ],
    ]

    shared_strings: list[str] = []
    shared_index: dict[str, int] = {}

    def get_shared_idx(val: str) -> int:
        if val not in shared_index:
            shared_index[val] = len(shared_strings)
            shared_strings.append(val)
        return shared_index[val]

    col_letters = ["A", "B", "C", "D", "E", "F", "G", "H", "I"]
    sheet_rows_xml: list[str] = []
    for r_idx, row in enumerate(rows_data, start=1):
        cells_xml: list[str] = []
        for c_idx, text in enumerate(row):
            if not text:
                continue
            s_idx = get_shared_idx(text)
            cell_ref = f"{col_letters[c_idx]}{r_idx}"
            cells_xml.append(f'<c r="{cell_ref}" t="s"><v>{s_idx}</v></c>')
        sheet_rows_xml.append(f'<row r="{r_idx}">{"".join(cells_xml)}</row>')

    sst_items = "".join(f"<si><t>{escape(s)}</t></si>" for s in shared_strings)
    shared_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        f'<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="{len(shared_strings)}" uniqueCount="{len(shared_strings)}">'
        f"{sst_items}</sst>"
    )
    sheet_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        f'<sheetData>{"".join(sheet_rows_xml)}</sheetData>'
        "</worksheet>"
    )
    workbook_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets><sheet name="Team Goals FY27" sheetId="1" r:id="rId1"/></sheets>'
        "</workbook>"
    )
    wb_rels_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" Target="sharedStrings.xml"/>'
        "</Relationships>"
    )
    root_rels_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        "</Relationships>"
    )
    content_types_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>'
        "</Types>"
    )

    with zipfile.ZipFile(dest_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("[Content_Types].xml", content_types_xml)
        zf.writestr("_rels/.rels", root_rels_xml)
        zf.writestr("xl/workbook.xml", workbook_xml)
        zf.writestr("xl/_rels/workbook.xml.rels", wb_rels_xml)
        zf.writestr("xl/sharedStrings.xml", shared_xml)
        zf.writestr("xl/worksheets/sheet1.xml", sheet_xml)


class TestGoalImportAndCustomizationContract(SDETContractTestCase):
    @verifies_ac(
        "SYR-PTT-GOALS-INT-001-AC01",
        "SYR-PTT-GOALS-INT-001-AC02",
        "SYR-PTT-GOALS-INT-001-AC03",
        "SYR-PTT-GOALS-INT-001-AC04",
        "SYR-PTT-CORE-INT-001-AC02",
    )
    def test_xlsx_smart_md_and_csv_preview_customization_cycle_detection_and_duplicate_revision_merge(self) -> None:
        self.cli.call("vault", "init")

        # 1. Preview SMART Markdown file with FY27 (September 2026 - August 2027) header -> non-mutating preview
        smart_md_path = self.scratch_dir / "Personal_FY27_SMART_Goals.md"
        smart_md_path.write_text(
            """# Engineer FY27 Personal SMART Goals

**Role:** Staff Systems Lead
**Period:** FY27 (September 2026 – August 2027)

---

## Goal 1: Next-Gen Controls Architecture

**Specific:** Lead the core controls architecture, governance reviews, and MVP delivery increments.

**Measurable:**
- ✅ Core squad mobilised with 100% roles agreed by Q1
- ✅ Minimum 3 demonstrable increments delivered in FY27

**Achievable:** Aligned with platform roadmap.

**Relevant:** Primary delivery commitment.

**Time-bound:** FY27 with quarterly milestones.

### Quarterly Milestones

| Quarter | Milestones |
|---------|-----------|
| Q1 | • Mobilise core squad • Establish architecture cadence |
| Q2 | • Approve MVP scope and architecture |
| Q3 | • Deliver automated verification spike |
| Q4 | • Demonstrate FY27 MVP release |

### Evidence Type
- Architecture sign-off docs
- Milestone review artefacts

---

## Goal 2: Skills Capability Matrix & Embedded Mastery

**Specific:** Build team skills rubric and progress personal embedded Rust/Zephyr capability from level 2 to 4.

**Measurable:**
- ✅ Skills matrix baseline completed in Q1
- ✅ Embedded knowledge transfer delivered in Q2

### Quarterly Milestones

| Quarter | Milestones |
|---------|-----------|
| Q1 | • Publish skills rubric and baseline |
| Q2 | • Deliver Embedded Systems workshop |
""",
            encoding="utf-8",
        )

        md_preview = self.cli.call(
            "goal",
            "import-preview",
            {"file_path": str(smart_md_path)},
            now_iso="2026-09-02T09:00:00Z",
        )
        self.assertEqual(md_preview["source_format"], "md")
        self.assertIsNotNone(md_preview["suggested_cycle"])
        self.assertEqual(md_preview["suggested_cycle"]["start_year"], 2026)
        self.assertEqual(md_preview["suggested_cycle"]["start_month"], 9)
        self.assertEqual(len(md_preview["candidates"]), 2)

        # Confirm preview did NOT mutate vault cycles or goals yet
        self.assertEqual(len(self.cli.call("cycle", "list")["cycles"]), 0)

        g1_cand = md_preview["candidates"][0]
        self.assertEqual(g1_cand["title"], "Next-Gen Controls Architecture")
        self.assertIn("Minimum 3 demonstrable increments", g1_cand["description"])
        self.assertIn("Architecture sign-off docs", g1_cand["description"])
        # Q1 had 2 bullet items, Q2 had 1, Q3 had 1, Q4 had 1 -> 5 milestones with Sep-Aug quarter end dates
        self.assertEqual(len(g1_cand["milestones"]), 5)
        q1_ms = [m for m in g1_cand["milestones"] if m["quarter"] == 1]
        q4_ms = [m for m in g1_cand["milestones"] if m["quarter"] == 4]
        self.assertEqual(len(q1_ms), 2)
        self.assertTrue(q1_ms[0]["title"].startswith("[Q1]"))
        self.assertEqual(q1_ms[0]["target_date"], "2026-11-30")  # Sep-Nov Q1 ends Nov 30
        self.assertEqual(q4_ms[0]["target_date"], "2027-08-31")  # Jun-Aug Q4 ends Aug 31

        # Customize candidate #2 into personal_growth and commit along with auto-created FY27 cycle
        md_preview["candidates"][1]["goal_kind"] = "personal_growth"
        md_preview["candidates"][1]["priority"] = 2

        apply_md = self.cli.call(
            "goal",
            "import-apply",
            {
                "create_suggested_cycle": True,
                "suggested_cycle": md_preview["suggested_cycle"],
                "candidates": md_preview["candidates"],
            },
            now_iso="2026-09-02T09:05:00Z",
        )
        fy27_cycle_id = apply_md["cycle"]["id"]
        self.assertEqual(apply_md["cycle"]["start_month"], 9)
        self.assertEqual(len(apply_md["created_goals"]), 2)
        created_controls_goal_id = apply_md["created_goals"][0]["id"]

        # Log 60m of work linked to Goal 1 so we verify evidence preservation on duplicate revise_existing merge!
        self.cli.call(
            "work",
            "log",
            {
                "title": "Drafted control plane ADR",
                "primary_category_id": "cat_technical",
                "duration_minutes": 60,
                "occurred_date": "2026-09-10",
                "goal_ids": [created_controls_goal_id],
            },
            now_iso="2026-09-10T12:00:00Z",
        )

        # 2. Preview 2-row merged header + pillar-divider .xlsx against the existing FY27 cycle
        xlsx_path = self.scratch_dir / "Team_Goals_FY27.xlsx"
        _build_synthetic_team_xlsx(xlsx_path)

        xlsx_preview = self.cli.call(
            "goal",
            "import-preview",
            {"file_path": str(xlsx_path), "cycle_id": fy27_cycle_id},
            now_iso="2026-09-15T10:00:00Z",
        )
        self.assertEqual(xlsx_preview["source_format"], "xlsx")
        # 2 pillar divider rows skipped -> exactly 3 concrete goal candidates parsed
        self.assertEqual(len(xlsx_preview["candidates"]), 3)
        titles = [c["title"] for c in xlsx_preview["candidates"]]
        self.assertEqual(
            titles,
            [
                "Next-Gen Controls Architecture",
                "Departmental OpEx Budget Tracking",
                "AI-Enabled SDLC Workflow Adoption",
            ],
        )
        # First candidate matches existing goal in fy27_cycle_id!
        c0 = xlsx_preview["candidates"][0]
        self.assertEqual(c0["matched_existing_goal_id"], created_controls_goal_id)
        self.assertIn("Platform & Workstream Delivery", c0["pillar"])
        self.assertIn("Deliver modular next-gen control plane MVP", c0["description"])

        # User customizes the XLSX staging batch:
        # - Candidate 0 ("Next-Gen Controls Architecture"): revise_existing (merge team KPIs + new milestones)
        # - Candidate 1 ("Departmental OpEx Budget Tracking"): deselected (selected=False -> ignored)
        # - Candidate 2 ("AI-Enabled SDLC Workflow Adoption"): selected, customized title & priority
        c0["duplicate_action"] = "revise_existing"
        xlsx_preview["candidates"][1]["selected"] = False
        xlsx_preview["candidates"][2]["title"] = "AI Champion & Spec-Driven SDLC Adoption"
        xlsx_preview["candidates"][2]["priority"] = 1

        apply_xlsx = self.cli.call(
            "goal",
            "import-apply",
            {
                "cycle_id": fy27_cycle_id,
                "candidates": xlsx_preview["candidates"],
            },
            now_iso="2026-09-15T10:10:00Z",
        )
        self.assertEqual(len(apply_xlsx["created_goals"]), 1)
        self.assertEqual(apply_xlsx["created_goals"][0]["title"], "AI Champion & Spec-Driven SDLC Adoption")
        self.assertEqual(len(apply_xlsx["revised_goals"]), 1)
        self.assertEqual(apply_xlsx["revised_goals"][0]["id"], created_controls_goal_id)

        # Verify immutable GoalRevision was recorded AND linked work evidence (60m) was 100% preserved!
        goals_after = self.cli.call("goal", "list", {"cycle_id": fy27_cycle_id})["goals"]
        self.assertEqual(len(goals_after), 3)
        merged_goal = next(g for g in goals_after if g["id"] == created_controls_goal_id)
        self.assertEqual(len(merged_goal["revisions"]), 1)
        self.assertGreaterEqual(len(merged_goal["milestones"]), 6)

        q1_summary = self.cli.call(
            "report",
            "summary",
            {"cycle_id": fy27_cycle_id, "horizon": "quarterly", "quarter": 1},
        )["summary"]
        controls_rollup = next(
            gr for gr in q1_summary["goal_rollups"] if gr["goal_id"] == created_controls_goal_id
        )
        self.assertEqual(controls_rollup["supporting_evidence_minutes"], 60)

        # 3. Also verify CSV import with duplicate_action='skip'
        csv_path = self.scratch_dir / "extra_goals.csv"
        csv_path.write_text(
            "title,goal_kind,priority,description,q1,q2\n"
            '"AI Champion & Spec-Driven SDLC Adoption",assigned,1,"Duplicate row","Q1 item","Q2 item"\n'
            '"Cross-Group Stakeholder Forums",assigned,3,"Deliver 6 forums","Establish cadence","Deliver 2 town halls"\n',
            encoding="utf-8",
        )
        csv_prev = self.cli.call(
            "goal",
            "import-preview",
            {"file_path": str(csv_path), "cycle_id": fy27_cycle_id},
        )
        self.assertEqual(len(csv_prev["candidates"]), 2)
        self.assertIsNotNone(csv_prev["candidates"][0]["matched_existing_goal_id"])
        csv_prev["candidates"][0]["duplicate_action"] = "skip"

        csv_apply = self.cli.call(
            "goal",
            "import-apply",
            {"cycle_id": fy27_cycle_id, "candidates": csv_prev["candidates"]},
            now_iso="2026-09-20T09:00:00Z",
        )
        self.assertEqual(csv_apply["skipped_count"], 1)
        self.assertEqual(len(csv_apply["created_goals"]), 1)
        self.assertEqual(len(self.cli.call("goal", "list", {"cycle_id": fy27_cycle_id})["goals"]), 4)
