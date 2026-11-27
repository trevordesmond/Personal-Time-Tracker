"""
Black-box SDET contract tests for Multi-Horizon Reporting, Redaction Reconciliation,
LocalCoachingProvider Privacy/Loopback Boundaries, and 25k-Entry Benchmark Budget.
Covers:
  - SYR-PTT-REPORT-FUNC-001-AC01..04
  - SYR-PTT-CORE-INT-002-AC01..04
  - NFR-PTT-CORE-PRIV-001-AC01..03
  - NFR-PTT-CORE-PERF-001-AC02..03
  - NFR-PTT-CORE-TEST-001-AC01
"""

from __future__ import annotations

import http.server
import json
import threading
import time
from pathlib import Path
from typing import Any

from conftest_harness import SDETContractTestCase, verifies_ac


class _LoopbackOllamaStubHandler(http.server.BaseHTTPRequestHandler):
    captured_prompts: list[str] = []

    def do_POST(self) -> None:  # noqa: N802
        length = int(self.headers.get("Content-Length", "0"))
        body = json.loads(self.rfile.read(length).decode("utf-8")) if length else {}
        prompt_text = body.get("prompt") or json.dumps(body.get("messages", []))
        self.__class__.captured_prompts.append(prompt_text)
        resp = json.dumps({"response": "Draft coaching synthesis from loopback stub.", "done": True}).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(resp)))
        self.end_headers()
        self.wfile.write(resp)

    def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
        return


