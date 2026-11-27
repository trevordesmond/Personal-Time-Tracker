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


def main() -> int:
    parser = argparse.ArgumentParser(description="Run PTT AI-SDLC Deterministic Gate & SDET Contract Generator")
    parser.add_argument("--verify-task", help="Specific TASK-#### ID to check readiness for", default=None)
    args = parser.parse_args()

    registry = yaml.safe_load(NOMENCLATURE_FILE.read_text(encoding="utf-8"))
    clarifications = parse_clarification_ledger(LEDGER_FILE)
    reqs = load_requirements(OKF_DIR)
    adrs = load_adrs(OKF_DIR)
    tasks = load_tasks(OKF_DIR)

    findings = validate_nomenclature_and_links(reqs, registry)
    readiness_result = evaluate_readiness_gate(reqs, tasks, clarifications)
    generate_sdet_manifest(reqs, clarifications)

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
    print("=" * 80)

    if findings or (args.verify_task and not readiness_result["passed"]):
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
