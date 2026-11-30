#!/usr/bin/env python3
"""
Personal Time Tracker (PTT) — AI-SDLC Deterministic Gate, Traceability & SDET Manifest Runner.

Performs:
1. Nomenclature v2 ID validation (<PREFIX>-<PRODUCT>-<FEATURE>-<TYPE>-<NUMBER>)
2. Bidirectional upstream/downstream traceability validation across BRQ <-> SRQ <-> CAP <-> SYR
3. ADR-002 Control-Plane Stack-Isolation Lint (blocks UI/stack framework leakage in requirements)
4. Clarification Ledger parsing (open / provisional / approved) & Gate 1/1b/2 Readiness evaluation
5. Authoritative SDET Requirements Manifest compilation -> okf-knowledge/sdet-contract/sdet-requirements-manifest.json
"""

from __future__ import annotations

import argparse
import datetime as dt
import fnmatch
import json
import re
import sys
from pathlib import Path
from typing import Any

import yaml

ROOT = Path(__file__).resolve().parent.parent
OKF_DIR = ROOT / "okf-knowledge"
NOMENCLATURE_FILE = OKF_DIR / "governance" / "nomenclature-registry.yml"
LEDGER_FILE = OKF_DIR / "governance" / "clarification-ledger.md"
SDET_MANIFEST_FILE = OKF_DIR / "sdet-contract" / "sdet-requirements-manifest.json"
GATE_REPORT_FILE = OKF_DIR / "evidence" / "latest-gate-report.json"
SDET_REPORT_FILE = OKF_DIR / "evidence" / "latest-sdet-report.json"
RECONCILIATION_MATRIX_FILE = OKF_DIR / "evidence" / "release-reconciliation-matrix.json"

REQ_ID_PATTERN = re.compile(r"^(BRQ|SRQ|CAP|SYR|NFR)-([A-Z0-9]+)-([A-Z0-9]+)-([A-Z0-9]+)-(\d{3})$")
AC_ID_SCAN_PATTERN = re.compile(r"\b(?:SYR|NFR)-[A-Z0-9]+-[A-Z0-9]+-[A-Z0-9]+-\d{3}-AC\d{2}\b")
FORBIDDEN_STACK_TERMS = re.compile(
    r"\b(SwiftUI|MenuBarExtra|SwiftData|AppKit|XCTest|Electron|Tauri|React|Redux|Tailwind)\b",
    flags=re.IGNORECASE,
)


def parse_frontmatter_and_body(md_path: Path) -> tuple[dict[str, Any], str]:
    text = md_path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        return {}, text
    parts = text.split("---\n", 2)
    if len(parts) < 3:
        return {}, text
    return yaml.safe_load(parts[1]) or {}, parts[2]


def parse_clarification_ledger(md_path: Path) -> list[dict[str, Any]]:
    text = md_path.read_text(encoding="utf-8")
    yaml_blocks = re.findall(r"```yaml\n(.*?)```", text, flags=re.DOTALL)
    items: list[dict[str, Any]] = []
    for block in yaml_blocks:
        data = yaml.safe_load(block) or {}
        if "clarifications" in data:
            items.extend(data["clarifications"])
    return items


def load_requirements(okf_dir: Path) -> dict[str, dict[str, Any]]:
    reqs: dict[str, dict[str, Any]] = {}
    for md_file in sorted((okf_dir / "requirements").rglob("*.md")):
        fm, body = parse_frontmatter_and_body(md_file)
        if fm.get("document_type") == "requirement" and "id" in fm:
            fm["_file"] = str(md_file.relative_to(ROOT))
            fm["_body"] = body
            reqs[fm["id"]] = fm
    return reqs


def load_adrs(okf_dir: Path) -> dict[str, dict[str, Any]]:
    adrs: dict[str, dict[str, Any]] = {}
    for md_file in sorted((okf_dir / "adr").glob("*.md")):
        fm, _ = parse_frontmatter_and_body(md_file)
        if fm.get("document_type") == "adr" and "adr_id" in fm:
            fm["_file"] = str(md_file.relative_to(ROOT))
            adrs[fm["adr_id"]] = fm
    return adrs


def load_tasks(okf_dir: Path) -> dict[str, dict[str, Any]]:
    tasks: dict[str, dict[str, Any]] = {}
    for md_file in sorted((okf_dir / "tasks").glob("*.md")):
        fm, _ = parse_frontmatter_and_body(md_file)
        if fm.get("document_type") == "task_packet" and "task_id" in fm:
            fm["_file"] = str(md_file.relative_to(ROOT))
            tasks[fm["task_id"]] = fm
    return tasks


