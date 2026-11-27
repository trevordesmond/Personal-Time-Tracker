"""
Black-box SDET contract tests for Single-Primary-Category Work Ledger, Custom Categories & Live Timer.
Covers:
  - SYR-PTT-TIMELOG-FUNC-001-AC01..04
  - SYR-PTT-TIMELOG-STATE-001-AC01..04
  - NFR-PTT-CORE-REL-001-AC03
  - NFR-PTT-CORE-TEST-001-AC02
"""

from __future__ import annotations

from conftest_harness import SDETContractTestCase, verifies_ac


class TestWorkLedgerAndLiveTimerContract(SDETContractTestCase):
    @verifies_ac(
        "SYR-PTT-TIMELOG-FUNC-001-AC01",
        "SYR-PTT-TIMELOG-FUNC-001-AC02",
        "SYR-PTT-TIMELOG-FUNC-001-AC03",
        "SYR-PTT-TIMELOG-FUNC-001-AC04",
    )
    def test_single_primary_category_multi_goal_no_double_counting_and_custom_categories(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        tech_cat = next(c["id"] for c in init_data["categories"] if c["name"] == "Technical")

        # Validation bounds (0 and >1440 rejected)
        for invalid_mins in (0, -15, 1441):
            self.cli.expect_error(
                "PTT-ERR-VALIDATION",
                "work",
                "log",
                {
                    "title": "Invalid duration",
                    "primary_category_id": tech_cat,
                    "duration_minutes": invalid_mins,
                    "occurred_date": "2026-06-01",
                },
            )

        # Custom category lifecycle + duplicate conflict + archival preservation
        sec_cat = self.cli.call("category", "create", {"name": "Security Reviews"})["category"]
        self.cli.expect_error("PTT-ERR-CONFLICT", "category", "create", {"name": "Security Reviews"})

        cycle = self.cli.call(
            "cycle", "upsert", {"label": "2026", "start_year": 2026, "start_month": 1, "is_active": True}
        )["cycle"]
        g1 = self.cli.call(
            "goal", "create", {"cycle_id": cycle["id"], "title": "Harden API Auth", "goal_kind": "assigned"}
        )["goal"]
        g2 = self.cli.call(
            "goal", "create", {"cycle_id": cycle["id"], "title": "Threat modeling mastery", "goal_kind": "personal_growth"}
        )["goal"]

        # Log 120m linked to BOTH g1 and g2 (with duplicate goal ID in input to verify dedup)
        self.cli.call(
            "work",
            "log",
            {
                "title": "Completed OAuth PKCE threat model",
                "capture_mode": "detailed_entry",
                "primary_category_id": sec_cat["id"],
                "duration_minutes": 120,
                "occurred_date": "2026-06-03",
                "goal_ids": [g1["id"], g2["id"], g1["id"]],
                "notes_md": "Reviewed token rotation edge cases.",
                "external_urls": ["https://github.com/org/repo/pull/42"],
            },
        )

        # Archive custom category and ensure historical totals remain intact while new entries reject archived category
        self.cli.call("category", "archive", {"id": sec_cat["id"]})
        active_cats = self.cli.call("category", "list", {"include_archived": False})["categories"]
        self.assertNotIn(sec_cat["id"], {c["id"] for c in active_cats})
        self.cli.expect_error(
            "PTT-ERR-VALIDATION",
            "work",
            "log",
            {
                "title": "Cannot log against archived category",
                "primary_category_id": sec_cat["id"],
                "duration_minutes": 30,
                "occurred_date": "2026-06-04",
            },
        )

        summary = self.cli.call(
            "report",
            "summary",
            {
                "cycle_id": cycle["id"],
                "horizon": "weekly",
                "period_start": "2026-06-01",
                "period_end": "2026-06-07",
            },
        )["summary"]
        self.assertEqual(summary["total_logged_minutes"], 120)
        self.assertEqual(summary["goal_aligned_minutes"], 120)
        self.assertEqual(summary["unplanned_minutes"], 0)
        self.assertEqual(sum(c["minutes"] for c in summary["category_totals"]), 120)

    @verifies_ac(
        "SYR-PTT-TIMELOG-STATE-001-AC01",
        "SYR-PTT-TIMELOG-STATE-001-AC02",
        "SYR-PTT-TIMELOG-STATE-001-AC03",
        "SYR-PTT-TIMELOG-STATE-001-AC04",
        "NFR-PTT-CORE-REL-001-AC03",
        "NFR-PTT-CORE-TEST-001-AC02",
    )
    def test_live_timer_singleton_auto_handoff_crash_persistence_and_idle_recovery(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        tech_cat = next(c["id"] for c in init_data["categories"] if c["name"] == "Technical")
        meet_cat = next(c["id"] for c in init_data["categories"] if c["name"] == "Meetings")

        # 1. Start timer at 09:00 UTC; separate CLI process invocation proves SQLite crash/restart persistence
        started = self.cli.call(
            "timer",
            "start",
            {"title": "Debugging memory leak", "primary_category_id": tech_cat},
            now_iso="2026-06-10T09:00:00Z",
        )
        self.assertEqual(started["timer_state"]["state"], "RUNNING")
        self.assertIsNone(started["auto_saved_entry"])

        persisted_status = self.cli.call("timer", "status", {}, now_iso="2026-06-10T09:25:00Z")["timer_state"]
        self.assertEqual(persisted_status["state"], "RUNNING")
        self.assertEqual(persisted_status["title"], "Debugging memory leak")

        # 2. Starting a second timer at 09:40 UTC auto-stops and commits the first timer (40m)
        handoff = self.cli.call(
            "timer",
            "start",
            {"title": "Architecture sync", "primary_category_id": meet_cat},
            now_iso="2026-06-10T09:40:00Z",
        )
        self.assertEqual(handoff["auto_saved_entry"]["duration_minutes"], 40)
        self.assertEqual(handoff["auto_saved_entry"]["capture_mode"], "live_timer")
        self.assertEqual(handoff["timer_state"]["title"], "Architecture sync")

        # 3. Simulate sleep/idle wake at 11:10 UTC (90m total elapsed, 60m=3600s idle -> TRIM_IDLE = 30m)
        wake = self.cli.call(
            "timer",
            "simulate-idle-wake",
            {"idle_seconds": 3600, "idle_threshold_seconds": 900},
            now_iso="2026-06-10T11:10:00Z",
        )["timer_state"]
        self.assertEqual(wake["state"], "SLEEP_IDLE_RECOVERY_PENDING")
        self.assertEqual(wake["detected_idle_seconds"], 3600)

        trimmed = self.cli.call(
            "timer",
            "resolve-idle",
            {"action": "TRIM_IDLE"},
            now_iso="2026-06-10T11:10:00Z",
        )
        self.assertEqual(trimmed["saved_entry"]["duration_minutes"], 30)
        self.assertEqual(trimmed["timer_state"]["state"], "IDLE")

        # 4. Verify KEEP_ALL and DISCARD paths
        self.cli.call(
            "timer", "start", {"title": "Whiteboard session", "primary_category_id": tech_cat}, now_iso="2026-06-10T13:00:00Z"
        )
        self.cli.call(
            "timer", "simulate-idle-wake", {"idle_seconds": 1200}, now_iso="2026-06-10T13:50:00Z"
        )
        kept = self.cli.call("timer", "resolve-idle", {"action": "KEEP_ALL"}, now_iso="2026-06-10T13:50:00Z")
        self.assertEqual(kept["saved_entry"]["duration_minutes"], 50)

        self.cli.call(
            "timer", "start", {"title": "Accidental timer", "primary_category_id": tech_cat}, now_iso="2026-06-10T15:00:00Z"
        )
        self.cli.call(
            "timer", "simulate-idle-wake", {"idle_seconds": 7200}, now_iso="2026-06-10T17:00:00Z"
        )
        discarded = self.cli.call("timer", "resolve-idle", {"action": "DISCARD"}, now_iso="2026-06-10T17:00:00Z")
        self.assertIsNone(discarded["saved_entry"])
        entries = self.cli.call("work", "list", {})["work_entries"]
        self.assertEqual(len(entries), 3)
