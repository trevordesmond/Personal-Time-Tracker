#!/usr/bin/env python3
"""
Stack-Agnostic Black-Box SDET Contract Runner & AC Coverage Auditor.

Modes:
  1. `--audit-coverage`: Verifies 100% of non-UIUX `SYR` acceptance criteria in
     `sdet-requirements-manifest.json` are mapped to `@verifies_ac` test methods.
  2. Default execution: Runs the full `unittest` black-box suite against `--ptt-cli-bin`
     and writes `okf-knowledge/evidence/latest-sdet-report.json`.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import sys
import unittest
from pathlib import Path
from typing import Any

THIS_DIR = Path(__file__).resolve().parent
REPO_ROOT = THIS_DIR.parent.parent
sys.path.insert(0, str(THIS_DIR))

from conftest_harness import (  # noqa: E402
    DEFAULT_CLI_BIN,
    REGISTERED_AC_TESTS,
    SDETContractTestCase,
    load_sdet_manifest,
)

SDET_REPORT_FILE = REPO_ROOT / "okf-knowledge" / "evidence" / "latest-sdet-report.json"


def discover_tests() -> unittest.TestSuite:
    loader = unittest.TestLoader()
    return loader.discover(start_dir=str(THIS_DIR), pattern="test_*.py")


def audit_manifest_ac_coverage() -> dict[str, Any]:
    discover_tests()
    manifest = load_sdet_manifest()
    required_domain_acs: list[str] = []
    uiux_acs: list[str] = []

    for req in manifest.get("verifiable_requirements", []):
        if req.get("layer") == "SYR":
            for ac in req.get("acceptance_criteria", []):
                if req.get("type") == "UIUX":
                    uiux_acs.append(ac["id"])
                else:
                    required_domain_acs.append(ac["id"])

    covered_domain_acs = [ac for ac in required_domain_acs if ac in REGISTERED_AC_TESTS]
    missing_domain_acs = [ac for ac in required_domain_acs if ac not in REGISTERED_AC_TESTS]

    return {
        "required_domain_syr_acs": len(required_domain_acs),
        "covered_domain_syr_acs": len(covered_domain_acs),
        "coverage_pct": round(100.0 * len(covered_domain_acs) / max(1, len(required_domain_acs)), 2),
        "missing_domain_syr_acs": missing_domain_acs,
        "uiux_syr_acs_delegated_to_ui_suite": uiux_acs,
        "total_registered_ac_links": len(REGISTERED_AC_TESTS),
        "passed": len(missing_domain_acs) == 0,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Run PTT Stack-Agnostic Black-Box SDET Contract Suite")
    parser.add_argument(
        "--ptt-cli-bin",
        type=Path,
        default=DEFAULT_CLI_BIN,
        help="Path to target stack's ptt-cli executable",
    )
    parser.add_argument(
        "--audit-coverage",
        action="store_true",
        help="Verify full (100%%) domain SYR AC coverage against sdet-requirements-manifest.json without running binary",
    )
    args = parser.parse_args()

    coverage = audit_manifest_ac_coverage()
    if args.audit_coverage:
        print("=" * 80)
        print("PTT SDET CONTRACT — MANIFEST ACCEPTANCE-CRITERIA COVERAGE AUDIT")
        print("=" * 80)
        print(
            f"Domain SYR AC Coverage : {coverage['covered_domain_syr_acs']} / "
            f"{coverage['required_domain_syr_acs']} ({coverage['coverage_pct']}%)"
        )
        print(f"Total Registered ACs   : {coverage['total_registered_ac_links']} (SYR + NFR)")
        print(f"Missing Domain SYR ACs : {coverage['missing_domain_syr_acs']}")
        print("=" * 80)
        return 0 if coverage["passed"] else 2

    cli_bin = args.ptt_cli_bin.resolve()
    os.environ["PTT_CLI_BIN"] = str(cli_bin)
    SDETContractTestCase.cli_bin = cli_bin

    if not cli_bin.is_file():
        report = {
            "timestamp": dt.datetime.now(dt.timezone.utc).isoformat(),
            "target_cli_bin": str(cli_bin),
            "tdd_state": "RED",
            "reason": "PTT_CLI_BINARY_MISSING",
            "message": f"Target binary '{cli_bin}' has not been built yet (expected RED state in Phase 5 prior to Phase 6).",
            "coverage_audit": coverage,
        }
        SDET_REPORT_FILE.parent.mkdir(parents=True, exist_ok=True)
        SDET_REPORT_FILE.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        print("=" * 80)
        print("PTT BLACK-BOX SDET CONTRACT EXECUTION — TDD STATE: RED")
        print("=" * 80)
        print(f"Target Binary          : {cli_bin} (NOT BUILT YET)")
        print(
            f"Manifest AC Coverage   : {coverage['covered_domain_syr_acs']}/{coverage['required_domain_syr_acs']} "
            f"({coverage['coverage_pct']}%) ready to verify"
        )
        print(f"Evidence Written       : {SDET_REPORT_FILE.relative_to(REPO_ROOT)}")
        print("=" * 80)
        return 1

    suite = discover_tests()
    runner = unittest.TextTestRunner(verbosity=2)
    result = runner.run(suite)
    passed = result.wasSuccessful() and coverage["passed"]

    report = {
        "timestamp": dt.datetime.now(dt.timezone.utc).isoformat(),
        "target_cli_bin": str(cli_bin),
        "tdd_state": "GREEN" if passed else "RED",
        "tests_run": result.testsRun,
        "failures": len(result.failures),
        "errors": len(result.errors),
        "coverage_audit": coverage,
    }
    SDET_REPORT_FILE.parent.mkdir(parents=True, exist_ok=True)
    SDET_REPORT_FILE.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