def validate_nomenclature_and_links(
    reqs: dict[str, dict[str, Any]], registry: dict[str, Any]
) -> list[dict[str, Any]]:
    findings: list[dict[str, Any]] = []
    layers = registry.get("layers", {})
    products = registry.get("products", {})
    features = registry.get("features", {})

    for req_id, req in reqs.items():
        match = REQ_ID_PATTERN.match(req_id)
        if not match:
            findings.append(
                {
                    "check": "NOMENCLATURE_V2_FORMAT",
                    "severity": "ERROR",
                    "artifact": req_id,
                    "message": f"Invalid ID '{req_id}'. Expected <PREFIX>-<PRODUCT>-<FEATURE>-<TYPE>-<NUMBER>.",
                }
            )
            continue
        prefix, product, feature, rtype, _num = match.groups()
        if product not in products:
            findings.append(
                {
                    "check": "NOMENCLATURE_PRODUCT_CODE",
                    "severity": "ERROR",
                    "artifact": req_id,
                    "message": f"Product '{product}' not registered in nomenclature-registry.yml.",
                }
            )
        if feature not in features:
            findings.append(
                {
                    "check": "NOMENCLATURE_FEATURE_CODE",
                    "severity": "ERROR",
                    "artifact": req_id,
                    "message": f"Feature '{feature}' not registered in nomenclature-registry.yml.",
                }
            )
        allowed_types = layers.get(prefix, {}).get("allowed_types", [])
        if rtype not in allowed_types:
            findings.append(
                {
                    "check": "NOMENCLATURE_TYPE_CODE",
                    "severity": "ERROR",
                    "artifact": req_id,
                    "message": f"Type '{rtype}' not in allowed types {allowed_types} for layer '{prefix}'.",
                }
            )

        for down_id in req.get("downstream", []):
            if down_id not in reqs:
                findings.append(
                    {
                        "check": "TRACEABILITY_MISSING_TARGET",
                        "severity": "ERROR",
                        "artifact": req_id,
                        "message": f"Downstream target '{down_id}' does not exist.",
                    }
                )
            elif req_id not in reqs[down_id].get("upstream", []):
                findings.append(
                    {
                        "check": "TRACEABILITY_ASYMMETRIC_LINK",
                        "severity": "ERROR",
                        "artifact": req_id,
                        "message": f"Downstream '{down_id}' does not list '{req_id}' in upstream.",
                    }
                )

        for up_id in req.get("upstream", []):
            if up_id not in reqs:
                findings.append(
                    {
                        "check": "TRACEABILITY_MISSING_TARGET",
                        "severity": "ERROR",
                        "artifact": req_id,
                        "message": f"Upstream target '{up_id}' does not exist.",
                    }
                )
            elif req_id not in reqs[up_id].get("downstream", []):
                findings.append(
                    {
                        "check": "TRACEABILITY_ASYMMETRIC_LINK",
                        "severity": "ERROR",
                        "artifact": req_id,
                        "message": f"Upstream '{up_id}' does not list '{req_id}' in downstream.",
                    }
                )

        for nfr_id in req.get("constrained_by", []):
            if nfr_id not in reqs:
                findings.append(
                    {
                        "check": "TRACEABILITY_MISSING_TARGET",
                        "severity": "ERROR",
                        "artifact": req_id,
                        "message": f"Constraining NFR '{nfr_id}' does not exist.",
                    }
                )
            elif req_id not in reqs[nfr_id].get("constrains", []):
                findings.append(
                    {
                        "check": "TRACEABILITY_ASYMMETRIC_CONSTRAINT",
                        "severity": "ERROR",
                        "artifact": req_id,
                        "message": f"NFR '{nfr_id}' does not list '{req_id}' in constrains.",
                    }
                )

        for target_id in req.get("constrains", []):
            if target_id not in reqs:
                findings.append(
                    {
                        "check": "TRACEABILITY_MISSING_TARGET",
                        "severity": "ERROR",
                        "artifact": req_id,
                        "message": f"Constrained target '{target_id}' does not exist.",
                    }
                )
            elif req_id not in reqs[target_id].get("constrained_by", []):
                findings.append(
                    {
                        "check": "TRACEABILITY_ASYMMETRIC_CONSTRAINT",
                        "severity": "ERROR",
                        "artifact": req_id,
                        "message": f"Constrained target '{target_id}' does not list '{req_id}' in constrained_by.",
                    }
                )

        # ADR-002 stack-isolation check (strip wiki/markdown link targets before scanning prose)
        prose_parts = [req.get("title", "")] + [
            ac.get("statement", "") for ac in req.get("acceptance_criteria", [])
        ]
        body_clean = re.sub(r"\[\[[^\]|]+\|", "[[", req.get("_body", ""))
        body_clean = re.sub(r"\]\([^)]+\)", "]()", body_clean)
        prose_parts.append(body_clean)
        leak_match = FORBIDDEN_STACK_TERMS.search("\n".join(prose_parts))
        if leak_match:
            findings.append(
                {
                    "check": "ADR_002_STACK_ISOLATION",
                    "severity": "ERROR",
                    "artifact": req_id,
                    "message": f"Stack-specific term '{leak_match.group(0)}' leaked into canonical requirement.",
                }
            )

    return findings


