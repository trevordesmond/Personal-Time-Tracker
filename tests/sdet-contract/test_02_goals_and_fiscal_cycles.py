"""
Black-box SDET contract tests for Fiscal Cycle Date Math, Goal Revisions, Milestones & Unplanned Work.
Covers:
  - SYR-PTT-GOALS-FUNC-001-AC01..04
"""

from __future__ import annotations

from conftest_harness import SDETContractTestCase, verifies_ac


class TestGoalsAndFiscalCyclesContract(SDETContractTestCase):
    @verifies_ac("SYR-PTT-GOALS-FUNC-001-AC01")
    def test_configurable_fiscal_cycle_quarters_and_multi_year_coexistence(self) -> None:
        self.cli.call("vault", "init", {})
        fy25 = self.cli.call(
            "cycle", "upsert", {"label": "FY2025-Apr", "start_year": 2025, "start_month": 4, "is_active": False}
        )["cycle"]
        fy26 = self.cli.call(
            "cycle", "upsert", {"label": "FY2026-Apr", "start_year": 2026, "start_month": 4, "is_active": True}
        )["cycle"]

        self.assertEqual(fy26["start_date"], "2026-04-01")
        self.assertEqual(fy26["end_date"], "2027-03-31")
        quarters = fy26["quarters"]
        self.assertEqual(len(quarters), 4)
        self.assertEqual((quarters[0]["start_date"], quarters[0]["end_date"]), ("2026-04-01", "2026-06-30"))
        self.assertEqual((quarters[1]["start_date"], quarters[1]["end_date"]), ("2026-07-01", "2026-09-30"))
        self.assertEqual((quarters[2]["start_date"], quarters[2]["end_date"]), ("2026-10-01", "2026-12-31"))
        self.assertEqual((quarters[3]["start_date"], quarters[3]["end_date"]), ("2027-01-01", "2027-03-31"))

        listed = self.cli.call("cycle", "list", {})["cycles"]
        self.assertEqual({c["id"] for c in listed}, {fy25["id"], fy26["id"]})

    @verifies_ac("SYR-PTT-GOALS-FUNC-001-AC02", "SYR-PTT-GOALS-FUNC-001-AC03")
    def test_goal_lifecycle_milestones_and_immutable_revision_snapshots(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        tech_cat = next(c["id"] for c in init_data["categories"] if c["name"] == "Technical")
        cycle = self.cli.call(
            "cycle", "upsert", {"label": "2026", "start_year": 2026, "start_month": 1, "is_active": True}
        )["cycle"]

        assigned = self.cli.call(
            "goal",
            "create",
            {
                "cycle_id": cycle["id"],
                "title": "Reduce API p99 latency by 30%",
                "goal_kind": "assigned",
                "priority": 1,
            },
        )["goal"]
        growth = self.cli.call(
            "goal",
            "create",
            {
                "cycle_id": cycle["id"],
                "title": "Master Rust async profiling",
                "goal_kind": "personal_growth",
                "priority": 2,
            },
        )["goal"]
        self.assertEqual(assigned["health_status"], "on_track")
        self.assertEqual(growth["goal_kind"], "personal_growth")

        ms = self.cli.call("goal", "add-milestone", {"goal_id": assigned["id"], "title": "Deploy flamegraph tracing"})[
            "milestone"
        ]
        toggled = self.cli.call("goal", "toggle-milestone", {"milestone_id": ms["id"], "is_completed": True})[
            "milestone"
        ]
        self.assertTrue(toggled["is_completed"])

        # Log evidence before revising the goal mid-year
        entry = self.cli.call(
            "work",
            "log",
            {
                "title": "Benchmarked connection pooling",
                "primary_category_id": tech_cat,
                "duration_minutes": 90,
                "occurred_date": "2026-03-15",
                "goal_ids": [assigned["id"]],
            },
        )["work_entry"]

        rev1 = self.cli.call(
            "goal",
            "revise",
            {
                "id": assigned["id"],
                "title": "Reduce API p99 latency by 20% and ship circuit breakers",
                "health_status": "at_risk",
                "change_summary": "Mid-year scope adjustment after Q2 incident review",
            },
        )
        self.assertEqual(rev1["revision"]["revision_number"], 1)
        self.assertEqual(rev1["revision"]["previous_snapshot"]["title"], "Reduce API p99 latency by 30%")

        rev2 = self.cli.call(
            "goal",
            "revise",
            {"id": assigned["id"], "health_status": "retired", "change_summary": "Superseded by platform migration"},
        )
        self.assertEqual(rev2["revision"]["revision_number"], 2)

        goals_list = self.cli.call("goal", "list", {"cycle_id": cycle["id"]})["goals"]
        target_goal = next(g for g in goals_list if g["id"] == assigned["id"])
        self.assertEqual(len(target_goal["revisions"]), 2)

        entries_after = self.cli.call("work", "list", {})["work_entries"]
        self.assertEqual(entries_after[0]["id"], entry["id"])
        self.assertEqual(entries_after[0]["goal_ids"], [assigned["id"]])

    @verifies_ac("SYR-PTT-GOALS-FUNC-001-AC04")
    def test_unplanned_work_classification_and_conflict_validation(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        meet_cat = next(c["id"] for c in init_data["categories"] if c["name"] == "Meetings")
        custom_unplanned = self.cli.call("unplanned-subtype", "create", {"name": "Interviewing & Hiring"})[
            "unplanned_subtype"
        ]
        cycle = self.cli.call(
            "cycle", "upsert", {"label": "2026", "start_year": 2026, "start_month": 1, "is_active": True}
        )["cycle"]
        goal = self.cli.call(
            "goal", "create", {"cycle_id": cycle["id"], "title": "Deliver Auth v2", "goal_kind": "assigned"}
        )["goal"]

        # Reject conflicting payload specifying both goal_ids and unplanned_subtype_id
        self.cli.expect_error(
            "PTT-ERR-VALIDATION",
            "work",
            "log",
            {
                "title": "Conflicting classification",
                "primary_category_id": meet_cat,
                "duration_minutes": 30,
                "occurred_date": "2026-04-02",
                "goal_ids": [goal["id"]],
                "unplanned_subtype_id": custom_unplanned["id"],
            },
        )

        # Valid unplanned entry with custom unplanned bucket
        logged = self.cli.call(
            "work",
            "log",
            {
                "title": "Backend loop panel interview",
                "primary_category_id": meet_cat,
                "duration_minutes": 60,
                "occurred_date": "2026-04-02",
                "unplanned_subtype_id": custom_unplanned["id"],
            },
        )["work_entry"]
        self.assertEqual(logged["goal_ids"], [])
        self.assertEqual(logged["unplanned_subtype_id"], custom_unplanned["id"])
