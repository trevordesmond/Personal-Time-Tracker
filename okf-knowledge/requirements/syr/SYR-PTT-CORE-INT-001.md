---
document_type: requirement
id: SYR-PTT-CORE-INT-001
layer: SYR
product: PTT
feature: CORE
type: INT
number: "001"
title: "Headless Domain CLI Contract (ptt-cli) & Deterministic Error Envelope"
status: approved
priority: Critical
owner: "Architect"
upstream:
  - CAP-PTT-CORE-DATA-001
  - CAP-PTT-TIMELOG-SVC-001
  - CAP-PTT-GOALS-SVC-001
  - CAP-PTT-CHAL-SVC-001
  - CAP-PTT-FDBK-SVC-001
  - CAP-PTT-REPORT-DATA-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-TEST-001
linked_adrs:
  - ADR-002
  - ADR-005
linked_questions:
  - Q-ARC-004
  - Q-ARC-005
parameters:
  cli_binary_name: "ptt-cli"
  required_global_flag: "--vault"
  envelope_ok_field: "ok"
  error_codes:
    - "PTT-ERR-VALIDATION"
    - "PTT-ERR-NOT-FOUND"
    - "PTT-ERR-CONFLICT"
    - "PTT-ERR-PRIVACY-ENDPOINT"
    - "PTT-ERR-IO"
acceptance_criteria:
  - id: SYR-PTT-CORE-INT-001-AC01
    statement: "Every application stack implementation exposes a headless executable named ptt-cli accepting --vault <vault_dir> and JSON request payloads (via --json <payload> or stdin) and writing a single UTF-8 JSON response envelope to stdout."
  - id: SYR-PTT-CORE-INT-001-AC02
    statement: "ptt-cli implements deterministic subcommands covering vault init/backup/restore/csv-export, cycle configure/list, category create/update/archive/list, goal create/revise/milestone/list/import-preview/import-apply, work log/update/list, timer start/status/wake/stop, challenge log/promote-to-goal/list, feedback log/list, reflection save/get, coach configure/draft, and report generate/export."
  - id: SYR-PTT-CORE-INT-001-AC03
    statement: "Successful commands exit with code 0 and {\"ok\": true, \"data\": ...}; invalid inputs or policy violations exit with non-zero status and {\"ok\": false, \"error\": {\"code\": \"PTT-ERR-*\", \"message\": \"...\"}} without partial database writes."
---

# SYR-PTT-CORE-INT-001: Headless Domain CLI Contract (ptt-cli) & Deterministic Error Envelope

## Statement

Every `PTT` application stack implementation shall expose a uniform headless command-line interface (`ptt-cli --vault <dir> <domain> <action>`) speaking a deterministic UTF-8 JSON request/response envelope so that all domain, persistence, calculation, timer, coaching-boundary, and redaction requirements are verifiable identically across stacks without GUI coupling.

## Standard JSON Envelope & Subcommand Surface

```json
// Success response (exit code 0)
{
  "ok": true,
  "command": "work.log",
  "data": { "id": "wrk_...", "duration_minutes": 90, "primary_category_id": "cat_technical" }
}

// Deterministic failure response (exit code 1)
{
  "ok": false,
  "command": "coach.configure",
  "error": {
    "code": "PTT-ERR-PRIVACY-ENDPOINT",
    "message": "Non-loopback coaching host 'api.example.com' is prohibited by local-first privacy policy."
  }
}
```

### Required Subcommands
- `vault init | backup | restore | export-csv`
- `cycle upsert | list`
- `category create | update | archive | list`
- `unplanned-subtype create | update | archive | list`
- `goal create | revise | add-milestone | toggle-milestone | list | import-preview | import-apply`
- `work log | update | list`
- `timer start | status | simulate-idle-wake | resolve-idle | stop`
- `challenge log | promote-to-goal | list`
- `feedback log | list`
- `reflection save | get`
- `coach configure | generate-draft | list-drafts`
- `report summary | export`

## Traceability Links

- **Upstream Capabilities:** [[CAP-PTT-CORE-DATA-001]], [[CAP-PTT-TIMELOG-SVC-001]], [[CAP-PTT-GOALS-SVC-001]], [[CAP-PTT-CHAL-SVC-001]], [[CAP-PTT-FDBK-SVC-001]], [[CAP-PTT-REPORT-DATA-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-TEST-001]]
- **Governing ADRs:** [[ADR-002-target-stack-swiftui-and-multi-stack-isolation|ADR-002]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-ARC-004]]