def evaluate_readiness_gate(
    reqs: dict[str, dict[str, Any]],
    tasks: dict[str, dict[str, Any]],
    clarifications: list[dict[str, Any]],
    strict_provisional: bool = True,
) -> dict[str, Any]:
    q_map = {q["id"]: q for q in clarifications}
    blocked_requirements: list[dict[str, Any]] = []
    blocked_tasks: list[dict[str, Any]] = []

    for req_id, req in reqs.items():
        linked_qs = req.get("linked_questions", [])
        open_qs = [qid for qid in linked_qs if q_map.get(qid, {}).get("status") == "open"]
        prov_qs = [qid for qid in linked_qs if q_map.get(qid, {}).get("status") == "provisional"]
        if open_qs or (strict_provisional and prov_qs):
            blocked_requirements.append(
                {
                    "requirement_id": req_id,
                    "title": req.get("title"),
                    "status": req.get("status"),
                    "open_questions": open_qs,
                    "provisional_questions": prov_qs,
                }
            )

    for task_id, task in tasks.items():
        blocking_qs = task.get("blocking_questions", [])
        open_qs = [qid for qid in blocking_qs if q_map.get(qid, {}).get("status") == "open"]
        prov_qs = [qid for qid in blocking_qs if q_map.get(qid, {}).get("status") == "provisional"]
        if open_qs or (strict_provisional and prov_qs):
            blocked_tasks.append(
                {
                    "task_id": task_id,
                    "title": task.get("title"),
                    "target_repo": task.get("target_repo"),
                    "open_blockers": [
                        {
                            "id": qid,
                            "owner": q_map[qid]["owner"],
                            "question": q_map[qid]["question"],
                        }
                        for qid in open_qs
                    ],
                    "provisional_blockers": prov_qs,
                }
            )

    gate_passed = len(blocked_tasks) == 0 and len(blocked_requirements) == 0
    return {
        "gate": "GATE_1_AND_1B_INTENT_READINESS",
        "passed": gate_passed,
        "summary": (
            "PASS: All linked questions approved; control plane ready for downstream elaboration / task dispatch."
            if gate_passed
            else f"FAIL-CLOSED: {len(blocked_tasks)} task packet(s) and {len(blocked_requirements)} requirement(s) have unresolved Open/Provisional questions."
        ),
        "blocked_requirements": blocked_requirements,
        "blocked_tasks": blocked_tasks,
    }


def generate_sdet_manifest(
    reqs: dict[str, dict[str, Any]],
    clarifications: list[dict[str, Any]],
) -> dict[str, Any]:
    q_map = {q["id"]: q for q in clarifications}
    verifiable_specs: list[dict[str, Any]] = []

    for req_id, req in reqs.items():
        if req.get("layer") not in ("CAP", "SYR", "NFR"):
            continue
        linked_qs = req.get("linked_questions", [])
        q_statuses = {qid: q_map.get(qid, {}).get("status", "unknown") for qid in linked_qs}
        verifiable_specs.append(
            {
                "id": req_id,
                "layer": req.get("layer"),
                "feature": req.get("feature"),
                "type": req.get("type"),
                "title": req.get("title"),
                "status": req.get("status"),
                "owner": req.get("owner"),
                "source_file": req.get("_file"),
                "upstream": req.get("upstream", []),
                "downstream": req.get("downstream", []),
                "constrained_by": req.get("constrained_by", []),
                "constrains": req.get("constrains", []),
                "linked_adrs": req.get("linked_adrs", []),
                "parameters": req.get("parameters", {}),
                "clarification_states": q_statuses,
                "ready_for_automated_signoff": all(s == "approved" for s in q_statuses.values()),
                "acceptance_criteria": req.get("acceptance_criteria", []),
            }
        )

    manifest = {
        "schema_version": "2.0",
        "generated_at": dt.datetime.now(dt.timezone.utc).isoformat(),
        "governing_adrs": ["ADR-002", "ADR-003", "ADR-004", "ADR-005"],
        "product_code": "PTT",
        "implementation_agnostic": True,
        "supported_targets": [
            "apps/macos-swiftui (Primary Target Stack #1 — Native Swift & SwiftUI)",
            "apps/macos-electron (Optional Multi-Stack Parity Target — Electron + TypeScript/React)",
            "apps/macos-tauri (Optional Multi-Stack Parity Target — Tauri v2 + Rust)",
        ],
        "verifiable_requirements": verifiable_specs,
    }
    SDET_MANIFEST_FILE.parent.mkdir(parents=True, exist_ok=True)
    SDET_MANIFEST_FILE.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    return manifest


