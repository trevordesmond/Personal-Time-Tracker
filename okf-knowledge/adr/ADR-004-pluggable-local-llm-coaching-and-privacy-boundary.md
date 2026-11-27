---
document_type: adr
adr_id: ADR-004
title: "Pluggable Local-Only LLM Coaching Provider Boundary & Non-Destructive Draft Policy"
date: "2026-11-27"
status: Accepted
owner: "Architect"
linked_questions:
  - Q-BUS-006
  - Q-ARC-003
  - Q-DOM-003
linked_requirements:
  - CAP-PTT-CORE-INT-001
  - CAP-PTT-REPORT-DATA-001
---

# ADR-004: Pluggable Local-Only LLM Coaching Provider Boundary & Non-Destructive Draft Policy

## Metadata

- **ADR ID:** ADR-004
- **Title:** Pluggable Local-Only LLM Coaching Provider Boundary & Non-Destructive Draft Policy
- **Date:** 27 November 2026
- **Status:** Accepted
- **Owner:** Architect

## Context

`BRQ-PTT-CORE-BUS-001` and `Q-BUS-006` include optional v1 LLM-assisted summarization and time-management coaching alongside deterministic visual analytics and structured reflection prompts. Simultaneously, `BRQ-PTT-CORE-POL-001` mandates strict individual data ownership and prohibits silent transmission of vault entries, challenges, knowledge gaps, or feedback to external third-party cloud services.

## Decision

1. **`LocalCoachingProvider` Abstraction:** Coaching and narrative synthesis shall sit behind an explicit provider interface with three runtime modes:
   - **`Disabled / Deterministic Mode` (Default):** 100% offline deterministic analytics and reflection prompts with zero LLM calls.
   - **`OllamaLoopbackProvider`:** Connects exclusively to user-configured loopback addresses (`127.0.0.1` or `::1`, e.g., `http://127.0.0.1:11434`). Any non-loopback hostname or external IP is rejected by deterministic validation unless an explicit future policy ADR authorizes otherwise.
   - **`AppleFoundationModelsProvider`:** Uses macOS 26+ on-device Foundation Models framework where available on Apple Silicon, executing entirely in-process/on-device without network sockets.
2. **Privacy Redaction Gate Before Prompt Assembly:** By default, items flagged `Private / Exclude from Export` are omitted from narrative draft prompts when generating manager-facing export drafts, and included only when the user explicitly requests a *Personal Self-Coaching* reflection inside the local vault.
3. **Non-Destructive Draft Storage:** LLM outputs are stored and rendered strictly as attributed, editable `DraftSuggestion` records; canonical `WorkEntry`, `Challenge`, `FeedbackEntry`, and `Goal` records are never mutated by an LLM provider.

## Consequences

- **Positive:** Full functionality when offline or when no LLM is installed; zero risk of accidental cloud data leakage; supports both open-weights Ollama models and zero-config Apple Silicon on-device models.
