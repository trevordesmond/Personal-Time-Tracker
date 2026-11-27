"""
Shared black-box SDET harness & acceptance-criteria traceability registry.

Zero application internals are imported here; all interaction happens via
subprocess execution of `--ptt-cli-bin` and direct inspection of SQLite / files.
"""

from __future__ import annotations

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from typing import Any, Callable

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
MANIFEST_PATH = REPO_ROOT / "okf-knowledge" / "sdet-contract" / "sdet-requirements-manifest.json"
DEFAULT_CLI_BIN = REPO_ROOT / "apps" / "macos-swiftui" / ".build" / "release" / "ptt-cli"

REGISTERED_AC_TESTS: dict[str, list[str]] = {}


def verifies_ac(*ac_ids: str) -> Callable[[Callable[..., Any]], Callable[..., Any]]:
    """Decorator registering a black-box test method against canonical SYR/NFR AC IDs."""

    def decorator(func: Callable[..., Any]) -> Callable[..., Any]:
        qual = f"{func.__module__}.{func.__qualname__}"
        for ac_id in ac_ids:
            REGISTERED_AC_TESTS.setdefault(ac_id, []).append(qual)
        setattr(func, "_verifies_acs", list(ac_ids))
        return func

    return decorator


def load_sdet_manifest() -> dict[str, Any]:
    return json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))


class PTTCliError(AssertionError):
    def __init__(self, returncode: int, envelope: dict[str, Any], stderr: str) -> None:
        self.returncode = returncode
        self.envelope = envelope
        self.stderr = stderr
        super().__init__(f"ptt-cli exited {returncode}: {json.dumps(envelope)} | stderr={stderr}")


class PTTCliClient:
    """Black-box subprocess client speaking the SYR-PTT-CORE-INT-001 JSON contract."""

    def __init__(self, cli_bin: Path, vault_dir: Path) -> None:
        self.cli_bin = cli_bin
        self.vault_dir = vault_dir

    def invoke_raw(
        self,
        domain: str,
        action: str,
        payload: dict[str, Any] | None = None,
        now_iso: str | None = None,
    ) -> tuple[int, dict[str, Any], str]:
        if not self.cli_bin.is_file():
            raise FileNotFoundError(
                f"Target ptt-cli binary does not exist at '{self.cli_bin}'. "
                "Expected RED state in Phase 5 prior to Phase 6 implementation."
            )
        cmd = [str(self.cli_bin), "--vault", str(self.vault_dir)]
        if now_iso:
            cmd.extend(["--now", now_iso])
        cmd.extend([domain, action])
        if payload is not None:
            cmd.extend(["--json", json.dumps(payload)])

        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
        stdout = proc.stdout.strip()
        try:
            envelope = json.loads(stdout) if stdout else {}
        except json.JSONDecodeError as exc:
            raise AssertionError(
                f"ptt-cli stdout was not valid JSON (rc={proc.returncode}): stdout={stdout!r} stderr={proc.stderr!r}"
            ) from exc
        return proc.returncode, envelope, proc.stderr

    def call(
        self,
        domain: str,
        action: str,
        payload: dict[str, Any] | None = None,
        now_iso: str | None = None,
    ) -> dict[str, Any]:
        rc, envelope, stderr = self.invoke_raw(domain, action, payload=payload, now_iso=now_iso)
        if rc != 0 or not envelope.get("ok"):
            raise PTTCliError(rc, envelope, stderr)
        return envelope["data"]

    def expect_error(
        self,
        expected_code: str,
        domain: str,
        action: str,
        payload: dict[str, Any] | None = None,
        now_iso: str | None = None,
    ) -> dict[str, Any]:
        rc, envelope, stderr = self.invoke_raw(domain, action, payload=payload, now_iso=now_iso)
        if rc == 0 or envelope.get("ok") is not False:
            raise AssertionError(
                f"Expected failure code {expected_code}, but got rc={rc}, envelope={envelope}, stderr={stderr}"
            )
        err = envelope.get("error", {})
        if err.get("code") != expected_code:
            raise AssertionError(f"Expected error code '{expected_code}', got '{err.get('code')}': {envelope}")
        return err


class SDETContractTestCase(unittest.TestCase):
    """Base test case provisioning an isolated temporary vault per test."""

    cli_bin: Path = Path(os.environ.get("PTT_CLI_BIN", str(DEFAULT_CLI_BIN)))

    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory(prefix="ptt_sdet_vault_")
        self.vault_dir = Path(self._tmp.name) / "vault"
        self.scratch_dir = Path(self._tmp.name) / "scratch"
        self.scratch_dir.mkdir(parents=True, exist_ok=True)
        self.cli = PTTCliClient(self.cli_bin, self.vault_dir)

    def tearDown(self) -> None:
        self._tmp.cleanup()