def _task_ancestors(task_id: str, tasks: dict[str, dict[str, Any]]) -> set[str]:
    visited: set[str] = set()
    stack = list(tasks.get(task_id, {}).get("depends_on_tasks", []))
    while stack:
        cur = stack.pop()
        if cur not in visited:
            visited.add(cur)
            stack.extend(tasks.get(cur, {}).get("depends_on_tasks", []))
    return visited


def _glob_prefixes_overlap(pat_a: str, pat_b: str) -> bool:
    norm_a = pat_a.removesuffix("/**").rstrip("/")
    norm_b = pat_b.removesuffix("/**").rstrip("/")
    if norm_a == norm_b:
        return True
    if pat_a.endswith("/**") and norm_b.startswith(norm_a + "/"):
        return True
    if pat_b.endswith("/**") and norm_a.startswith(norm_b + "/"):
        return True
    return False


def evaluate_gate2_tasks_and_sdet(
    reqs: dict[str, dict[str, Any]],
    adrs: dict[str, dict[str, Any]],
    tasks: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    findings: list[dict[str, Any]] = []
    required_prohibited = {"okf-knowledge/**", "tests/sdet-contract/**", "tools/**"}

    for tid, task in sorted(tasks.items()):
        for rid in task.get("linked_requirements", []):
            if rid not in reqs:
                findings.append(
                    {
                        "check": "GATE2_TASK_REQ_REF",
                        "artifact": tid,
                        "message": f"Unknown linked requirement '{rid}'.",
                    }
                )
        for aid in task.get("linked_adrs", []):
            if aid not in adrs:
                findings.append(
                    {
                        "check": "GATE2_TASK_ADR_REF",
                        "artifact": tid,
                        "message": f"Unknown linked ADR '{aid}'.",
                    }
                )
        for dep in task.get("depends_on_tasks", []):
            if dep not in tasks:
                findings.append(
                    {
                        "check": "GATE2_TASK_DEP_REF",
                        "artifact": tid,
                        "message": f"Unknown dependency task '{dep}'.",
                    }
                )
        if not task.get("writable_paths"):
            findings.append(
                {
                    "check": "GATE2_WRITABLE_PATHS",
                    "artifact": tid,
                    "message": "Task packet must declare non-empty writable_paths.",
                }
            )
        prohibited = set(task.get("prohibited_paths", []))
        missing_prohib = required_prohibited - prohibited
        if missing_prohib:
            findings.append(
                {
                    "check": "GATE2_PROHIBITED_PATHS",
                    "artifact": tid,
                    "message": f"Task missing required protected prohibited_paths: {sorted(missing_prohib)}.",
                }
            )

    # Parallel task disjointness check
    tids = sorted(tasks.keys())
    for idx, t_a in enumerate(tids):
        anc_a = _task_ancestors(t_a, tasks)
        for t_b in tids[idx + 1 :]:
            anc_b = _task_ancestors(t_b, tasks)
            if t_a in anc_b or t_b in anc_a:
                continue  # Sequentially ordered via dependency DAG
            for wa in tasks[t_a].get("writable_paths", []):
                for wb in tasks[t_b].get("writable_paths", []):
                    if _glob_prefixes_overlap(wa, wb):
                        findings.append(
                            {
                                "check": "GATE2_PARALLEL_WRITE_COLLISION",
                                "artifact": f"{t_a}<->{t_b}",
                                "message": f"Concurrent tasks have overlapping writable_paths: '{wa}' vs '{wb}'.",
                            }
                        )

    # Verify SDET black-box suite AC coverage if tests/sdet-contract exists
    sdet_coverage: dict[str, Any] = {}
    sdet_dir = ROOT / "tests" / "sdet-contract"
    if (sdet_dir / "run_sdet_contract.py").is_file():
        sys.path.insert(0, str(sdet_dir))
        import run_sdet_contract as sdet_runner  # type: ignore

        sdet_coverage = sdet_runner.audit_manifest_ac_coverage()
        if not sdet_coverage.get("passed", False):
            findings.append(
                {
                    "check": "GATE2_SDET_AC_COVERAGE",
                    "artifact": "tests/sdet-contract",
                    "message": f"Missing domain SYR AC tests: {sdet_coverage.get('missing_domain_syr_acs')}",
                }
            )

    passed = len(findings) == 0
    return {
        "gate": "GATE_2_TASK_BOUNDARIES_AND_SDET_CONTRACT",
        "passed": passed,
        "summary": (
            f"PASS: {len(tasks)} bounded task packet(s) verified (disjoint parallel writes + protected control plane); "
            f"SDET domain SYR AC coverage = {sdet_coverage.get('coverage_pct', 0)}%."
            if passed
            else f"FAIL-CLOSED: {len(findings)} Gate 2 violation(s) detected."
        ),
        "findings": findings,
        "sdet_coverage": sdet_coverage,
    }


def _match_task_glob(rel_path: str, pat: str) -> bool:
    if pat.endswith("/**"):
        prefix = pat[:-3]
        return rel_path == prefix or rel_path.startswith(prefix + "/")
    return fnmatch.fnmatch(rel_path, pat)


def _scan_swift_test_ac_mappings(swift_tests_dir: Path) -> dict[str, list[str]]:
    mappings: dict[str, list[str]] = {}
    if not swift_tests_dir.is_dir():
        return mappings

    test_attr_re = re.compile(
        r'@Test\(\s*"([^"]+)"\s*\)\s*(?:@\w+\s*)*(?:public\s+|internal\s+|private\s+)?func\s+([A-Za-z0-9_]+)',
        flags=re.MULTILINE,
    )
    for swift_file in sorted(swift_tests_dir.rglob("*.swift")):
        rel_file = str(swift_file.relative_to(ROOT))
        content = swift_file.read_text(encoding="utf-8")
        for match in test_attr_re.finditer(content):
            label, func_name = match.group(1), match.group(2)
            for ac_id in AC_ID_SCAN_PATTERN.findall(label):
                ref = f"{rel_file}::{func_name}"
                if ref not in mappings.setdefault(ac_id, []):
                    mappings[ac_id].append(ref)
    return mappings


def evaluate_gate3_end_to_end_reconciliation(
    reqs: dict[str, dict[str, Any]],
    adrs: dict[str, dict[str, Any]],
    tasks: dict[str, dict[str, Any]],
    target_stack_root: str = "apps/macos-swiftui",
) -> dict[str, Any]:
    findings: list[dict[str, Any]] = []

    # 1. Verify requirement & ADR approval states + vertical layer connectivity (zero orphans)
    for rid, req in sorted(reqs.items()):
        layer = req.get("layer")
        if req.get("status") != "approved":
            findings.append(
                {
                    "check": "GATE3_REQ_APPROVED",
                    "artifact": rid,
                    "message": f"Requirement status is '{req.get('status')}', expected 'approved'.",
                }
            )
        if layer == "BRQ" and not req.get("downstream"):
            findings.append(
                {"check": "GATE3_ORPHAN_BRQ", "artifact": rid, "message": "BRQ has no downstream SRQ links."}
            )
        elif layer == "SRQ" and (not req.get("upstream") or not req.get("downstream")):
            findings.append(
                {"check": "GATE3_ORPHAN_SRQ", "artifact": rid, "message": "SRQ missing upstream BRQ or downstream CAP."}
            )
        elif layer == "CAP" and (not req.get("upstream") or not req.get("downstream")):
            findings.append(
                {"check": "GATE3_ORPHAN_CAP", "artifact": rid, "message": "CAP missing upstream SRQ or downstream SYR."}
            )
        elif layer == "SYR" and not req.get("upstream"):
            findings.append(
                {"check": "GATE3_ORPHAN_SYR", "artifact": rid, "message": "SYR has no upstream CAP link."}
            )
        elif layer == "NFR" and not req.get("constrains"):
            findings.append(
                {"check": "GATE3_ORPHAN_NFR", "artifact": rid, "message": "NFR constrains zero CAP/SYR artifacts."}
            )

    for aid, adr in sorted(adrs.items()):
        if adr.get("status") != "Accepted":
            findings.append(
                {
                    "check": "GATE3_ADR_ACCEPTED",
                    "artifact": aid,
                    "message": f"ADR status is '{adr.get('status')}', expected 'Accepted'.",
                }
            )

    # 2. Reconcile TASK completion, SYR/NFR -> TASK coverage, and TASK -> CODE/TEST boundary ownership
    stack_dir = ROOT / target_stack_root
    tracked_stack_files: list[str] = []
    if stack_dir.is_dir():
        candidates: list[Path] = []
        pkg_swift = stack_dir / "Package.swift"
        if pkg_swift.is_file():
            candidates.append(pkg_swift)
        for sub in ("Sources", "Tests"):
            sub_dir = stack_dir / sub
            if sub_dir.is_dir():
                candidates.extend(p for p in sorted(sub_dir.rglob("*")) if p.is_file())
        tracked_stack_files = sorted(str(p.relative_to(ROOT)) for p in candidates)

    req_to_tasks: dict[str, list[str]] = {}
    task_inventory: dict[str, dict[str, Any]] = {}

    for tid, task in sorted(tasks.items()):
        if task.get("status") != "completed":
            findings.append(
                {
                    "check": "GATE3_TASK_COMPLETED",
                    "artifact": tid,
                    "message": f"Task status is '{task.get('status')}', expected 'completed'.",
                }
            )
        for rid in task.get("linked_requirements", []):
            req_to_tasks.setdefault(rid, []).append(tid)

        owned_code: list[str] = []
        owned_tests: list[str] = []
        for pat in task.get("writable_paths", []):
            matched = [f for f in tracked_stack_files if _match_task_glob(f, pat)]
            if not matched:
                findings.append(
                    {
                        "check": "GATE3_EMPTY_WRITABLE_PATH",
                        "artifact": tid,
                        "message": f"Declared writable_path '{pat}' matched 0 files on disk.",
                    }
                )
            for mf in matched:
                if "/Tests/" in mf:
                    if mf not in owned_tests:
                        owned_tests.append(mf)
                else:
                    if mf not in owned_code:
                        owned_code.append(mf)

        task_inventory[tid] = {
            "title": task.get("title"),
            "status": task.get("status"),
            "linked_requirements": task.get("linked_requirements", []),
            "linked_adrs": task.get("linked_adrs", []),
            "code_files": owned_code,
            "test_files": owned_tests,
        }

    # Verify zero untracked / unauthorized files inside target stack
    unowned_files: list[str] = []
    for f in tracked_stack_files:
        owners = [
            tid
            for tid, task in tasks.items()
            if any(_match_task_glob(f, pat) for pat in task.get("writable_paths", []))
        ]
        if not owners:
            unowned_files.append(f)
            findings.append(
                {
                    "check": "GATE3_UNOWNED_CODE_DRIFT",
                    "artifact": f,
                    "message": "Stack source/test file is not governed by any TASK-#### writable_paths boundary.",
                }
            )

    for rid, req in sorted(reqs.items()):
        if req.get("layer") in ("SYR", "NFR") and not req_to_tasks.get(rid):
            findings.append(
                {
                    "check": "GATE3_UNIMPLEMENTED_REQ",
                    "artifact": rid,
                    "message": f"{req.get('layer')} requirement is not linked to any TASK-#### packet.",
                }
            )

    # 3. Reconcile 100% SYR + NFR Acceptance Criteria -> Automated Tests (Black-Box SDET + Swift UI/Core)
    sdet_ac_map: dict[str, list[str]] = {}
    sdet_dir = ROOT / "tests" / "sdet-contract"
    if (sdet_dir / "run_sdet_contract.py").is_file():
        if str(sdet_dir) not in sys.path:
            sys.path.insert(0, str(sdet_dir))
        import conftest_harness  # type: ignore
        import run_sdet_contract as sdet_runner  # type: ignore

        sdet_runner.discover_tests()
        sdet_ac_map = {
            k: [f"tests/sdet-contract/{v_item}" for v_item in v]
            for k, v in conftest_harness.REGISTERED_AC_TESTS.items()
        }

    swift_ac_map = _scan_swift_test_ac_mappings(stack_dir / "Tests")

    verifiable_ac_matrix: list[dict[str, Any]] = []
    uncovered_acs: list[str] = []
    syr_ac_total = 0
    syr_ac_covered = 0
    nfr_ac_total = 0
    nfr_ac_covered = 0

    for rid, req in sorted(reqs.items()):
        layer = req.get("layer")
        if layer not in ("SYR", "NFR"):
            continue
        implementing_tasks = req_to_tasks.get(rid, [])
        impl_code = sorted(
            {cf for tid in implementing_tasks for cf in task_inventory.get(tid, {}).get("code_files", [])}
        )
        for ac in req.get("acceptance_criteria", []):
            ac_id = ac["id"]
            tests_covering = sdet_ac_map.get(ac_id, []) + swift_ac_map.get(ac_id, [])
            if layer == "SYR":
                syr_ac_total += 1
                if tests_covering:
                    syr_ac_covered += 1
            else:
                nfr_ac_total += 1
                if tests_covering:
                    nfr_ac_covered += 1

            if not tests_covering:
                uncovered_acs.append(ac_id)
                findings.append(
                    {
                        "check": "GATE3_UNVERIFIED_AC",
                        "artifact": ac_id,
                        "message": f"Acceptance criterion '{ac_id}' has 0 automated test mappings across SDET and UI suites.",
                    }
                )

            verifiable_ac_matrix.append(
                {
                    "ac_id": ac_id,
                    "requirement_id": rid,
                    "layer": layer,
                    "type": req.get("type"),
                    "statement": ac.get("statement"),
                    "tasks": implementing_tasks,
                    "automated_tests": tests_covering,
                    "code_files": impl_code,
                }
            )

    # Check latest SDET execution report state
    sdet_execution_green = False
    if SDET_REPORT_FILE.is_file():
        sdet_rep = json.loads(SDET_REPORT_FILE.read_text(encoding="utf-8"))
        sdet_execution_green = (
            sdet_rep.get("tdd_state") == "GREEN"
            and sdet_rep.get("failures", 1) == 0
            and sdet_rep.get("errors", 1) == 0
        )
    if not sdet_execution_green:
        findings.append(
            {
                "check": "GATE3_SDET_EXECUTION_GREEN",
                "artifact": str(SDET_REPORT_FILE.relative_to(ROOT)),
                "message": "Black-box SDET execution evidence is missing or not in GREEN state.",
            }
        )

    # 4. Compile full BRQ -> SRQ -> CAP -> SYR -> TASK -> TEST -> CODE chains
    brq_chains: list[dict[str, Any]] = []
    for brq_id, brq in sorted((k, v) for k, v in reqs.items() if v.get("layer") == "BRQ"):
        srq_ids = sorted(brq.get("downstream", []))
        cap_ids = sorted({cid for sid in srq_ids for cid in reqs.get(sid, {}).get("downstream", [])})
        syr_ids = sorted({yid for cid in cap_ids for yid in reqs.get(cid, {}).get("downstream", [])})
        nfr_ids = sorted(
            {
                nid
                for target in (cap_ids + syr_ids)
                for nid in reqs.get(target, {}).get("constrained_by", [])
            }
        )
        t_ids = sorted({tid for rid in (syr_ids + nfr_ids) for tid in req_to_tasks.get(rid, [])})
        c_files = sorted({cf for tid in t_ids for cf in task_inventory.get(tid, {}).get("code_files", [])})
        t_files = sorted({tf for tid in t_ids for tf in task_inventory.get(tid, {}).get("test_files", [])})
        sdet_tests = sorted(
            {
                tm
                for yid in syr_ids
                for ac in reqs.get(yid, {}).get("acceptance_criteria", [])
                for tm in (sdet_ac_map.get(ac["id"], []) + swift_ac_map.get(ac["id"], []))
            }
        )
        brq_chains.append(
            {
                "brq_id": brq_id,
                "title": brq.get("title"),
                "srqs": srq_ids,
                "caps": cap_ids,
                "syrs": syr_ids,
                "constraining_nfrs": nfr_ids,
                "tasks": t_ids,
                "automated_tests": sdet_tests,
                "stack_test_files": t_files,
                "code_files": c_files,
            }
        )

    total_acs = syr_ac_total + nfr_ac_total
    covered_acs = syr_ac_covered + nfr_ac_covered
    passed = len(findings) == 0

    reconciliation_doc = {
        "schema_version": "1.0",
        "release_id": "REL-PTT-v0.2.0",
        "generated_at": dt.datetime.now(dt.timezone.utc).isoformat(),
        "target_stack_root": target_stack_root,
        "reconciled": passed,
        "drift_violations_count": len(findings),
        "metrics": {
            "requirements_approved": sum(1 for r in reqs.values() if r.get("status") == "approved"),
            "requirements_total": len(reqs),
            "adrs_accepted": sum(1 for a in adrs.values() if a.get("status") == "Accepted"),
            "tasks_completed": sum(1 for t in tasks.values() if t.get("status") == "completed"),
            "tasks_total": len(tasks),
            "syr_acs_verified": syr_ac_covered,
            "syr_acs_total": syr_ac_total,
            "nfr_acs_verified": nfr_ac_covered,
            "nfr_acs_total": nfr_ac_total,
            "all_verifiable_acs_verified": covered_acs,
            "all_verifiable_acs_total": total_acs,
            "all_verifiable_ac_coverage_pct": round(100.0 * covered_acs / max(1, total_acs), 2),
            "tracked_stack_files": len(tracked_stack_files),
            "unowned_stack_files": len(unowned_files),
        },
        "findings": findings,
        "brq_to_code_chains": brq_chains,
        "task_to_code_inventory": task_inventory,
        "verifiable_ac_matrix": verifiable_ac_matrix,
    }

    RECONCILIATION_MATRIX_FILE.parent.mkdir(parents=True, exist_ok=True)
    RECONCILIATION_MATRIX_FILE.write_text(json.dumps(reconciliation_doc, indent=2) + "\n", encoding="utf-8")

    return {
        "gate": "GATE_3_END_TO_END_RECONCILIATION_AND_RELEASE_SIGNOFF",
        "passed": passed,
        "summary": (
            f"PASS: 0 drift violations across {len(reqs)} requirements -> {len(tasks)} completed tasks -> "
            f"{covered_acs}/{total_acs} (100.0%) SYR+NFR ACs -> {len(tracked_stack_files)} governed stack files."
            if passed
            else f"FAIL-CLOSED: {len(findings)} Gate 3 reconciliation/drift violation(s) detected."
        ),
        "findings": findings,
        "metrics": reconciliation_doc["metrics"],
        "reconciliation_matrix_path": str(RECONCILIATION_MATRIX_FILE.relative_to(ROOT)),
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Run PTT AI-SDLC Deterministic Gate & SDET Contract Generator")
    parser.add_argument("--verify-task", help="Specific TASK-#### ID to check readiness for", default=None)
    args = parser.parse_args()

    registry = yaml.safe_load(NOMENCLATURE_FILE.read_text(encoding="utf-8"))
    clarifications = parse_clarification_ledger(LEDGER_FILE)
    reqs = load_requirements(OKF_DIR)
    adrs = load_adrs(OKF_DIR)
    tasks = load_tasks(OKF_DIR)

    if args.verify_task and args.verify_task not in tasks:
        print(f"ERROR: Unknown task ID '{args.verify_task}'", file=sys.stderr)
        return 2

    findings = validate_nomenclature_and_links(reqs, registry)
    readiness_result = evaluate_readiness_gate(reqs, tasks, clarifications)
    generate_sdet_manifest(reqs, clarifications)
    gate2_result = evaluate_gate2_tasks_and_sdet(reqs, adrs, tasks)
    gate3_result = evaluate_gate3_end_to_end_reconciliation(reqs, adrs, tasks)

    q_counts = {"open": 0, "provisional": 0, "approved": 0}
    for q in clarifications:
        st = q.get("status", "open")
        q_counts[st] = q_counts.get(st, 0) + 1

    layer_counts = {layer: sum(1 for r in reqs.values() if r.get("layer") == layer) for layer in ("BRQ", "SRQ", "CAP", "SYR", "NFR")}

    report = {
        "timestamp": dt.datetime.now(dt.timezone.utc).isoformat(),
        "counts": {
            "requirements_total": len(reqs),
            "by_layer": layer_counts,
            "adrs": len(adrs),
            "tasks": len(tasks),
            "clarifications": q_counts,
        },
        "deterministic_checks": {
            "passed": len(findings) == 0,
            "findings": findings,
        },
        "readiness_gate": readiness_result,
        "gate_2_task_and_sdet": gate2_result,
        "gate_3_release_reconciliation": gate3_result,
        "sdet_manifest_path": str(SDET_MANIFEST_FILE.relative_to(ROOT)),
        "reconciliation_matrix_path": str(RECONCILIATION_MATRIX_FILE.relative_to(ROOT)),
    }

    GATE_REPORT_FILE.parent.mkdir(parents=True, exist_ok=True)
    GATE_REPORT_FILE.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

    print("=" * 80)
    print("PTT AI-SDLC CONTROL PLANE — DETERMINISTIC GATE & MULTI-STACK ISOLATION CHECK")
    print("=" * 80)
    print(
        f"Requirements     : {len(reqs)} Total "
        f"(BRQ={layer_counts['BRQ']}, SRQ={layer_counts['SRQ']}, CAP={layer_counts['CAP']}, SYR={layer_counts['SYR']}, NFR={layer_counts['NFR']})"
    )
    print(f"ADRs & Tasks     : {len(adrs)} ADRs | {len(tasks)} Task Packets")
    print(
        f"Clarifications   : {q_counts['approved']} Approved | "
        f"{q_counts['provisional']} Provisional | {q_counts['open']} Open"
    )
    print("-" * 80)
    print(
        f"[CHECK 1] Nomenclature, Symmetry & Stack-Isolation : "
        f"{'PASS (0 errors)' if not findings else f'FAIL ({len(findings)} errors)'}"
    )
    for f in findings:
        print(f"  - [{f['check']}] {f['artifact']}: {f['message']}")
    print(f"[CHECK 2] Implementation-Agnostic SDET Manifest    : GENERATED -> {SDET_MANIFEST_FILE.relative_to(ROOT)}")
    print(f"[GATE  1] Readiness Gate                           : {readiness_result['summary']}")
    print(f"[GATE  2] Task Boundaries & SDET AC Coverage       : {gate2_result['summary']}")
    for gf in gate2_result["findings"]:
        print(f"  - [{gf['check']}] {gf['artifact']}: {gf['message']}")
    print(f"[GATE  3] End-to-End Release Reconciliation        : {gate3_result['summary']}")
    for rf in gate3_result["findings"]:
        print(f"  - [{rf['check']}] {rf['artifact']}: {rf['message']}")
    print("=" * 80)

    if findings or not gate2_result["passed"] or not gate3_result["passed"] or (args.verify_task and not readiness_result["passed"]):
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
