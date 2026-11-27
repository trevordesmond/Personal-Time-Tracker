"""
Black-box SDET contract tests for Vault Schema, Attachments, JSON/CSV Interchange & CLI Envelope.
Covers:
  - SYR-PTT-CORE-DATA-001-AC01..04
  - SYR-PTT-CORE-INT-001-AC01..03
  - NFR-PTT-CORE-REL-001-AC01..02
"""

from __future__ import annotations

import csv
import hashlib
import sqlite3
from pathlib import Path

from conftest_harness import SDETContractTestCase, verifies_ac

REQUIRED_TABLES = {
    "schema_migrations",
    "performance_cycles",
    "categories",
    "unplanned_subtypes",
    "goals",
    "goal_revisions",
    "goal_milestones",
    "work_entries",
    "goal_evidence_links",
    "active_timer_state",
    "challenges",
    "challenge_links",
    "feedback_entries",
    "feedback_links",
    "attachments",
    "reflection_checkins",
    "ai_draft_suggestions",
}


class TestVaultAndInterchangeContract(SDETContractTestCase):
    @verifies_ac(
        "SYR-PTT-CORE-DATA-001-AC01",
        "SYR-PTT-CORE-DATA-001-AC02",
        "SYR-PTT-CORE-INT-001-AC01",
        "SYR-PTT-CORE-INT-001-AC02",
        "NFR-PTT-CORE-REL-001-AC01",
    )
    def test_vault_init_creates_wal_schema_and_seeds_defaults(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        db_path = self.vault_dir / "ptt-vault.sqlite"
        attach_dir = self.vault_dir / "attachments"
        self.assertTrue(db_path.is_file())
        self.assertTrue(attach_dir.is_dir())

        cat_names = {c["name"] for c in init_data["categories"]}
        self.assertEqual(cat_names, {"Meetings", "Project-Specific", "Technical", "Social/Community"})
        sub_names = {s["name"] for s in init_data["unplanned_subtypes"]}
        self.assertEqual(
            sub_names,
            {"Operational/KTLO", "Mentoring/Citizenship", "Ad-Hoc Interruption", "Administrative Overhead"},
        )

        with sqlite3.connect(db_path) as conn:
            journal_mode = conn.execute("PRAGMA journal_mode;").fetchone()[0].upper()
            self.assertEqual(journal_mode, "WAL")
            tables = {
                row[0]
                for row in conn.execute("SELECT name FROM sqlite_master WHERE type='table';").fetchall()
            }
            self.assertTrue(REQUIRED_TABLES.issubset(tables), f"Missing tables: {REQUIRED_TABLES - tables}")
            mig_count = conn.execute("SELECT COUNT(*) FROM schema_migrations;").fetchone()[0]
            self.assertGreaterEqual(mig_count, 1)

    @verifies_ac(
        "SYR-PTT-CORE-DATA-001-AC03",
        "SYR-PTT-CORE-INT-001-AC03",
        "NFR-PTT-CORE-REL-001-AC02",
    )
    def test_managed_attachment_sha256_copy_and_atomic_rollback_on_failure(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        tech_cat = next(c["id"] for c in init_data["categories"] if c["name"] == "Technical")

        sample_file = self.scratch_dir / "architecture diagram.png"
        payload_bytes = b"\x89PNG\r\n\x1a\nPTT-EVIDENCE-SAMPLE"
        sample_file.write_bytes(payload_bytes)
        expected_sha = hashlib.sha256(payload_bytes).hexdigest()

        # Verify failed validation rolls back staged attachment copy with 0 orphans
        self.cli.expect_error(
            "PTT-ERR-VALIDATION",
            "work",
            "log",
            {
                "title": "",
                "primary_category_id": tech_cat,
                "duration_minutes": 45,
                "occurred_date": "2026-05-10",
                "attachment_paths": [str(sample_file)],
            },
        )
        self.assertEqual(list((self.vault_dir / "attachments").iterdir()), [])

        # Valid attachment ingestion copies into vault and survives original source deletion
        res = self.cli.call(
            "work",
            "log",
            {
                "title": "Designed edge caching topology",
                "primary_category_id": tech_cat,
                "duration_minutes": 60,
                "occurred_date": "2026-05-10",
                "attachment_paths": [str(sample_file)],
            },
        )
        sample_file.unlink()
        attachments = res["work_entry"]["attachments"]
        self.assertEqual(len(attachments), 1)
        self.assertEqual(attachments[0]["sha256_hex"], expected_sha)
        copied_path = self.vault_dir / attachments[0]["vault_rel_path"]
        self.assertTrue(copied_path.is_file())
        self.assertIn(expected_sha[:16], copied_path.name)
        self.assertEqual(copied_path.read_bytes(), payload_bytes)

    @verifies_ac("SYR-PTT-CORE-DATA-001-AC04")
    def test_portable_json_backup_restore_and_csv_export_roundtrip(self) -> None:
        init_data = self.cli.call("vault", "init", {})
        proj_cat = next(c["id"] for c in init_data["categories"] if c["name"] == "Project-Specific")
        cycle = self.cli.call(
            "cycle", "upsert", {"label": "FY2026", "start_year": 2026, "start_month": 4, "is_active": True}
        )["cycle"]
        goal = self.cli.call(
            "goal",
            "create",
            {"cycle_id": cycle["id"], "title": "Ship v1 desktop tracker", "goal_kind": "assigned"},
        )["goal"]

        doc_file = self.scratch_dir / "spec.md"
        doc_file.write_text("# Evidence Spec\n", encoding="utf-8")

        self.cli.call(
            "work",
            "log",
            {
                "title": "Implemented vault backup schema",
                "primary_category_id": proj_cat,
                "duration_minutes": 120,
                "occurred_date": "2026-05-12",
                "goal_ids": [goal["id"]],
                "attachment_paths": [str(doc_file)],
            },
        )
        self.cli.call(
            "challenge",
            "log",
            {"title": "CI runner outage", "dimension": "technical", "occurred_date": "2026-05-12", "blocked_minutes": 30},
        )
        self.cli.call(
            "feedback",
            "log",
            {
                "source_name": "Alex Rivera",
                "source_role": "manager",
                "received_date": "2026-05-13",
                "notes_md": "Clear architectural decomposition.",
                "links": [{"target_type": "goal", "target_id": goal["id"]}],
            },
        )

        backup_dir = self.scratch_dir / "backup_bundle"
        backup_res = self.cli.call("vault", "backup", {"output_dir": str(backup_dir)})
        self.assertTrue(Path(backup_res["backup_json_path"]).is_file())

        csv_dir = self.scratch_dir / "csv_out"
        csv_res = self.cli.call("vault", "export-csv", {"output_dir": str(csv_dir)})
        for key in ("work_entries", "goals", "challenges", "feedback_entries"):
            csv_file = Path(csv_res["files"][key])
            self.assertTrue(csv_file.is_file())
            with csv_file.open(encoding="utf-8", newline="") as f:
                rows = list(csv.DictReader(f))
                self.assertGreaterEqual(len(rows), 1)

        # Restore into a brand-new vault directory and verify full parity
        restored_vault = self.scratch_dir / "restored_vault"
        restored_cli = type(self.cli)(self.cli_bin, restored_vault)
        restore_res = restored_cli.call("vault", "restore", {"input_dir": str(backup_dir)})
        self.assertEqual(restore_res["verified_attachments"], 1)

        entries = restored_cli.call("work", "list", {})["work_entries"]
        self.assertEqual(len(entries), 1)
        self.assertEqual(entries[0]["goal_ids"], [goal["id"]])
        self.assertEqual(entries[0]["duration_minutes"], 120)