class TestReportingRedactionCoachingAndPerfContract(SDETContractTestCase):
    @verifies_ac(
        "SYR-PTT-REPORT-FUNC-001-AC01",
        "SYR-PTT-REPORT-FUNC-001-AC02",
        "SYR-PTT-REPORT-FUNC-001-AC03",
        "SYR-PTT-REPORT-FUNC-001-AC04",
        "NFR-PTT-CORE-PRIV-001-AC01",
        "NFR-PTT-CORE-PRIV-001-AC03",
    )
    def test_multi_horizon_rollups_deltas_redaction_reconciliation_and_zero_leak_exports(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        cats = {c["name"]: c["id"] for c in init_data["categories"]}
        ktlo_sub = next(s["id"] for s in init_data["unplanned_subtypes"] if s["name"] == "Operational/KTLO")

        cycle = self.cli.call(
            "cycle", "upsert", {"label": "2026", "start_year": 2026, "start_month": 1, "is_active": True}
        )["cycle"]
        g_deliv = self.cli.call(
            "goal", "create", {"cycle_id": cycle["id"], "title": "Ship Telemetry v2", "goal_kind": "assigned"}
        )["goal"]
        g_learn = self.cli.call(
            "goal", "create", {"cycle_id": cycle["id"], "title": "Master Swift Concurrency", "goal_kind": "personal_growth"}
        )["goal"]

        # Prior period entry (Q1) for cycle/period delta comparison
        self.cli.call(
            "work",
            "log",
            {
                "title": "Q1 baseline feature work",
                "primary_category_id": cats["Project-Specific"],
                "duration_minutes": 180,
                "occurred_date": "2026-02-10",
                "goal_ids": [g_deliv["id"]],
            },
        )

        # Q2 public multi-goal entry (120m)
        self.cli.call(
            "work",
            "log",
            {
                "title": "PUBLIC_ACTOR_PIPELINE_DELIVERABLE",
                "primary_category_id": cats["Technical"],
                "duration_minutes": 120,
                "occurred_date": "2026-05-04",
                "goal_ids": [g_deliv["id"], g_learn["id"]],
                "exclude_from_export": False,
            },
        )
        # Q2 private unplanned entry (90m = 1.5h) — narrative must NEVER leak in redacted export
        self.cli.call(
            "work",
            "log",
            {
                "title": "SECRET_REORG_ESCALATION_MEETING",
                "notes_md": "CONFIDENTIAL_HR_SENSITIVE_DETAIL",
                "primary_category_id": cats["Meetings"],
                "duration_minutes": 90,
                "occurred_date": "2026-05-05",
                "unplanned_subtype_id": ktlo_sub,
                "exclude_from_export": True,
            },
        )

        self.cli.call(
            "reflection",
            "save",
            {
                "cycle_id": cycle["id"],
                "horizon": "quarterly",
                "period_start": "2026-04-01",
                "period_end": "2026-06-30",
                "prompts_and_responses": [
                    {"prompt": "Where did time drift?", "response": "Heavy Q2 operational meetings."}
                ],
            },
        )

        q2_redacted = self.cli.call(
            "report",
            "summary",
            {
                "cycle_id": cycle["id"],
                "horizon": "quarterly",
                "quarter": 2,
                "view_mode": "redacted_export",
                "include_unlisted_reconciliation_line": True,
                "compare_period_start": "2026-01-01",
                "compare_period_end": "2026-03-31",
            },
        )["summary"]

        # 100% effort invariants preserved despite redaction & multi-goal linking
        self.assertEqual(q2_redacted["total_logged_minutes"], 210)
        self.assertEqual(sum(c["minutes"] for c in q2_redacted["category_totals"]), 210)
        self.assertEqual(q2_redacted["goal_aligned_minutes"] + q2_redacted["unplanned_minutes"], 210)
        self.assertEqual(q2_redacted["unlisted_reconciliation"]["minutes"], 90)
        self.assertIn("Private / Unlisted Work (1.5h)", q2_redacted["unlisted_reconciliation"]["label"])
        self.assertIsNotNone(q2_redacted["comparison_deltas"])
        self.assertIsNotNone(q2_redacted["reflection_checkin"])

        # Export across Markdown, HTML, PDF, and JSON and verify 0 substring leaks
        for fmt, ext in (("markdown", "md"), ("html", "html"), ("pdf", "pdf"), ("json", "json")):
            out_file = self.scratch_dir / f"q2_redacted.{ext}"
            exp = self.cli.call(
                "report",
                "export",
                {
                    "cycle_id": cycle["id"],
                    "horizon": "quarterly",
                    "quarter": 2,
                    "view_mode": "redacted_export",
                    "include_unlisted_reconciliation_line": True,
                    "format": fmt,
                    "output_path": str(out_file),
                },
            )
            self.assertEqual(exp["included_entry_count"], 1)
            self.assertEqual(exp["redacted_entry_count"], 1)
            raw_bytes = Path(exp["output_path"]).read_bytes()
            self.assertGreater(len(raw_bytes), 0)
            self.assertNotIn(b"SECRET_REORG_ESCALATION_MEETING", raw_bytes)
            self.assertNotIn(b"CONFIDENTIAL_HR_SENSITIVE_DETAIL", raw_bytes)

    @verifies_ac(
        "SYR-PTT-CORE-INT-002-AC01",
        "SYR-PTT-CORE-INT-002-AC02",
        "SYR-PTT-CORE-INT-002-AC03",
        "SYR-PTT-CORE-INT-002-AC04",
        "NFR-PTT-CORE-PRIV-001-AC02",
    )
    def test_local_coaching_loopback_enforcement_prompt_redaction_and_non_destructive_drafts(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        tech_cat = next(c["id"] for c in init_data["categories"] if c["name"] == "Technical")
        self.cli.call(
            "work",
            "log",
            {
                "title": "PUBLIC_CACHE_OPTIMIZATION",
                "primary_category_id": tech_cat,
                "duration_minutes": 60,
                "occurred_date": "2026-09-01",
                "exclude_from_export": False,
            },
        )
        self.cli.call(
            "work",
            "log",
            {
                "title": "PRIVATE_BURNOUT_NOTE",
                "primary_category_id": tech_cat,
                "duration_minutes": 30,
                "occurred_date": "2026-09-02",
                "exclude_from_export": True,
            },
        )

        # Reject external non-loopback endpoints before any socket opens
        for bad_url in ("https://api.openai.com/v1", "http://192.168.1.50:11434", "http://example.com:11434"):
            self.cli.expect_error(
                "PTT-ERR-PRIVACY-ENDPOINT",
                "coach",
                "configure",
                {"mode": "ollama_loopback", "endpoint": bad_url, "model_name": "llama3.2"},
            )

        # Spin up ephemeral 127.0.0.1 loopback server to verify prompt redaction & non-destructive draft storage
        _LoopbackOllamaStubHandler.captured_prompts.clear()
        server = http.server.HTTPServer(("127.0.0.1", 0), _LoopbackOllamaStubHandler)
        port = server.server_port
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            self.cli.call(
                "coach",
                "configure",
                {"mode": "ollama_loopback", "endpoint": f"http://127.0.0.1:{port}", "model_name": "local-test-model"},
            )
            redacted_draft = self.cli.call(
                "coach",
                "generate-draft",
                {
                    "horizon": "weekly",
                    "period_start": "2026-08-31",
                    "period_end": "2026-09-06",
                    "audience_scope": "redacted_export",
                },
            )["draft"]
            self.assertEqual(redacted_draft["badge"], "LOCAL_AI_DRAFT_UNREVIEWED")
            self.assertIn("PUBLIC_CACHE_OPTIMIZATION", _LoopbackOllamaStubHandler.captured_prompts[-1])
            self.assertNotIn("PRIVATE_BURNOUT_NOTE", _LoopbackOllamaStubHandler.captured_prompts[-1])

            personal_draft = self.cli.call(
                "coach",
                "generate-draft",
                {
                    "horizon": "weekly",
                    "period_start": "2026-08-31",
                    "period_end": "2026-09-06",
                    "audience_scope": "personal_coaching",
                },
            )["draft"]
            self.assertEqual(personal_draft["audience_scope"], "personal_coaching")
            self.assertIn("PRIVATE_BURNOUT_NOTE", _LoopbackOllamaStubHandler.captured_prompts[-1])
        finally:
            server.shutdown()
            server.server_close()

        # Verify canonical work entries were not mutated
        entries = self.cli.call("work", "list", {})["work_entries"]
        self.assertEqual({e["title"] for e in entries}, {"PUBLIC_CACHE_OPTIMIZATION", "PRIVATE_BURNOUT_NOTE"})

    @verifies_ac(
        "NFR-PTT-CORE-PERF-001-AC02",
        "NFR-PTT-CORE-PERF-001-AC03",
        "NFR-PTT-CORE-TEST-001-AC01",
    )
    def test_single_entry_write_and_5_year_25k_entry_year_end_rollup_latency_budget(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        cats = [c["id"] for c in init_data["categories"]]
        cycle = self.cli.call(
            "cycle", "upsert", {"label": "FY2026", "start_year": 2026, "start_month": 1, "is_active": True}
        )["cycle"]
        goal = self.cli.call(
            "goal", "create", {"cycle_id": cycle["id"], "title": "Scale benchmark", "goal_kind": "assigned"}
        )["goal"]

        # Single entry write latency (< 50ms budget for core DB write; allow subprocess spawn overhead check via reported elapsed_ms or wall bound)
        t0 = time.perf_counter()
        single_res = self.cli.call(
            "work",
            "log",
            {
                "title": "Single latency probe",
                "primary_category_id": cats[0],
                "duration_minutes": 30,
                "occurred_date": "2026-06-15",
                "goal_ids": [goal["id"]],
            },
        )
        elapsed_single_ms = single_res.get("elapsed_ms", (time.perf_counter() - t0) * 1000.0)
        self.assertLess(elapsed_single_ms, 50.0)

        # Seed 25,000 synthetic entries across 5 years (2022..2026) via batch-log
        batch_entries = []
        for idx in range(25000):
            yr = 2022 + (idx % 5)
            mo = (idx % 12) + 1
            dy = (idx % 28) + 1
            batch_entries.append(
                {
                    "title": f"Synthetic work item {idx}",
                    "primary_category_id": cats[idx % len(cats)],
                    "duration_minutes": 15 + (idx % 45),
                    "occurred_date": f"{yr:04d}-{mo:02d}-{dy:02d}",
                    "goal_ids": [goal["id"]] if (idx % 3 != 0 and yr == 2026) else [],
                }
            )
        batch_file = self.scratch_dir / "batch_25k.json"
        batch_file.write_text(json.dumps({"entries": batch_entries}), encoding="utf-8")
        self.cli.call("work", "batch-log", {"input_json_path": str(batch_file)})

        t_rollup = time.perf_counter()
        rollup_res = self.cli.call(
            "report",
            "summary",
            {"cycle_id": cycle["id"], "horizon": "year_end", "view_mode": "redacted_export"},
        )
        rollup_ms = rollup_res.get("elapsed_ms", (time.perf_counter() - t_rollup) * 1000.0)
        self.assertLess(rollup_ms, 500.0)
