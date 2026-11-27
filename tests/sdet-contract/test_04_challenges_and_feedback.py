"""
Black-box SDET contract tests for Multi-Dimensional Challenges, Knowledge-Gap Promotion & Feedback.
Covers:
  - SYR-PTT-CHAL-FUNC-001-AC01..03
  - SYR-PTT-FDBK-FUNC-001-AC01..03
"""

from __future__ import annotations

from conftest_harness import SDETContractTestCase, verifies_ac


class TestChallengesAndFeedbackContract(SDETContractTestCase):
    @verifies_ac(
        "SYR-PTT-CHAL-FUNC-001-AC01",
        "SYR-PTT-CHAL-FUNC-001-AC02",
        "SYR-PTT-CHAL-FUNC-001-AC03",
    )
    def test_challenge_dimensions_recurrence_rollups_and_promote_to_goal(self) -> None:
        self.cli.call("vault", "init", {})
        cycle = self.cli.call(
            "cycle", "upsert", {"label": "2026", "start_year": 2026, "start_month": 1, "is_active": True}
        )["cycle"]

        # Recurring technical outages
        self.cli.call(
            "challenge",
            "log",
            {
                "title": "Staging Kubernetes cluster down",
                "dimension": "technical",
                "occurred_date": "2026-07-01",
                "blocked_minutes": 90,
                "severity": "high",
                "recurrence_key": "staging-k8s-outage",
            },
        )
        self.cli.call(
            "challenge",
            "log",
            {
                "title": "Staging Kubernetes node eviction outage",
                "dimension": "technical",
                "occurred_date": "2026-07-08",
                "blocked_minutes": 60,
                "severity": "high",
                "recurrence_key": "staging-k8s-outage",
            },
        )

        # Low-friction educational knowledge gap -> promote to personal_growth goal
        gap = self.cli.call(
            "challenge",
            "log",
            {
                "title": "Unfamiliar with SQLite query planner EXPLAIN QUERY PLAN",
                "dimension": "educational",
                "occurred_date": "2026-07-09",
            },
        )["challenge"]

        promoted_goal = self.cli.call(
            "challenge",
            "promote-to-goal",
            {
                "challenge_id": gap["id"],
                "cycle_id": cycle["id"],
                "title": "Build deep fluency in SQLite indexing & query plans",
            },
        )
        self.assertEqual(promoted_goal["promoted_kind"], "personal_growth_goal")
        self.assertEqual(promoted_goal["goal"]["goal_kind"], "personal_growth")
        self.assertEqual(promoted_goal["goal"]["origin_challenge_id"], gap["id"])

        # Promote communication challenge into a milestone on an existing goal
        comm = self.cli.call(
            "challenge",
            "log",
            {
                "title": "API contract handoff ambiguity with mobile squad",
                "dimension": "communication",
                "occurred_date": "2026-07-10",
                "exclude_from_export": True,
            },
        )["challenge"]
        promoted_ms = self.cli.call(
            "challenge",
            "promote-to-goal",
            {
                "challenge_id": comm["id"],
                "target_goal_id": promoted_goal["goal"]["id"],
                "title": "Establish written OpenAPI review checklist",
            },
        )
        self.assertEqual(promoted_ms["promoted_kind"], "goal_milestone")

        chal_query = self.cli.call("challenge", "list", {"start_date": "2026-07-01", "end_date": "2026-07-31"})
        rec_group = next(g for g in chal_query["recurrence_groups"] if g["recurrence_key"] == "staging-k8s-outage")
        self.assertEqual(rec_group["count"], 2)
        self.assertEqual(rec_group["total_blocked_minutes"], 150)

    @verifies_ac(
        "SYR-PTT-FDBK-FUNC-001-AC01",
        "SYR-PTT-FDBK-FUNC-001-AC02",
        "SYR-PTT-FDBK-FUNC-001-AC03",
    )
    def test_manual_feedback_links_missing_target_error_and_redaction_filtering(self) -> None:
        self.cli.call("vault", "init", {})
        cycle = self.cli.call(
            "cycle", "upsert", {"label": "2026", "start_year": 2026, "start_month": 1, "is_active": True}
        )["cycle"]
        goal = self.cli.call(
            "goal", "create", {"cycle_id": cycle["id"], "title": "Lead incident postmortems", "goal_kind": "assigned"}
        )["goal"]

        # Reject invalid link target ID
        self.cli.expect_error(
            "PTT-ERR-NOT-FOUND",
            "feedback",
            "log",
            {
                "source_name": "Sam Taylor",
                "source_role": "peer",
                "received_date": "2026-08-01",
                "notes_md": "Great facilitation",
                "links": [{"target_type": "goal", "target_id": "goal_nonexistent_999"}],
            },
        )

        # Public recognition feedback
        self.cli.call(
            "feedback",
            "log",
            {
                "source_name": "Sam Taylor",
                "source_role": "peer",
                "received_date": "2026-08-01",
                "notes_md": "PUBLIC_KUDOS_BLAMELESS_RETRO",
                "links": [{"target_type": "goal", "target_id": goal["id"]}],
                "exclude_from_export": False,
            },
        )

        # Private constructive manager coaching
        self.cli.call(
            "feedback",
            "log",
            {
                "source_name": "Jordan Lee",
                "source_role": "manager",
                "received_date": "2026-08-02",
                "notes_md": "PRIVATE_COACHING_DELEGATE_MORE_EARLY",
                "links": [{"target_type": "goal", "target_id": goal["id"]}],
                "exclude_from_export": True,
            },
        )

        full_summary = self.cli.call(
            "report",
            "summary",
            {
                "cycle_id": cycle["id"],
                "horizon": "monthly",
                "period_start": "2026-08-01",
                "period_end": "2026-08-31",
                "view_mode": "full_vault",
            },
        )["summary"]
        self.assertEqual(len(full_summary["feedback_entries"]), 2)

        redacted_summary = self.cli.call(
            "report",
            "summary",
            {
                "cycle_id": cycle["id"],
                "horizon": "monthly",
                "period_start": "2026-08-01",
                "period_end": "2026-08-31",
                "view_mode": "redacted_export",
            },
        )["summary"]
        self.assertEqual(len(redacted_summary["feedback_entries"]), 1)
        self.assertEqual(redacted_summary["feedback_entries"][0]["notes_md"], "PUBLIC_KUDOS_BLAMELESS_RETRO")
