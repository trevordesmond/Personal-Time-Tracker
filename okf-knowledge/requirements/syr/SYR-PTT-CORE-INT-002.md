---
document_type: requirement
id: SYR-PTT-CORE-INT-002
layer: SYR
product: PTT
feature: CORE
type: INT
number: "002"
title: "LocalCoachingProvider Loopback/On-Device Enforcement, Redaction Gate & Non-Destructive Drafts"
status: approved
priority: High
owner: "Architect"
upstream:
  - CAP-PTT-CORE-INT-001
downstream: []
constrained_by:
  - NFR-PTT-CORE-PRIV-001
linked_adrs:
  - ADR-004
  - ADR-005
linked_questions:
  - Q-DOM-003
  - Q-BUS-005
  - Q-BUS-006
  - Q-ARC-003
parameters:
  default_provider_mode: "disabled"
  supported_provider_modes:
    - "disabled"
    - "ollama_loopback"
    - "apple_foundation_models"
  allowed_loopback_hosts:
    - "127.0.0.1"
    - "::1"
    - "localhost"
  endpoint_violation_error_code: "PTT-ERR-PRIVACY-ENDPOINT"
acceptance_criteria:
  - id: SYR-PTT-CORE-INT-002-AC01
    statement: "Coaching provider configuration defaults to mode='disabled'; all core logging, goal tracking, analytics, reflection prompts, and export workflows execute deterministically with zero LLM dependencies when disabled or when a local runtime is unreachable."
  - id: SYR-PTT-CORE-INT-002-AC02
    statement: "Configuring mode='ollama_loopback' validates the target URL and rejects any host other than 127.0.0.1, ::1, or localhost (resolved strictly to loopback) with error code PTT-ERR-PRIVACY-ENDPOINT before opening any network socket."
  - id: SYR-PTT-CORE-INT-002-AC03
    statement: "When assembling an LLM prompt for audience_scope='redacted_export', the prompt builder strips titles, notes, URLs, and narratives of all work_entries, challenges, and feedback_entries where exclude_from_export=1; items with exclude_from_export=1 are included in prompts only when the user explicitly requests audience_scope='personal_coaching'."
  - id: SYR-PTT-CORE-INT-002-AC04
    statement: "LLM responses are persisted exclusively in ai_draft_suggestions with provider_id, model_name, and audience_scope metadata, leaving work_entries, goals, challenges, and feedback_entries byte-for-byte unchanged."
---

# SYR-PTT-CORE-INT-002: LocalCoachingProvider Loopback/On-Device Enforcement, Redaction Gate & Non-Destructive Drafts

## Statement

The `LocalCoachingProvider` subsystem shall default to `disabled` (deterministic offline mode), enforce loopback-only host validation (`127.0.0.1` / `::1`) for local HTTP inference (`ollama_loopback`) alongside in-process on-device inference (`apple_foundation_models`), filter `exclude_from_export` records prior to `redacted_export` prompt assembly, and persist generated text solely in `ai_draft_suggestions`.

## Traceability Links

- **Upstream Capability:** [[CAP-PTT-CORE-INT-001]]
- **Constraining NFRs:** [[NFR-PTT-CORE-PRIV-001]]
- **Governing ADRs:** [[ADR-004-pluggable-local-llm-coaching-and-privacy-boundary|ADR-004]], [[ADR-005-implementation-agnostic-sdet-contract-and-headless-cli|ADR-005]]
- **Approved Clarifications:** [[clarification-ledger#Q-DOM-003]], [[clarification-ledger#Q-BUS-005]], [[clarification-ledger#Q-BUS-006]], [[clarification-ledger#Q-ARC-003]]
