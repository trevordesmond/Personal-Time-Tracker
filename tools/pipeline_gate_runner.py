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

REQ_ID_PATTERN = re.compile(r"^(BRQ|SRQ|CAP|SYR|NFR)-([A-Z0-9]+)-([A-Z0-9]+)-([A-Z0-9]+)-(\d{3})$")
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
        "sdet_manifest_path": str(SDET_MANIFEST_FILE.relative_to(ROOT)),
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
    print("=" * 80)

    if findings or not gate2_result["passed"] or (args.verify_task and not readiness_result["passed"]):
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
